import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = realConfig();
  final pools = {
    for (final g in GameId.values) g: [for (var i = 0; i < 12; i++) '${g.id}-$i'],
  };

  group('задание дня', () {
    test('D24: повтор — тренировка: ответы и серия считаются, очков за ответ и скорость нет', () {
      final s = RoundSession(RoundRules.standard(c, evaluations: 2, timed: true, earnPoints: false));
      final r = s.answer(0, correct: true, elapsed: const Duration(seconds: 2));
      expect((r.correct, r.basePoints, r.speedBonus, s.streak), (true, 0, 0, 1));
      expect(s.answer(1, correct: false, elapsed: const Duration(seconds: 3)).correct, isFalse);
      final normal = RoundSession(RoundRules.standard(c, evaluations: 1, timed: true));
      expect(normal.answer(0, correct: true, elapsed: const Duration(seconds: 2)).totalPoints, greaterThan(0));
    });

    test('REQ-4.8-22: по одному заданию из каждой игры', () {
      final sel = dailySelection(day: '2026-10-01', pools: pools);
      expect(sel.keys.toSet(), GameId.values.toSet());
      for (final e in sel.entries) {
        expect(pools[e.key], contains(e.value));
      }
    });

    test('REQ-4.8-23 / REQ-4.4-08: набор зависит только от даты — зафиксированный вектор', () {
      final a = dailySelection(day: '2026-10-01', pools: pools);
      // Порядок пула не влияет (после перезапуска JSON мог прочитаться иначе).
      final reversed = {for (final e in pools.entries) e.key: e.value.reversed.toList()};
      expect(dailySelection(day: '2026-10-01', pools: reversed), a);
      // Вектор зафиксирован при первом прогоне: изменение генератора ломает «один набор на день».
      expect(a.values.toList(), ['tuugandar-3', 'jylkychy-2', 'malchy-0', 'chechen-9', 'dastorkon-4']);
    });

    test('REQ-4.8-23: другой день — другой набор', () {
      final days = {
        for (var d = 1; d <= 10; d++)
          dailySelection(day: '2026-10-${d.toString().padLeft(2, '0')}', pools: pools).values.join(),
      };
      expect(days.length, greaterThan(5));
    });

    test('REQ-4.8-23: ключ дня — локальная дата; переход через полночь меняет день', () {
      expect(dayKey(DateTime(2026, 10, 1, 23, 59, 59)), '2026-10-01');
      expect(dayKey(DateTime(2026, 10, 2, 0, 0, 1)), '2026-10-02');
      expect(dayKey(DateTime(2027, 1, 5)), '2027-01-05');
    });

    test('A-20: недоступная игра пропускается', () {
      final sel = dailySelection(day: '2026-10-01', pools: {...pools, GameId.chechen: <String>[]});
      expect(sel.containsKey(GameId.chechen), isFalse);
      expect(sel, hasLength(4));
    });

    test('D24: +25 только за 5/5 и один раз в день; повтор разрешён без второй награды', () {
      final first = completeDaily(config: c, state: const DailyState(), day: '2026-10-01', correct: 5, total: 5);
      expect((first.reward, first.firstToday, first.state.rewardDay), (25, true, '2026-10-01'));
      final again = completeDaily(config: c, state: first.state, day: '2026-10-01', correct: 5, total: 5);
      expect((again.reward, again.firstToday), (0, false));
      expect(again.state.streakDays, first.state.streakDays);
    });

    test('D24: 4/5 — без награды; потом 5/5 в тот же день — единственные +25', () {
      final miss = completeDaily(config: c, state: const DailyState(), day: '2026-10-01', correct: 4, total: 5);
      expect((miss.reward, miss.state.streakDays), (0, 1));
      final retry = completeDaily(config: c, state: miss.state, day: '2026-10-01', correct: 5, total: 5);
      expect((retry.reward, retry.firstToday, retry.state.streakDays), (25, false, 1));
    });

    test('D25: серия растёт за первое выполнение дня даже с ошибками; разрыв — снова 1', () {
      var s = const DailyState();
      for (final day in ['2026-10-01', '2026-10-02', '2026-10-03']) {
        s = completeDaily(config: c, state: s, day: day, correct: 2, total: 5).state;
      }
      expect(s.streakDays, 3);
      expect(completeDaily(config: c, state: s, day: '2026-10-05', correct: 5, total: 5).state.streakDays, 1);
      // Переход месяца/года — «вчера» считается по календарю.
      final ny = completeDaily(
        config: c,
        state: const DailyState(lastDay: '2026-12-31', streakDays: 9),
        day: '2027-01-01',
        correct: 5,
        total: 5,
      );
      expect(ny.state.streakDays, 10);
    });

    test('REQ-4.8-25: размеры наград меняются конфигом', () {
      final c2 = configWith('daily.reward', 7);
      expect(completeDaily(config: c2, state: const DailyState(), day: '2026-10-01', correct: 5, total: 5).total, 7);
    });
  });

  group('финальное испытание', () {
    test('REQ-4.8-26: 15 заданий — по 3 из каждой игры', () {
      final sel = examSelection(config: c, pools: pools, rng: rng())!;
      expect(sel.values.every((l) => l.length == 3 && l.toSet().length == 3), isTrue);
      expect(examQuestionCount(c), 15);
    });

    test('REQ-4.8-26: не хватает заданий уровня 3 — испытание недоступно (null)', () {
      expect(
        examSelection(
          config: c,
          pools: {
            ...pools,
            GameId.chechen: ['x'],
          },
          rng: rng(),
        ),
        isNull,
      );
    });

    test('REQ-4.8-28: сдано при 12 и более верных (конфиг)', () {
      expect(examPassed(c, 11), isFalse);
      expect(examPassed(c, 12), isTrue);
      expect(examPassed(configWith('exam.pass_correct', 14), 13), isFalse);
    });

    test('REQ-4.8-29: открывается после остальных пяти частей, только если испытание включено', () {
      final five = {YurtPart.kerege, YurtPart.uuk, YurtPart.eshik, YurtPart.tuurduk, YurtPart.chiy};
      expect(examUnlocked(configWith('exam.enabled', false), five), isFalse, reason: 'exam.enabled = false');
      final on = c;
      expect(examUnlocked(on, five), isTrue);
      expect(examUnlocked(on, five.difference({YurtPart.chiy})), isFalse);
    });
  });
}
