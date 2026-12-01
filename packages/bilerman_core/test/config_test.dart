import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('конфиг', () {
    test('REQ-4.6-07: game_config.json содержит числа ТЗ п. 4.2 и 4.8', () {
      final c = realConfig();
      expect(c.roundSize, 10);
      expect(c.correctPoints, 10);
      expect(c.requiredCorrect(10), 7);
      expect(c.firstPassBonus, {1: 50, 2: 100, 3: 150});
      expect(c.hintPrice, 20);
      expect(c.hintsPerQuestion, 1);
      expect(c.hintsPerRound, 3);
      expect([for (final t in c.streakTiers) (t.min, t.multiplier)], [(3, 1.5), (5, 2.0)]);
      expect(c.mistakesMaxPerRound, 3);
      expect(c.mistakesRemoveAfterCorrectStreak, 2);
      expect(c.chechenTimer, const Duration(seconds: 30));
      expect(c.chechenSpeedBonus.within, const Duration(seconds: 10));
      expect(c.chechenSpeedBonus.points, 5);
      expect(c.tabunHerdSize, {1: 1, 2: 3, 3: 5});
      expect(c.tabunSecondsPerHorse, 10);
      expect(c.dishPieces, {1: 1, 2: 4, 3: 6});
      expect(c.dishesPerRound, 2);
      expect(c.dishPerfectBonus, 20);
    });

    test('REQ-4.6-08: параметры шкалы уважения и экзамена в конфиге', () {
      final c = realConfig();
      expect((c.respectStart, c.respectPenalty, c.respectFailAt), (100, 20, 0));
      expect((c.examQuestionsPerGame, c.examLevel, c.examPassCorrect), (3, 3, 12));
    });

    test('REQ-4.2-30: что убирает подсказка — задаётся в конфиге по игре', () {
      final c = realConfig();
      expect(c.hintEffects[GameId.tuugandar], HintEffect.removeWrongOption);
      expect(c.hintEffects[GameId.malchy], HintEffect.removeWrongOption);
      expect(c.hintEffects[GameId.chechen], HintEffect.removeWrongOption);
      expect(c.hintEffects[GameId.jylkychy], HintEffect.disableWrongPen);
      expect(c.hintEffects[GameId.dastorkon], HintEffect.disableWrongRecipient);
      expect(c.orderingHintEffect, HintEffect.pinOneItem);
      expect(configWith('hint.effects.malchy', 'pin_one_item').hintEffects[GameId.malchy], HintEffect.pinOneItem);
    });

    test('REQ-4.2-21 / D14: каждая часть юрты выдаётся ровно один раз, по порядку игр', () {
      final c = realConfig();
      expect(c.yurtParts, {
        GameId.tuugandar: YurtPart.kerege,
        GameId.jylkychy: YurtPart.uuk,
        GameId.malchy: YurtPart.eshik,
        GameId.chechen: YurtPart.tuurduk,
        GameId.dastorkon: YurtPart.chiy,
      });
      expect(c.yurtFinalPart, YurtPart.tunduk);
      expect(() => configWith('yurt.parts.malchy', 'kerege'), throwsA(isA<ConfigException>()));
    });

    test('порог 70 % без ошибки округления: 10→7, 8→6, 12→9', () {
      final c = realConfig();
      expect([c.requiredCorrect(10), c.requiredCorrect(8), c.requiredCorrect(12)], [7, 6, 9]);
    });

    test('битый конфиг — понятная ошибка с путём к полю', () {
      expect(() => GameConfig.fromJsonString('{'), throwsA(isA<ConfigException>()));
      expect(
        () => configWith('hint.price', -1),
        throwsA(isA<ConfigException>().having((e) => e.path, 'path', r'$.hint.price')),
      );
      expect(() => configWith('levels.pass_ratio', 1.5), throwsA(isA<ConfigException>()));
      expect(
        () => configWith('streak.tiers', [
          {'min': 5, 'multiplier': 2},
          {'min': 3, 'multiplier': 1.5},
        ]),
        throwsA(isA<ConfigException>()),
      );
      final raw = rawConfig()..remove('round');
      expect(() => GameConfig.fromJson(raw), throwsA(isA<ConfigException>().having((e) => e.path, 'path', r'$.round')));
    });
  });
}
