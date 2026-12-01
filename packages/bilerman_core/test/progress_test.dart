import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = realConfig();

  LevelUpdate pass(ProgressState p, GameId g, int level, {bool passed = true, int correct = 8}) =>
      p.applyRound(config: c, game: g, level: level, passed: passed, correct: correct, score: correct * 10);

  group('уровни', () {
    test('REQ-4.2-04: уровень 1 открыт, 2 и 3 закрыты до прохождения предыдущего', () {
      final p = ProgressState([]);
      expect(p.isUnlocked(GameId.malchy, 1), isTrue);
      expect(p.isUnlocked(GameId.malchy, 2), isFalse);
      pass(p, GameId.malchy, 1);
      expect(p.isUnlocked(GameId.malchy, 2), isTrue);
      expect(p.isUnlocked(GameId.malchy, 3), isFalse);
      expect(() => pass(p, GameId.malchy, 3), throwsStateError);
    });

    test('REQ-4.2-04: непройденный раунд уровень не открывает', () {
      final p = ProgressState([]);
      pass(p, GameId.chechen, 1, passed: false, correct: 6);
      expect(p.isUnlocked(GameId.chechen, 2), isFalse);
    });

    test('REQ-4.2-08: бонус за первое прохождение 50 / 100 / 150', () {
      final p = ProgressState([]);
      expect(pass(p, GameId.tuugandar, 1).levelBonus, 50);
      expect(pass(p, GameId.tuugandar, 2).levelBonus, 100);
      expect(pass(p, GameId.tuugandar, 3).levelBonus, 150);
    });

    test('REQ-4.2-09: бонус один раз на уровень; повтор — 0', () {
      final p = ProgressState([]);
      expect(pass(p, GameId.tuugandar, 1).levelBonus, 50);
      expect(pass(p, GameId.tuugandar, 1).levelBonus, 0);
    });

    test('REQ-4.2-09: бонус в каждой игре отдельно', () {
      final p = ProgressState([]);
      expect(pass(p, GameId.tuugandar, 1).levelBonus, 50);
      expect(pass(p, GameId.malchy, 1).levelBonus, 50);
    });

    test('REQ-4.2-09: бонус не дают за непройденный раунд и дают при первом проходе позже', () {
      final p = ProgressState([]);
      expect(pass(p, GameId.dastorkon, 1, passed: false).levelBonus, 0);
      expect(pass(p, GameId.dastorkon, 1).levelBonus, 50);
    });

    test('REQ-4.2-09: отметка бонуса переживает восстановление из хранилища', () {
      final p = ProgressState([]);
      pass(p, GameId.jylkychy, 1);
      final restored = ProgressState([p.record(GameId.jylkychy, 1)]);
      expect(pass(restored, GameId.jylkychy, 1).levelBonus, 0);
    });

    test('REQ-4.2-08: бонусы из конфига', () {
      final c2 = configWith('levels.first_pass_bonus', {'1': 5, '2': 6, '3': 7});
      final p = ProgressState([]);
      final u = p.applyRound(config: c2, game: GameId.malchy, level: 1, passed: true, correct: 7, score: 70);
      expect(u.levelBonus, 5);
    });

    test('лучший результат и число попыток сохраняются', () {
      final p = ProgressState([]);
      pass(p, GameId.malchy, 1, correct: 9);
      pass(p, GameId.malchy, 1, correct: 7);
      final r = p.record(GameId.malchy, 1);
      expect((r.bestCorrect, r.plays), (9, 2));
    });
  });

  group('юрта', () {
    ProgressState allPassed(Iterable<GameId> games) {
      final p = ProgressState([]);
      for (final g in games) {
        for (var l = 1; l <= 3; l++) {
          pass(p, g, l);
        }
      }
      return p;
    }

    test('REQ-4.2-21: часть юрты — только за все 3 уровня игры', () {
      final p = ProgressState([]);
      pass(p, GameId.tuugandar, 1);
      pass(p, GameId.tuugandar, 2);
      expect(earnedYurtParts(config: c, progress: p, examPassed: false), isEmpty);
      pass(p, GameId.tuugandar, 3);
      expect(earnedYurtParts(config: c, progress: p, examPassed: false), {YurtPart.kerege});
    });

    test('REQ-4.2-22: без экзамена түндүк — за все пять игр', () {
      final off = configWith('exam.enabled', false);
      final four = allPassed(GameId.values.take(4));
      expect(earnedYurtParts(config: off, progress: four, examPassed: false), isNot(contains(YurtPart.tunduk)));
      final all = allPassed(GameId.values);
      expect(earnedYurtParts(config: off, progress: all, examPassed: false), YurtPart.values.toSet());
    });

    test('D14/D26: финал включён — пять частей за игры, түндүк только за сданный финал', () {
      final all = allPassed(GameId.values);
      expect(
        earnedYurtParts(config: c, progress: all, examPassed: false),
        YurtPart.values.toSet()..remove(YurtPart.tunduk),
      );
      expect(earnedYurtParts(config: c, progress: all, examPassed: true), YurtPart.values.toSet());
    });

    test('REQ-4.2-22: при включённом экзамене түндүк — только за сдачу', () {
      final c2 = configWith('exam.enabled', true);
      final all = allPassed(GameId.values);
      expect(earnedYurtParts(config: c2, progress: all, examPassed: false), isNot(contains(YurtPart.tunduk)));
      expect(earnedYurtParts(config: c2, progress: all, examPassed: true), contains(YurtPart.tunduk));
    });
  });

  group('кошелёк', () {
    test('REQ-4.2-17: баланс не уходит в минус — списание больше баланса отклоняется', () {
      expect(applyToBalance(20, -20), 0);
      expect(() => applyToBalance(19, -20), throwsA(isA<InsufficientBalance>()));
      expect(applyToBalance(0, 10), 10);
    });

    test('REQ-4.2-17: свойство — любая цепочка операций держит баланс ≥ 0', () {
      final r = SplitMix64(7);
      var balance = 0;
      for (var i = 0; i < 5000; i++) {
        final delta = r.nextInt(61) - 30;
        try {
          balance = applyToBalance(balance, delta);
        } on InsufficientBalance {
          // отклонено — баланс не изменился
        }
        expect(balance, greaterThanOrEqualTo(0));
      }
    });
  });
}
