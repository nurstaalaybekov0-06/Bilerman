import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = realConfig();

  group('Табун', () {
    test('REQ-4.8-12: L1 — по одной лошади без таймера', () {
      final plan = planTabun(c, 1);
      expect(plan.herds, hasLength(10));
      expect(plan.herds.every((h) => h.length == 1), isTrue);
      expect(plan.isTimed, isFalse);
      expect(plan.timeFor(0), isNull);
    });

    test('REQ-4.8-14: L2 — табуны 3+3+3+1, L3 — 5+5; всего 10 лошадей', () {
      expect([for (final h in planTabun(c, 2).herds) h.length], [3, 3, 3, 1]);
      expect([for (final h in planTabun(c, 3).herds) h.length], [5, 5]);
      expect(planTabun(c, 3).horses, 10);
    });

    test('REQ-4.8-13: 10 с на каждую лошадь табуна', () {
      final plan = planTabun(c, 2);
      expect(plan.timeFor(0), const Duration(seconds: 30));
      expect(plan.timeFor(3), const Duration(seconds: 10));
      expect(planTabun(c, 3).timeFor(0), const Duration(seconds: 50));
    });

    test('REQ-4.8-13: время на лошадь и размер табуна — из конфига', () {
      final c2 = configWith('tabun.seconds_per_horse', 7);
      expect(planTabun(c2, 3).timeFor(0), const Duration(seconds: 35));
      final c3 = configWith('tabun.herd_size', {'1': 1, '2': 4, '3': 5});
      expect([for (final h in planTabun(c3, 2).herds) h.length], [4, 4, 2]);
    });

    test('REQ-4.8-15: +10 за верную лошадь; не разведённые к концу времени — ошибки', () {
      final s = RoundSession(RoundRules.standard(c));
      final herd = planTabun(c, 2).herds.first;
      expect(s.answer(herd[0], correct: true).totalPoints, 10);
      final expired = expireHerd(s, herd);
      expect([for (final r in expired) r.slot], [herd[1], herd[2]]);
      expect(expired.every((r) => !r.correct), isTrue);
      expect(s.streak, 0);
    });

    test('REQ-4.8-16: подсказка — на взятую лошадь: один слот, один загон', () {
      final s = RoundSession(RoundRules.standard(c));
      s.markHintUsed(1, balance: 100);
      expect(s.hintUsedOn(1), isTrue);
      expect(s.hintUsedOn(0), isFalse);
      final pen = pickHintElimination(
        candidates: ['ker', 'chabdar', 'boz'],
        correct: {'boz'},
        alreadyEliminated: const {},
        rng: rng(),
      );
      expect(pen, isIn(['ker', 'chabdar']));
    });
  });

  group('Всё блюдо', () {
    test('REQ-4.8-17: L1 — 10 заданий по одному устукану; L2 — 2×4; L3 — 2×6', () {
      expect(planDishes(c, 1).dishes, hasLength(10));
      expect(planDishes(c, 1).isWholeDish, isFalse);
      expect([for (final d in planDishes(c, 2).dishes) d.length], [4, 4]);
      expect([for (final d in planDishes(c, 3).dishes) d.length], [6, 6]);
    });

    test('REQ-4.8-19: раунд из двух блюд (конфиг)', () {
      expect(planDishes(configWith('dish.dishes_per_round', 3), 2).dishes, hasLength(3));
    });

    DishTracker tracker(RoundSession s, List<int> slots) =>
        DishTracker(session: s, slots: slots, respect: RespectMeter.fromConfig(c), perfectBonus: c.dishPerfectBonus);

    test('REQ-4.8-20: +10 за кусок и +20 за полностью верное блюдо (бонус без множителя)', () {
      final plan = planDishes(c, 2);
      final s = RoundSession(RoundRules.standard(c, evaluations: plan.pieces));
      final t = tracker(s, plan.dishes.first);
      for (final slot in plan.dishes.first) {
        t.answer(slot, correct: true);
      }
      expect(t.isDone, isTrue);
      expect(t.bonusAwarded, isTrue);
      expect(s.finish().bonusPoints, 20);
      expect(s.finish().answerPoints, 10 + 10 + 15 + 15);
    });

    test('REQ-4.8-20: ошибка на куске — бонуса за блюдо нет', () {
      final plan = planDishes(c, 2);
      final s = RoundSession(RoundRules.standard(c, evaluations: plan.pieces));
      final t = tracker(s, plan.dishes.first);
      t.answer(0, correct: true);
      t.answer(1, correct: false);
      t.answer(2, correct: true);
      t.answer(3, correct: true);
      expect(t.bonusAwarded, isFalse);
      expect(s.finish().bonusPoints, 0);
    });

    test('REQ-4.8-20: бонус за блюдо — из конфига', () {
      final c2 = configWith('dish.perfect_bonus', 33);
      final s = RoundSession(RoundRules.standard(c2, evaluations: 8));
      final t = DishTracker(
        session: s,
        slots: const [0, 1, 2, 3],
        respect: RespectMeter.fromConfig(c2),
        perfectBonus: c2.dishPerfectBonus,
      );
      for (var i = 0; i < 4; i++) {
        t.answer(i, correct: true);
      }
      expect(s.finish().bonusPoints, 33);
    });

    test('REQ-4.8-21: подсказка на выбранный кусок затемняет одного неверного родственника', () {
      final seats = ['chong_ata', 'chong_ene', 'ata', 'ene', 'tayake', 'kelin'];
      final eliminated = pickHintElimination(
        candidates: seats,
        correct: {'chong_ata', 'tayake'},
        alreadyEliminated: const {},
        rng: rng(),
      );
      expect(eliminated, isNotNull);
      expect({'chong_ata', 'tayake'}, isNot(contains(eliminated)));
    });

    test('REQ-4.8-40: шкала уважения: 100, −20 за ошибку; на нуле блюдо провалено', () {
      final s = RoundSession(RoundRules.standard(c, evaluations: 12));
      final t = tracker(s, [0, 1, 2, 3, 4, 5]);
      for (var i = 0; i < 4; i++) {
        t.answer(i, correct: false);
      }
      expect(t.respect.value, 20);
      expect(t.failed, isFalse);
      final r = t.answer(4, correct: false);
      expect(t.respect.value, 0);
      expect(t.failed, isTrue);
      expect(t.isDone, isTrue);
      // Оставшийся кусок засчитан ошибкой.
      expect([for (final a in r) a.slot], [4, 5]);
      expect(s.answerFor(5)!.correct, isFalse);
    });

    test('REQ-4.8-40: параметры шкалы — из конфига', () {
      final c2 = configWith('respect.penalty', 50);
      final m = RespectMeter.fromConfig(c2)..registerMistake();
      expect(m.value, 50);
      m.registerMistake();
      expect(m.failed, isTrue);
    });

    test('REQ-4.4-07 / A-14: блюдо «чистое» для списка ошибок только без ошибок и подсказок', () {
      final s = RoundSession(RoundRules.standard(c, evaluations: 8));
      final t = tracker(s, [0, 1, 2, 3]);
      s.markHintUsed(0, balance: 100);
      for (var i = 0; i < 4; i++) {
        t.answer(i, correct: true);
      }
      expect(t.isPerfect, isTrue);
      expect(t.cleanForMistakes, isFalse);
    });
  });

  group('вместимость уровней и загоны табуна', () {
    test('REQ-4.8-19 / A-30: «Всё блюдо» — нужно 2 блюда, оценок = блюда × куски', () {
      expect(playableEvaluations(c, GameId.dastorkon, 2, 2), 8);
      expect(playableEvaluations(c, GameId.dastorkon, 3, 5), 12);
      expect(playableEvaluations(c, GameId.dastorkon, 2, 1), 0);
      expect(playableEvaluations(c, GameId.dastorkon, 1, 12), 10);
      expect(playableEvaluations(c, GameId.jylkychy, 2, 4), 0);
      // Ревью гейта C: размер раунда «Жылкычы» — tabun.horses_per_round, а не round.size.
      expect(playableEvaluations(configWith('tabun.horses_per_round', 6), GameId.jylkychy, 2, 12), 6);
    });

    test('REQ-4.3-12 / A-25: загоны табуна содержат масти всех лошадей, их ровно 4 (L2) / 6 (L3)', () {
      const all = ['ker', 'chabdar', 'kuron', 'toru', 'boz', 'chaar'];
      for (var seed = 0; seed < 30; seed++) {
        final pens = herdPens(
          horseColors: ['ker', 'boz', 'boz'],
          firstHorsePens: ['ker', 'chabdar', 'kuron', 'toru'],
          allColors: all,
          count: 4,
          rng: rng(seed),
        );
        expect(pens.toSet(), hasLength(4));
        expect(pens, containsAll(['ker', 'boz']));
      }
      expect(
        herdPens(horseColors: ['ker'], firstHorsePens: all, allColors: all, count: 6, rng: rng()).toSet(),
        all.toSet(),
      );
    });
  });
}
