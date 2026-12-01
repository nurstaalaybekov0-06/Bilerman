import '../config/game_config.dart';
import '../game_id.dart';

/// Итог уровня в одной игре (таблица `level_progress`).
class LevelRecord {
  const LevelRecord({
    required this.game,
    required this.level,
    this.passed = false,
    this.bonusAwarded = false,
    this.bestCorrect = 0,
    this.bestScore = 0,
    this.plays = 0,
    this.bestTotal = 0,
  });

  final GameId game;
  final int level;
  final bool passed;
  final bool bonusAwarded;
  final int bestCorrect;
  final int bestScore;
  final int plays;

  /// Знаменатель лучшего результата: 10 вопросов, 8/12 кусков блюда, 15 финала (D41).
  /// 0 — уровень ещё не играли (или запись до миграции v2 — тогда показываем /10).
  final int bestTotal;

  @override
  bool operator ==(Object other) =>
      other is LevelRecord &&
      other.game == game &&
      other.level == level &&
      other.passed == passed &&
      other.bonusAwarded == bonusAwarded &&
      other.bestCorrect == bestCorrect &&
      other.bestScore == bestScore &&
      other.plays == plays &&
      other.bestTotal == bestTotal;

  @override
  int get hashCode => Object.hash(game, level, passed, bonusAwarded, bestCorrect, bestScore, plays, bestTotal);
}

class LevelUpdate {
  const LevelUpdate({required this.record, required this.levelBonus, required this.newlyPassed});

  final LevelRecord record;

  /// Бонус за первое прохождение; 0, если уже получен или уровень не пройден.
  final int levelBonus;
  final bool newlyPassed;
}

/// Прогресс уровней по всем играм (ТЗ 4.2).
class ProgressState {
  ProgressState(Iterable<LevelRecord> records) : _records = {for (final r in records) _key(r.game, r.level): r};

  final Map<String, LevelRecord> _records;

  static String _key(GameId g, int level) => '${g.id}#$level';

  LevelRecord record(GameId game, int level) => _records[_key(game, level)] ?? LevelRecord(game: game, level: level);

  bool isPassed(GameId game, int level) => record(game, level).passed;

  /// Уровень 1 открыт сразу; N+1 — после прохождения N.
  bool isUnlocked(GameId game, int level) => level == 1 || isPassed(game, level - 1);

  int passedLevels(GameId game, int levelCount) =>
      [for (var l = 1; l <= levelCount; l++) l].where((l) => isPassed(game, l)).length;

  /// Максимальный открытый уровень (для задания дня).
  int maxUnlockedLevel(GameId game, int levelCount) {
    var max = 1;
    for (var l = 2; l <= levelCount; l++) {
      if (isUnlocked(game, l)) max = l;
    }
    return max;
  }

  /// Применяет итог раунда. Бонус — только при первом прохождении (ТЗ 4.2).
  LevelUpdate applyRound({
    required GameConfig config,
    required GameId game,
    required int level,
    required bool passed,
    required int correct,
    required int score,
    int? total,
  }) {
    if (!isUnlocked(game, level)) throw StateError('уровень $level игры ${game.id} закрыт');
    final old = record(game, level);
    final bonus = passed && !old.bonusAwarded ? config.levelBonus(level) : 0;
    final n = total ?? config.roundSize;
    final oldTotal = old.bestTotal == 0 ? config.roundSize : old.bestTotal;
    // Лучший — по доле верных: 6/8 блюда лучше 7/10 (D41); при равной доле остаётся прежний.
    final better = old.plays == 0 || correct * oldTotal > old.bestCorrect * n;
    final updated = LevelRecord(
      game: game,
      level: level,
      passed: old.passed || passed,
      bonusAwarded: old.bonusAwarded || passed,
      bestCorrect: better ? correct : old.bestCorrect,
      bestTotal: better ? n : old.bestTotal,
      bestScore: score > old.bestScore ? score : old.bestScore,
      plays: old.plays + 1,
    );
    _records[_key(game, level)] = updated;
    return LevelUpdate(record: updated, levelBonus: bonus, newlyPassed: passed && !old.passed);
  }
}

/// Какие части юрты получены (ТЗ 4.2, Q4). Түндүк — за экзамен, а если экзамена
/// нет (`exam.enabled = false`) — за полное прохождение всех пяти игр.
Set<YurtPart> earnedYurtParts({required GameConfig config, required ProgressState progress, required bool examPassed}) {
  bool complete(GameId g) => progress.passedLevels(g, config.levelCount) >= config.yurtRequireLevels;

  final parts = <YurtPart>{
    for (final g in GameId.values)
      if (complete(g)) config.yurtParts[g]!,
  };
  final allGames = GameId.values.every(complete);
  if (config.examEnabled ? (examPassed && allGames) : allGames) {
    parts.add(config.yurtFinalPart);
  }
  return parts;
}
