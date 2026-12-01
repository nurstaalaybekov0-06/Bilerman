import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

RoundSession session({GameConfig? c, bool timed = false, bool hints = true}) =>
    RoundSession(RoundRules.standard(c ?? realConfig(), timed: timed, hintsEnabled: hints));

/// Отвечает подряд по шаблону: '+' верно, '-' неверно, 'h' верно с подсказкой.
List<AnswerResult> play(RoundSession s, String pattern, {int balance = 1000}) {
  final out = <AnswerResult>[];
  for (var i = 0; i < pattern.length; i++) {
    final ch = pattern[i];
    final slot = s.answeredCount;
    if (ch == 'h') s.markHintUsed(slot, balance: balance);
    out.add(s.answer(slot, correct: ch != '-'));
  }
  return out;
}

void main() {
  group('очки и раунд', () {
    test('REQ-4.2-06: раунд — 10 оценок; больше слотов нет', () {
      final s = session();
      expect(s.rules.evaluations, 10);
      play(s, '++++++++++');
      expect(s.isComplete, isTrue);
      expect(() => s.answer(10, correct: true), throwsRangeError);
    });

    test('REQ-4.2-07: верный ответ без серии — 10 очков, неверный — 0', () {
      final r = play(session(), '+-');
      expect(r[0].totalPoints, 10);
      expect(r[1].totalPoints, 0);
    });

    test('REQ-4.2-07: смена correct_points в конфиге меняет очки', () {
      final r = play(session(c: configWith('scoring.correct_points', 12)), '+');
      expect(r.single.totalPoints, 12);
    });

    test('REQ-4.2-05: уровень пройден при 7 верных из 10, не пройден при 6', () {
      final pass = session();
      play(pass, '+++++++---');
      expect(pass.finish().passed, isTrue);
      final fail = session();
      play(fail, '++++++----');
      expect(fail.finish().passed, isFalse);
    });

    test('REQ-4.2-05: порог берётся из конфига (pass_ratio 0.8 → нужно 8)', () {
      final s = session(c: configWith('levels.pass_ratio', 0.8));
      play(s, '+++++++---');
      expect(s.finish().passed, isFalse);
      expect(s.finish().requiredCorrect, 8);
    });

    test('REQ-4.8-11: вопрос из списка ошибок оценивается как обычно (сессия не различает повторы)', () {
      final plan = buildRound(
        pool: [for (var i = 0; i < 10; i++) 'q$i'],
        mistakes: [
          MistakeEntry(
            questionId: 'q3',
            game: GameId.tuugandar,
            level: 1,
            mistakesCount: 2,
            correctStreak: 0,
            lastAnswerAt: DateTime.utc(2026),
          ),
        ],
        size: 10,
        maxRepeats: 3,
        rng: rng(),
      );
      final s = session();
      final slot = plan.ids.indexOf('q3');
      expect(s.answer(slot, correct: true).totalPoints, 10);
    });

    test('повторный ответ на тот же слот запрещён (быстрые повторные тапы)', () {
      final s = session();
      s.answer(0, correct: true);
      expect(() => s.answer(0, correct: false), throwsStateError);
      expect(s.correctCount, 1);
    });
  });

  group('серия', () {
    test('REQ-4.8-01: 3 подряд — ×1,5 (третий ответ даёт 15)', () {
      final r = play(session(), '++++');
      expect([for (final a in r) a.totalPoints], [10, 10, 15, 15]);
      expect(r[2].multiplier, 1.5);
    });

    test('REQ-4.8-02: 5 и более подряд — ×2', () {
      final r = play(session(), '+++++++');
      expect([for (final a in r) a.totalPoints], [10, 10, 15, 15, 20, 20, 20]);
    });

    test('REQ-4.8-03: неверный ответ сбрасывает серию', () {
      final s = session();
      final r = play(s, '+++-++');
      expect(r[3].streakAfter, 0);
      expect(r[4].totalPoints, 10);
      expect(r[5].totalPoints, 10);
      expect(s.streak, 2);
    });

    test('REQ-4.8-04: ответ с подсказкой приносит очки, но серию не увеличивает (Q2)', () {
      final s = session();
      final r = play(s, '++h+');
      expect(r[2].correct, isTrue);
      expect(r[2].totalPoints, 10);
      expect(r[2].streakAfter, 2);
      expect(r[3].streakAfter, 3);
      expect(r[3].totalPoints, 15);
    });

    test('REQ-4.2-18: ответ с подсказкой — по множителю текущей серии (Q2)', () {
      final r = play(session(), '++++h');
      expect(r[4].streakAfter, 4);
      expect(r[4].totalPoints, 15);
    });

    test('REQ-4.8-05: серия обнуляется в начале нового раунда', () {
      final first = session();
      play(first, '+++++');
      expect(first.streak, 5);
      expect(session().streak, 0);
    });

    test('REQ-4.8-07: пороги и множители серии — из конфига', () {
      final c = configWith('streak.tiers', [
        {'min': 2, 'multiplier': 3},
      ]);
      final r = play(session(c: c), '+++');
      expect([for (final a in r) a.totalPoints], [10, 30, 30]);
    });
  });

  group('Чечен: таймер и бонус за скорость', () {
    test('REQ-4.3-18: таймер 30 с — ответ на 30-й секунде засчитан неверным', () {
      final s = session(timed: true);
      expect(s.rules.timeLimit, const Duration(seconds: 30));
      final r = s.answer(0, correct: true, elapsed: const Duration(seconds: 30));
      expect(r.correct, isFalse);
      expect(r.timedOut, isTrue);
    });

    test('REQ-4.3-20: истечение таймера — неверно, серия сбрасывается', () {
      final s = session(timed: true);
      s.answer(0, correct: true, elapsed: const Duration(seconds: 12));
      s.answer(1, correct: true, elapsed: const Duration(seconds: 12));
      final r = s.answer(2, correct: true, elapsed: const Duration(seconds: 31));
      expect(r.correct, isFalse);
      expect(s.streak, 0);
    });

    test('REQ-4.3-19: ответ быстрее 10 с — +5; ровно 10 с — без бонуса', () {
      final s = session(timed: true);
      expect(s.answer(0, correct: true, elapsed: const Duration(milliseconds: 9999)).totalPoints, 15);
      expect(s.answer(1, correct: true, elapsed: const Duration(seconds: 10)).totalPoints, 10);
    });

    test('REQ-4.8-06: множитель серии не применяется к бонусу за скорость', () {
      final s = session(timed: true);
      const fast = Duration(seconds: 3);
      for (var i = 0; i < 4; i++) {
        s.answer(i, correct: true, elapsed: fast);
      }
      final r = s.answer(4, correct: true, elapsed: fast);
      expect(r.multiplier, 2.0);
      expect(r.basePoints, 20);
      expect(r.speedBonus, 5);
      expect(r.totalPoints, 25);
    });

    test('REQ-4.3-19: бонус за скорость из конфига', () {
      final c = configWith('chechen.speed_bonus', {'within_seconds': 5, 'points': 7});
      final s = session(c: c, timed: true);
      expect(s.answer(0, correct: true, elapsed: const Duration(seconds: 4)).speedBonus, 7);
      expect(s.answer(1, correct: true, elapsed: const Duration(seconds: 6)).speedBonus, 0);
    });

    test('без таймера бонуса за скорость нет', () {
      final s = session();
      expect(s.answer(0, correct: true, elapsed: const Duration(seconds: 1)).speedBonus, 0);
    });
  });

  group('подсказки', () {
    test('REQ-4.2-13: цена подсказки 20; при балансе 19 — недоступна', () {
      final s = session();
      expect(s.checkHint(0, balance: 20).available, isTrue);
      expect(s.checkHint(0, balance: 20).price, 20);
      expect(s.checkHint(0, balance: 19).block, HintBlock.notEnoughPoints);
    });

    test('REQ-4.2-13: смена цены в конфиге меняет доступность', () {
      final s = session(c: configWith('hint.price', 30));
      expect(s.checkHint(0, balance: 25).block, HintBlock.notEnoughPoints);
      expect(s.checkHint(0, balance: 30).available, isTrue);
    });

    test('REQ-4.2-16: при нехватке очков подсказка неактивна (кнопку нельзя нажать)', () {
      final s = session();
      expect(() => s.markHintUsed(0, balance: 10), throwsStateError);
      expect(s.hintsUsed, 0);
    });

    test('REQ-4.2-14: одна подсказка на вопрос; двойной тап не тратит вторую', () {
      final s = session();
      s.markHintUsed(0, balance: 100);
      expect(s.checkHint(0, balance: 100).block, HintBlock.alreadyUsedOnSlot);
      expect(() => s.markHintUsed(0, balance: 100), throwsStateError);
      expect(s.hintsUsed, 1);
    });

    test('REQ-4.2-15: не более трёх подсказок за раунд', () {
      final s = session();
      for (var i = 0; i < 3; i++) {
        s.markHintUsed(i, balance: 100);
      }
      expect(s.checkHint(3, balance: 100).block, HintBlock.roundLimit);
      expect(s.hintsLeft, 0);
    });

    test('REQ-4.2-15: лимит подсказок за раунд из конфига', () {
      final s = session(c: configWith('hint.per_round', 1));
      s.markHintUsed(0, balance: 100);
      expect(s.checkHint(1, balance: 100).block, HintBlock.roundLimit);
    });

    test('после ответа подсказку на этот вопрос взять нельзя', () {
      final s = session();
      s.answer(0, correct: false);
      expect(s.checkHint(0, balance: 100).block, HintBlock.slotAnswered);
    });

    test('REQ-4.8-27: в раунде без подсказок (экзамен) они недоступны', () {
      expect(session(hints: false).checkHint(0, balance: 1000).block, HintBlock.disabled);
    });
  });

  group('итоги', () {
    test('REQ-4.2-20: итог раунда — очки, верные, список ошибок', () {
      final s = session();
      play(s, '+++-+++-++');
      final o = s.finish();
      expect(o.correct, 8);
      expect([for (final m in o.mistakes) m.slot], [3, 7]);
      expect(o.roundPoints, 10 + 10 + 15 + 0 + 10 + 10 + 15 + 0 + 10 + 10);
    });

    test('REQ-4.8-06: бонус внутри раунда (блюдо) не умножается', () {
      final s = session();
      play(s, '+++++');
      s.addBonus(BonusKind.dishPerfect, 20);
      expect(s.finish().bonusPoints, 20);
      expect(s.finish().answerPoints, 10 + 10 + 15 + 15 + 20);
    });
  });
}
