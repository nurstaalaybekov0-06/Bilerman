import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/state/option_round.dart';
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
  setUp(() => dir = Directory.systemTemp.createTempSync('bilerman_round'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<GameStore> openStore() async =>
      GameStore(await openBilermanDatabase(factory: databaseFactoryFfi, path: '${dir.path}/r.db'));

  Future<OptionRoundController> round(GameStore store, {int level = 1, int seed = 1, GameConfig? cfg}) async =>
      OptionRoundController.create(
        game: GameId.tuugandar,
        level: level,
        config: cfg ?? config,
        content: content,
        store: store,
        levels: await store.loadLevels(),
        balance: await store.balance(),
        onBalance: (_) {},
        rng: SplitMix64(seed),
        afterFrame: () async {},
      );

  /// Проходит раунд: [pattern] — '+' верно, '-' неверно.
  Future<RoundSummary> play(OptionRoundController r, String pattern) async {
    for (var i = 0; i < r.tasks.length; i++) {
      final q = r.current;
      final ok = i < pattern.length && pattern[i] == '+';
      r.answer(ok ? q.correct : (q.correct + 1) % q.options.length);
      await r.next();
    }
    return r.finish(yurtBefore: const {});
  }

  test('REQ-4.1-02 / REQ-4.2-06: раунд «Туугандар» L1 — 10 вопросов, проходится до итогов', () async {
    final store = await openStore();
    final r = await round(store);
    expect(r.tasks, hasLength(10));
    expect(r.tasks.map((t) => t.id).toSet(), hasLength(10));
    final s = await play(r, '++++++++++');
    expect(s.outcome.passed, isTrue);
    // 10+10+15+15+20×6 = 170, бонус 50.
    expect(s.outcome.roundPoints, 170);
    expect(s.levelBonus, 50);
    expect(s.balanceAfter, 220);
    expect(await store.balance(), 220);
  });

  test('REQ-4.2-09 / REQ-8-13: повторное прохождение — без бонуса; баланс переживает перезапуск', () async {
    var store = await openStore();
    await play(await round(store), '++++++++++');
    final second = await play(await round(store, seed: 2), '+++++++---');
    expect(second.levelBonus, 0);
    final balance = await store.balance();
    store = await openStore();
    expect(await store.balance(), balance);
    expect((await store.loadLevels()).single.passed, isTrue);
  });

  test('REQ-4.2-05: 6 из 10 — уровень не пройден, следующий закрыт', () async {
    final store = await openStore();
    final s = await play(await round(store), '++++++----');
    expect(s.outcome.passed, isFalse);
    expect(s.levelBonus, 0);
    expect(ProgressState(await store.loadLevels()).isUnlocked(GameId.tuugandar, 2), isFalse);
  });

  test('REQ-4.4-07 / REQ-4.8-08: ошибки сохраняются после каждого ответа', () async {
    final store = await openStore();
    final r = await round(store);
    final q = r.current;
    r.answer((q.correct + 1) % 4);
    await r.flush();
    expect([for (final m in await store.loadMistakes(game: GameId.tuugandar, level: 1)) m.questionId], [q.id]);
  });

  test('REQ-4.8-09: в следующем раунде ошибки возвращаются (до 3)', () async {
    final store = await openStore();
    final r = await round(store);
    final wrongIds = {for (final t in r.tasks.take(4)) t.id};
    await play(r, '----++++++');
    final second = await round(store, seed: 99);
    expect(second.repeatIds, hasLength(3));
    expect(wrongIds.containsAll(second.repeatIds), isTrue);
  });

  test('REQ-4.2-16 / REQ-4.2-17: без очков подсказка недоступна, баланс не уходит в минус', () async {
    final store = await openStore();
    final r = await round(store);
    expect(r.hintCheck.block, HintBlock.notEnoughPoints);
    await r.useHint();
    expect(r.eliminated, isEmpty);
    expect(await store.balance(), 0);
  });

  test('REQ-4.2-14 / REQ-4.4-06: двойной тап по подсказке — одна подсказка, одно списание', () async {
    final store = await openStore();
    await play(await round(store), '++++++++++');
    final before = await store.balance();
    final r = await round(store, seed: 5);
    await Future.wait([r.useHint(), r.useHint()]);
    expect(r.eliminated, hasLength(1));
    expect(r.eliminated.contains(r.current.correct), isFalse);
    expect(await store.balance(), before - 20);
    expect(await store.hintPurchases(), hasLength(1));
  });

  test('REQ-4.8-04: верный ответ с подсказкой — очки есть, серия не растёт', () async {
    final store = await openStore();
    await play(await round(store), '++++++++++');
    final r = await round(store, seed: 7);
    await r.useHint();
    final res = r.answer(r.current.correct)!;
    expect(res.correct, isTrue);
    expect(res.totalPoints, 10);
    expect(r.session.streak, 0);
    await r.flush();
  });

  test('быстрые повторные тапы по вариантам: засчитан только первый', () async {
    final store = await openStore();
    final r = await round(store);
    final q = r.current;
    expect(r.answer(q.correct), isNotNull);
    expect(r.answer((q.correct + 1) % 4), isNull);
    expect(r.session.correctCount, 1);
    await r.flush();
  });

  test('REQ-4.2-06 (ревью): next() до ответа и повторный next() не завершают раунд', () async {
    final store = await openStore();
    final r = await round(store);
    expect(await r.next(), NextStep.ignored);
    r.answer(r.current.correct);
    final steps = await Future.wait([r.next(), r.next()]);
    expect(steps, containsAll([NextStep.advanced, NextStep.ignored]));
    expect(r.index, 1);
    await expectLater(r.finish(yurtBefore: const {}), throwsStateError);
  });

  test('REQ-4.2-30 (ревью): эффект подсказки из конфига — не «убрать вариант» → подсказка недоступна', () async {
    final store = await openStore();
    final raw = File(
      'assets/config/game_config.json',
    ).readAsStringSync().replaceFirst('"tuugandar": "remove_wrong_option"', '"tuugandar": "pin_one_item"');
    final r = await round(store, cfg: GameConfig.fromJsonString(raw));
    expect(r.hintCheck.block, HintBlock.disabled);
  });

  test('REQ-4.4-03 (ревью): уровень без заданий — RoundUnavailable, а не падение', () async {
    final store = await openStore();
    final raw = File(
      'assets/config/game_config.json',
    ).readAsStringSync().replaceFirst('"min_size": 5', '"min_size": 50');
    await expectLater(round(store, cfg: GameConfig.fromJsonString(raw)), throwsA(isA<RoundUnavailable>()));
  });

  test('REQ-4.4-02 (ревью): сбой записи ответа не молчит — saveFailed', () async {
    final store = await openStore();
    final r = await round(store);
    store.faultInjector = (p) async {
      if (p == 'answer') throw StateError('диск полон');
    };
    r.answer(r.current.correct);
    await r.flush();
    expect(r.saveFailed.value, isTrue);
    expect(await store.balance(), 0);
  });

  test('уровень 3 с нехваткой контента — раунд короче, порог от фактического числа (A-25)', () async {
    final store = await openStore();
    final r = await round(store, level: 3);
    expect(r.tasks.length, lessThanOrEqualTo(10));
    expect(r.session.rules.requiredCorrect, config.requiredCorrect(r.tasks.length));
  });
}
