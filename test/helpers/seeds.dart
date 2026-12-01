import 'package:bilerman/data/store.dart';
import 'package:bilerman_core/bilerman_core.dart';

/// Прогресс для снимков: 340 очков, «Туугандар» пройдена (кереге), «Малчы» и «Чечен» — L1.
Future<void> seedProgress(GameStore store) async {
  await store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 340);
  for (final (g, lv) in [
    (GameId.tuugandar, 1),
    (GameId.tuugandar, 2),
    (GameId.tuugandar, 3),
    (GameId.malchy, 1),
    (GameId.chechen, 1),
  ]) {
    await store.commitRoundEnd(
      record: LevelRecord(
        game: g,
        level: lv,
        passed: true,
        bonusAwarded: true,
        bestCorrect: 9,
        bestScore: 150,
        plays: 1,
      ),
      levelBonus: 0,
      newParts: g == GameId.tuugandar && lv == 3 ? {YurtPart.kerege} : const {},
    );
  }
}
