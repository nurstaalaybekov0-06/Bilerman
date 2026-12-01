import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/state/placement_round.dart';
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
  setUp(() => dir = Directory.systemTemp.createTempSync('bilerman_place'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<GameStore> openStore() async =>
      GameStore(await openBilermanDatabase(factory: databaseFactoryFfi, path: '${dir.path}/p.db'));

  Future<PlacementRoundController> round(GameStore s, PlacementKind kind, GameId game, int level, {int balance = 0}) =>
      PlacementRoundController.create(
        kind: kind,
        game: game,
        level: level,
        config: config,
        content: content,
        store: s,
        levels: const [],
        balance: balance,
        onBalance: (_) {},
        rng: SplitMix64(1),
        afterFrame: () async {},
      );

  void fillCorrect(PlacementRoundController r) {
    final t = r.current;
    for (final s in t.slots) {
      final want = t.answer[s];
      final i = [for (var i = 0; i < t.tiles.length; i++) i].firstWhere((i) => t.tiles[i] == want && !r.isTileUsed(i));
      r.place(s, i);
    }
  }

  test('REQ-4.8-32 / D34: «Собери дерево» — задания из банка макета, сборка оценивается целиком', () async {
    final s = await openStore();
    final r = await round(s, PlacementKind.buildTree, GameId.tuugandar, 3);
    expect(r.current.id, startsWith('asm-tree-'));
    expect(r.tasks, hasLength(config.roundSize));
    fillCorrect(r);
    r.check();
    await r.flush();
    expect(r.result.values.every((v) => v), isTrue);
    expect((r.session.answeredCount, r.lastCorrect), (1, true));
    expect(await s.balance(), 10);
    // Одно неверное место — неверна вся сборка.
    await r.next();
    fillCorrect(r);
    final t = r.current;
    final a = t.slots.firstWhere((x) => t.answer[x] != t.answer[t.slots.first]);
    final ia = r.tileIndexAt(a)!, i0 = r.tileIndexAt(t.slots.first)!;
    r.place(a, i0);
    r.place(t.slots.first, ia);
    r.check();
    expect(r.lastCorrect, isFalse);
    expect(r.session.answeredCount, 2);
    await r.flush();
  });

  test('REQ-4.2-29: подсказка закрепляет элемент на верном месте; списание один раз', () async {
    final s = await openStore();
    await s.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 100);
    final r = await round(s, PlacementKind.ageScale, GameId.malchy, 1, balance: 100);
    await r.useHint();
    final pinned = r.pinned.single;
    expect(r.tileAt(pinned), r.current.answer[pinned]);
    // Закреплённое место нельзя занять другой плашкой.
    expect(r.place(pinned, 0), isFalse);
    expect(await s.balance(), 80);
  });

  test('REQ-4.2-29 (ревью Фазы 7): подсказка не тратится на уже верно заполненное место', () async {
    final s = await openStore();
    await s.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 100);
    final r = await round(s, PlacementKind.ageScale, GameId.malchy, 1, balance: 100);
    final t = r.current;
    // Всё верно, кроме последнего места — оно пустое.
    fillCorrect(r);
    final empty = t.slots.last;
    r.clear(empty);
    await r.useHint();
    expect(r.pinned, {empty});
    expect(r.tileAt(empty), t.answer[empty]);
    // Теперь всё стоит верно — подсказка недоступна, очки больше не списываются.
    expect(r.hintCheck.available, isFalse);
    await r.useHint();
    await r.flush();
    expect(await s.balance(), 80);
  });

  test(
    'REQ-4.8-35 / D05: возрастная шкала — ошибка в порядке засчитывается, уровень и список ошибок ведутся',
    () async {
      final s = await openStore();
      final r = await round(s, PlacementKind.ageScale, GameId.malchy, 1);
      final t = r.current;
      fillCorrect(r);
      // Поменять местами первые два.
      final a = t.slots[0], b = t.slots[1];
      final ta = t.tiles.indexOf(t.answer[a]!), tb = t.tiles.indexOf(t.answer[b]!);
      r.place(a, tb);
      r.place(b, ta);
      r.check();
      await r.flush();
      expect(r.result[a], isFalse);
      expect(r.result[b], isFalse);
      expect(r.lastCorrect, isFalse);
      // Шкала — обычный режим «Малчы» (D05): ошибка попадает в список.
      expect((await s.loadMistakes(game: GameId.malchy)).map((m) => m.questionId), [t.id]);
      while (await r.next() != NextStep.roundOver) {
        fillCorrect(r);
        r.check();
      }
      final summary = await r.finish(yurtBefore: const {});
      // Одна шкала собрана с ошибкой, остальные — верно.
      expect(summary.outcome.correct, summary.outcome.evaluations - 1);
      expect((await s.loadLevels()).single.game, GameId.malchy);
    },
  );

  test('T070: пословица на время — позже 30 с неверно, быстрее 10 с +5; тайм-аут — ошибка', () async {
    final s = await openStore();
    final r = await round(s, PlacementKind.proverb, GameId.chechen, 3);
    expect(r.current.id, startsWith('asm-proverb-'));
    fillCorrect(r);
    r.check(elapsed: const Duration(seconds: 4));
    expect((r.lastCorrect, r.lastAnswers.single.speedBonus), (true, config.chechenSpeedBonus.points));
    await r.next();
    r.timeout(config.chechenTimer);
    expect((r.lastCorrect, r.lastTimedOut), (false, true));
    await r.flush();
  });

  test('REQ-4.8-32 / REQ-4.8-35 (ревью Фазы 7): режим не своей игры или не того уровня не открывается', () async {
    final s = await openStore();
    for (final (kind, game, level) in [
      (PlacementKind.ageScale, GameId.jylkychy, 1),
      (PlacementKind.buildTree, GameId.tuugandar, 1),
      (PlacementKind.buildTree, GameId.malchy, 3),
      (PlacementKind.proverb, GameId.chechen, 2),
    ]) {
      await expectLater(round(s, kind, game, level), throwsA(isA<RoundUnavailable>()), reason: '$kind $game $level');
    }
  });

  test('REQ-4.8-36: сборка пословицы L3 — при нехватке пословиц режим недоступен (A-30)', () async {
    // Без банка сборок макета и без пословиц уровня 3.
    final bundle = FakeBundle(
      overrides: {
        'assets/content/assemble.json': '{"items": []}',
        'assets/content/chechen.json': '{"version": 1, "items": []}',
      },
    );
    final empty = await loadContent(bundle, config);
    await expectLater(
      PlacementRoundController.create(
        kind: PlacementKind.proverb,
        game: GameId.chechen,
        level: 3,
        config: config,
        content: empty,
        store: await openStore(),
        levels: const [],
        balance: 0,
        onBalance: (_) {},
        rng: SplitMix64(1),
        afterFrame: () async {},
      ),
      throwsA(isA<RoundUnavailable>()),
    );
  });
}
