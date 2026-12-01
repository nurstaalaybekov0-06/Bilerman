import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/state/round_recorder.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/content_loader_test.dart' show FakeBundle;

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late GameConfig config;
  late ContentBundle content;

  setUpAll(() async {
    config = await loadConfig(FakeBundle());
    content = await loadContent(FakeBundle(), config);
  });
  setUp(() => dir = Directory.systemTemp.createTempSync('bilerman_drag'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<GameStore> openStore() async =>
      GameStore(await openBilermanDatabase(factory: databaseFactoryFfi, path: '${dir.path}/d.db'));

  Future<JylkychyRoundController> horses(
    GameStore s,
    int level, {
    int balance = 0,
    HorseMode mode = HorseMode.single,
  }) async => JylkychyRoundController.create(
    level: level,
    config: config,
    content: content,
    store: s,
    levels: await s.loadLevels(),
    balance: balance,
    onBalance: (_) {},
    rng: SplitMix64(3),
    afterFrame: () async {},
    mode: mode,
  );

  Future<DastorkonRoundController> table(
    GameStore s,
    int level, {
    int balance = 0,
    TableMode mode = TableMode.single,
  }) async => DastorkonRoundController.create(
    level: level,
    config: config,
    content: content,
    store: s,
    levels: await s.loadLevels(),
    balance: balance,
    onBalance: (_) {},
    rng: SplitMix64(3),
    afterFrame: () async {},
    mode: mode,
  );

  group('Жылкычы', () {
    test('REQ-4.3-12: L1 — 10 лошадей по одной, 3 загона; «Табун» L2 — по 3, 4 загона; L3 — по 5, 6 загонов', () async {
      final s = await openStore();
      final l1 = await horses(s, 1);
      expect(l1.herds.map((h) => h.length), List.filled(10, 1));
      expect(l1.pens.every((p) => p.length == 3), isTrue);
      expect(l1.herdTime, isNull);
      final l2 = await horses(s, 2, mode: HorseMode.herd);
      expect(l2.herds.map((h) => h.length), [3, 3, 3, 1]);
      expect(l2.pens.every((p) => p.length == 4), isTrue);
      expect(l2.herdTime, const Duration(seconds: 30));
      final l3 = await horses(s, 3, mode: HorseMode.herd);
      expect(l3.herds.map((h) => h.length), [5, 5]);
      expect(l3.pens.every((p) => p.toSet().length == 6), isTrue);
      // «По одной» на L2 и L3 (кадры 20, 21): табунов нет.
      expect((await horses(s, 3)).herds.every((h) => h.length == 1), isTrue);
    });

    test('REQ-4.3-12 / A-25: в каждом табуне есть загон для каждой лошади', () async {
      final r = await horses(await openStore(), 2, mode: HorseMode.herd);
      for (var h = 0; h < r.herds.length; h++) {
        for (final slot in r.herds[h]) {
          expect(r.pens[h], contains(r.horses[slot].horseColor));
        }
      }
    });

    test('REQ-4.3-09 / REQ-4.3-10: верный загон +10; неверный — ошибка, лошадь больше не принимается (A-24)', () async {
      final s = await openStore();
      final r = await horses(s, 1);
      final h = r.horses[0];
      final wrong = r.currentPens.firstWhere((p) => p != h.horseColor);
      expect(r.drop(0, wrong).correct, isFalse);
      expect(r.statusOf(0), HorseStatus.failed);
      expect(r.drop(0, h.horseColor).accepted, isFalse);
      expect(await r.next(), NextStep.advanced);
      expect(r.drop(1, r.horses[1].horseColor).correct, isTrue);
      await r.flush();
      expect(await s.balance(), 10);
      expect((await s.loadMistakes(game: GameId.jylkychy)).single.questionId, h.id);
    });

    test('REQ-4.8-15: время табуна вышло — неразведённые лошади ошибки', () async {
      final r = await horses(await openStore(), 3, mode: HorseMode.herd);
      final herd = r.currentHerd;
      r.drop(herd[0], r.horses[herd[0]].horseColor);
      final expired = r.expire();
      expect(expired.map((e) => e.slot), herd.skip(1));
      expect(herd.skip(1).every((s) => r.statusOf(s) == HorseStatus.failed), isTrue);
      expect(r.phase, HerdPhase.explained);
      await r.flush();
    });

    test('REQ-4.8-38: «Поймай лошадь» (кадр 36) — без поимки drop не принимается', () async {
      final r3 = await horses(await openStore(), 3, mode: HorseMode.catchOne);
      expect(r3.wandering, isTrue);
      final slot = r3.currentHerd.first;
      expect(r3.drop(slot, r3.horses[slot].horseColor).accepted, isFalse);
      r3.catchHorse(slot);
      expect(r3.drop(slot, r3.horses[slot].horseColor).correct, isTrue);
      // Уже отведённую лошадь «поймать» нельзя — ничего не меняется.
      r3.catchHorse(slot);
      await r3.flush();
      // В других режимах лошади не бродят.
      expect((await horses(await openStore(), 3)).wandering, isFalse);
      expect((await horses(await openStore(), 3, mode: HorseMode.herd)).wandering, isFalse);
    });

    group('REQ-4.8-39: неожиданный гость (банк макета, кадр 37)', () {
      Future<DastorkonRoundController> guestTable(GameStore s) => table(s, 2, mode: TableMode.guest);
      String rightFor(DastorkonRoundController r, int slot) =>
          r.currentDish.task.correctRecipients[r.pieceIndex(slot)].first;

      test('кусок кладётся без оценки; гость садится после двух кусков (D43); к гостю раньше — нельзя', () async {
        final s = await openStore();
        final r = await guestTable(s);
        final guest = r.currentDish.task.guest!;
        expect(r.isGuestDish, isTrue);
        expect(r.seats, isNot(contains(guest)));
        final slots = r.currentDish.slots;
        expect(r.drop(slots[0], guest).accepted, isFalse, reason: 'гостя ещё нет за столом');
        final out = r.drop(slots[0], rightFor(r, slots[0]));
        expect((out.accepted, out.isHeld), (true, true));
        expect(r.statusOf(slots[0]), PieceStatus.held);
        expect(r.session.answeredCount, 0);
        expect(r.guestArrived, isFalse);
        r.drop(slots[1], rightFor(r, slots[1]));
        expect(r.guestArrived, isTrue);
        expect(r.seats.last, guest);
        await r.flush();
        expect(await s.balance(), 0, reason: 'до подтверждения очков нет');
      });

      test('положенный кусок можно переложить другому; подтверждение — только когда разложено всё', () async {
        final s = await openStore();
        final r = await guestTable(s);
        final slots = r.currentDish.slots;
        final t = r.currentDish.task;
        final wrong = t.seats.firstWhere((x) => x != rightFor(r, slots[0]));
        r.drop(slots[0], wrong);
        expect(r.drop(slots[0], rightFor(r, slots[0])).isHeld, isTrue);
        expect(r.heldAt(slots[0]), rightFor(r, slots[0]));
        expect(r.canConfirm, isFalse);
        expect(r.confirm(), isEmpty);
        for (final slot in slots.skip(1)) {
          r.drop(slot, rightFor(r, slot));
        }
        expect(r.canConfirm, isTrue);
        final results = r.confirm();
        expect(results.map((x) => x.correct), everyElement(isTrue));
        expect(r.phase, DishPhase.explained);
        expect(r.dishBonusAwarded, isTrue);
        // После подтверждения переложить нельзя.
        expect(r.drop(slots[0], wrong).accepted, isFalse);
        await r.flush();
        expect(await s.balance(), greaterThanOrEqualTo(4 * 10 + config.dishPerfectBonus));
      });

      test('ошибки при подтверждении — шкала уважения, блюдо в списке ошибок', () async {
        final s = await openStore();
        final r = await guestTable(s);
        final slots = r.currentDish.slots;
        final first = r.currentDish.task.seats.first;
        // Всё у одного родственника — порция гостя и другие куски розданы неверно.
        for (final slot in slots) {
          r.drop(slot, first);
        }
        final results = r.confirm();
        expect(results.where((x) => !x.correct), isNotEmpty);
        expect(r.respect!.value, lessThan(config.respectStart));
        expect(r.givenAt(slots[0]), first);
        await r.flush();
        final m = await s.loadMistakes(game: GameId.dastorkon, level: 2);
        expect(m.map((e) => e.questionId), contains(r.currentDish.task.id));
      });
    });

    test('REQ-4.2-27 / REQ-4.8-16: подсказка затемняет неверный загон взятой лошади, он не принимает лошадь', () async {
      final s = await openStore();
      await s.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 50);
      final r = await horses(s, 2, balance: 50, mode: HorseMode.herd);
      // Ревью гейта C: без выбора подсказка действует на первую лошадь на лугу.
      expect(r.hintCheck.available, isTrue);
      final slot = r.currentHerd[1];
      r.take(slot);
      await r.useHint();
      final dark = r.eliminatedFor(slot).single;
      expect(dark, isNot(r.horses[slot].horseColor));
      expect(r.drop(slot, dark).accepted, isFalse);
      expect(await s.balance(), 30);
    });

    test('REQ-4.8-14 (ревью гейта C): число лошадей раунда — tabun.horses_per_round', () async {
      final raw = File(
        'assets/config/game_config.json',
      ).readAsStringSync().replaceFirst('"horses_per_round": 10', '"horses_per_round": 7');
      final r = await JylkychyRoundController.create(
        level: 2,
        config: GameConfig.fromJsonString(raw),
        content: content,
        store: await openStore(),
        levels: const [],
        balance: 0,
        onBalance: (_) {},
        rng: SplitMix64(3),
        afterFrame: () async {},
        mode: HorseMode.herd,
      );
      expect(r.herds.map((h) => h.length), [3, 3, 1]);
    });

    test('REQ-8-11: L2 проходится до итогов, бонус за уровень (L1 пройден)', () async {
      final s = await openStore();
      await s.commitRoundEnd(
        record: const LevelRecord(game: GameId.jylkychy, level: 1, passed: true, bonusAwarded: true),
        levelBonus: 0,
      );
      final r = await horses(s, 2);
      while (true) {
        for (final slot in r.currentHerd) {
          r.drop(slot, r.horses[slot].horseColor);
        }
        if (await r.next() == NextStep.roundOver) break;
      }
      final sum = await r.finish(yurtBefore: const {});
      expect(sum.outcome.passed, isTrue);
      expect(sum.levelBonus, 100);
    });
  });

  group('Дасторкон', () {
    test('REQ-4.3-27 / REQ-4.3-28 / REQ-4.3-29: L1 — один устукан, проверка по correct_recipients', () async {
      final s = await openStore();
      final r = await table(s, 1);
      expect(r.dishes, hasLength(10));
      expect(r.isWholeDish, isFalse);
      expect(r.respect, isNull);
      final t = r.currentDish.task;
      final wrong = t.seats.firstWhere((x) => !t.correctRecipients.first.contains(x));
      expect(r.drop(0, wrong).correct, isFalse);
      await r.next();
      final t2 = r.currentDish.task;
      expect(r.drop(1, t2.correctRecipients.first.first).correct, isTrue);
      await r.flush();
      expect(await s.balance(), 10);
    });

    test('REQ-4.8-17 / REQ-4.8-20: «Всё блюдо» L2 — 2 блюда по 4 куска, +20 за полностью верное блюдо', () async {
      final s = await openStore();
      final r = await table(s, 2, mode: TableMode.dish);
      expect(r.dishes.map((d) => d.slots.length), [4, 4]);
      expect(r.respect!.value, 100);
      for (final slot in r.currentDish.slots) {
        r.drop(slot, r.currentDish.task.correctRecipients[r.pieceIndex(slot)].first);
      }
      expect(r.dishBonusAwarded, isTrue);
      await r.flush();
      // 10 + 10 + 15 + 15 + 20 за блюдо.
      expect(await s.balance(), 70);
    });

    test('REQ-4.8-18: один родственник получает несколько кусков', () async {
      final dishes = content.games[GameId.dastorkon]!.tasks.whereType<DastorkonTask>().where(
        (t) => t.level == 3 && t.isWholeDish && !t.hasGuest,
      );
      bool repeats(DastorkonTask t) => {for (final r in t.correctRecipients) r.first}.length < t.ustukans.length;
      expect(dishes.where(repeats), isNotEmpty, reason: 'в блюдах L3 есть повторы получателей');
      final r = await table(await openStore(), 3, mode: TableMode.dish);
      final t = r.currentDish.task;
      for (final slot in r.currentDish.slots) {
        expect(r.drop(slot, t.correctRecipients[r.pieceIndex(slot)].first).correct, isTrue);
      }
      await r.flush();
    });

    test('REQ-4.8-40: шкала уважения −20 за ошибку; блюдо L3 проваливается на 5-й ошибке', () async {
      final r = await table(await openStore(), 3, mode: TableMode.dish);
      final t = r.currentDish.task;
      for (final slot in r.currentDish.slots.take(5)) {
        final wrong = t.seats.firstWhere((x) => !t.correctRecipients[r.pieceIndex(slot)].contains(x));
        r.drop(slot, wrong);
      }
      expect(r.respect!.value, 0);
      expect(r.dishFailed, isTrue);
      expect(r.currentDish.slots.every((s) => r.statusOf(s) == PieceStatus.failed), isTrue);
      expect(r.phase, DishPhase.explained);
      await r.flush();
    });

    test('REQ-4.2-28 / REQ-4.8-21: подсказка на выбранный кусок затемняет неверного родственника', () async {
      final s = await openStore();
      await s.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 50);
      final r = await table(s, 2, balance: 50, mode: TableMode.dish);
      final slot = r.currentDish.slots[1];
      r.take(slot);
      await r.useHint();
      final dark = r.eliminatedFor(slot).single;
      expect(r.currentDish.task.correctRecipients[1], isNot(contains(dark)));
      expect(r.drop(slot, dark).accepted, isFalse);
    });

    test('REQ-4.4-07 (ревью гейта C): ошибка на первом куске — блюдо в списке ошибок сразу', () async {
      final s = await openStore();
      final r = await table(s, 2, mode: TableMode.dish);
      final t = r.currentDish.task;
      r.drop(r.currentDish.slots.first, t.seats.firstWhere((x) => !t.correctRecipients[0].contains(x)));
      await r.flush();
      expect((await s.loadMistakes(game: GameId.dastorkon)).single.questionId, t.id);
    });

    test('REQ-4.8-21 (ревью гейта C): подсказка доступна без выбора — действует на верхний кусок', () async {
      final s = await openStore();
      await s.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 50);
      final r = await table(s, 2, balance: 50, mode: TableMode.dish);
      expect(r.hintCheck.available, isTrue);
      await r.useHint();
      expect(r.eliminatedFor(r.currentDish.slots.first), hasLength(1));
    });

    test('A-14: блюдо с ошибкой целиком попадает в список ошибок', () async {
      final s = await openStore();
      final r = await table(s, 2, mode: TableMode.dish);
      final t = r.currentDish.task;
      final first = r.currentDish.slots.first;
      r.drop(first, t.seats.firstWhere((x) => !t.correctRecipients[0].contains(x)));
      for (final slot in r.currentDish.slots.skip(1)) {
        r.drop(slot, t.correctRecipients[r.pieceIndex(slot)].first);
      }
      await r.flush();
      expect((await s.loadMistakes(game: GameId.dastorkon)).single.questionId, t.id);
    });
  });
}
