import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final policy = MistakesPolicy(removeAfterCorrectStreak: realConfig().mistakesRemoveAfterCorrectStreak);
  final t0 = DateTime.utc(2026, 10, 1, 12);

  MistakeChange apply(MistakeEntry? e, {required bool correct, bool hint = false, DateTime? now}) => policy.apply(
    existing: e,
    questionId: 'q1',
    game: GameId.tuugandar,
    level: 1,
    correct: correct,
    usedHint: hint,
    now: now ?? t0,
  );

  MistakeEntry upserted(MistakeChange c) => (c as MistakeUpsert).entry;

  group('возврат ошибок', () {
    test('REQ-4.8-08: ошибка добавляет вопрос в список', () {
      final e = upserted(apply(null, correct: false));
      expect((e.questionId, e.mistakesCount, e.correctStreak), ('q1', 1, 0));
    });

    test('REQ-4.4-07: каждая ошибка обновляет счётчик и время', () {
      final first = upserted(apply(null, correct: false));
      final later = t0.add(const Duration(hours: 1));
      final second = upserted(apply(first, correct: false, now: later));
      expect((second.mistakesCount, second.lastAnswerAt), (2, later));
    });

    test('REQ-4.8-10: исключается после двух верных подряд без подсказки', () {
      var e = upserted(apply(null, correct: false));
      e = upserted(apply(e, correct: true));
      expect(e.correctStreak, 1);
      expect(apply(e, correct: true), isA<MistakeRemove>());
    });

    test('REQ-4.8-10: ошибка между верными обнуляет цепочку', () {
      var e = upserted(apply(null, correct: false));
      e = upserted(apply(e, correct: true));
      e = upserted(apply(e, correct: false));
      expect((e.correctStreak, e.mistakesCount), (0, 2));
      e = upserted(apply(e, correct: true));
      expect(apply(e, correct: true), isA<MistakeRemove>());
    });

    test('REQ-4.8-10: верный ответ с подсказкой не засчитывается и прерывает цепочку (A-22)', () {
      var e = upserted(apply(null, correct: false));
      e = upserted(apply(e, correct: true));
      e = upserted(apply(e, correct: true, hint: true));
      expect(e.correctStreak, 0);
      e = upserted(apply(e, correct: true));
      expect(e.correctStreak, 1);
    });

    test('верный ответ на вопрос не из списка ничего не меняет', () {
      expect(apply(null, correct: true), isA<MistakeNoop>());
    });

    test('REQ-4.8-10: порог исключения из конфига', () {
      final p3 = MistakesPolicy(
        removeAfterCorrectStreak: configWith(
          'mistakes.remove_after_correct_streak',
          3,
        ).mistakesRemoveAfterCorrectStreak,
      );
      MistakeChange a(MistakeEntry? e, bool ok) =>
          p3.apply(existing: e, questionId: 'q1', game: GameId.malchy, level: 2, correct: ok, usedHint: false, now: t0);
      var e = (a(null, false) as MistakeUpsert).entry;
      e = (a(e, true) as MistakeUpsert).entry;
      e = (a(e, true) as MistakeUpsert).entry;
      expect(a(e, true), isA<MistakeRemove>());
    });
  });

  group('состав раунда', () {
    final pool = [for (var i = 0; i < 30; i++) 'q${i.toString().padLeft(2, '0')}'];

    MistakeEntry m(String id, int count, int hour) => MistakeEntry(
      questionId: id,
      game: GameId.tuugandar,
      level: 1,
      mistakesCount: count,
      correctStreak: 0,
      lastAnswerAt: DateTime.utc(2026, 10, 1, hour),
    );

    test('REQ-4.8-09: до 3 вопросов из 10 — из списка ошибок', () {
      final mistakes = [m('q01', 1, 1), m('q02', 3, 1), m('q03', 2, 1), m('q04', 2, 0), m('q05', 1, 0)];
      final plan = buildRound(pool: pool, mistakes: mistakes, size: 10, maxRepeats: 3, rng: rng());
      expect(plan.ids, hasLength(10));
      expect(plan.ids.toSet(), hasLength(10));
      expect(plan.repeatIds, {'q02', 'q04', 'q03'});
      expect(plan.ids.where(plan.repeatIds.contains), hasLength(3));
    });

    test('REQ-4.8-09: из списка ошибок в раунде не больше 3, даже если ошибок больше (ревью гейта B)', () {
      final mistakes = [for (var i = 0; i < 8; i++) m('q${i.toString().padLeft(2, '0')}', 1, i)];
      for (var seed = 0; seed < 50; seed++) {
        final plan = buildRound(
          pool: pool.take(17).toList(),
          mistakes: mistakes,
          size: 10,
          maxRepeats: 3,
          rng: rng(seed),
        );
        final fromList = plan.ids.where((id) => mistakes.any((x) => x.questionId == id));
        expect(fromList, hasLength(3), reason: 'seed $seed');
      }
    });

    test('REQ-4.8-09: пул мал — добираем вопросами из списка, чтобы раунд был полным', () {
      final mistakes = [for (var i = 0; i < 8; i++) m('q${i.toString().padLeft(2, '0')}', 1, i)];
      final plan = buildRound(pool: pool.take(10).toList(), mistakes: mistakes, size: 10, maxRepeats: 3, rng: rng());
      expect(plan.ids.toSet(), hasLength(10));
    });

    test('REQ-4.8-09: ошибок меньше лимита — берутся все', () {
      final plan = buildRound(pool: pool, mistakes: [m('q07', 1, 1)], size: 10, maxRepeats: 3, rng: rng());
      expect(plan.repeatIds, {'q07'});
      expect(plan.ids, contains('q07'));
    });

    test('REQ-4.8-09: ошибки, которых нет в пуле этого уровня, не берутся', () {
      final plan = buildRound(pool: pool, mistakes: [m('other-level', 5, 1)], size: 10, maxRepeats: 3, rng: rng());
      expect(plan.repeatIds, isEmpty);
    });

    test('REQ-4.8-09: лимит повторов из конфига', () {
      final limit = configWith('mistakes.max_per_round', 1).mistakesMaxPerRound;
      final plan = buildRound(
        pool: pool,
        mistakes: [m('q01', 1, 1), m('q02', 1, 2)],
        size: 10,
        maxRepeats: limit,
        rng: rng(),
      );
      expect(plan.repeatIds, hasLength(1));
    });

    test('без ошибок — 10 разных вопросов, разные зёрна дают разный порядок', () {
      final a = buildRound(pool: pool, mistakes: const [], size: 10, maxRepeats: 3, rng: rng(1));
      final b = buildRound(pool: pool, mistakes: const [], size: 10, maxRepeats: 3, rng: rng(2));
      expect(a.ids.toSet(), hasLength(10));
      expect(a.ids, isNot(equals(b.ids)));
    });

    test('пул меньше раунда — берётся весь пул без повторов', () {
      final plan = buildRound(pool: pool.take(4).toList(), mistakes: const [], size: 10, maxRepeats: 3, rng: rng());
      expect(plan.ids.toSet(), pool.take(4).toSet());
    });
  });
}
