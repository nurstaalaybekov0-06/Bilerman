import '../game_id.dart';

/// Запись таблицы `mistakes` (ТЗ 4.6) + игра и уровень для выборки повторов.
class MistakeEntry {
  const MistakeEntry({
    required this.questionId,
    required this.game,
    required this.level,
    required this.mistakesCount,
    required this.correctStreak,
    required this.lastAnswerAt,
  });

  final String questionId;
  final GameId game;
  final int level;
  final int mistakesCount;
  final int correctStreak;
  final DateTime lastAnswerAt;

  MistakeEntry copyWith({int? mistakesCount, int? correctStreak, DateTime? lastAnswerAt}) => MistakeEntry(
    questionId: questionId,
    game: game,
    level: level,
    mistakesCount: mistakesCount ?? this.mistakesCount,
    correctStreak: correctStreak ?? this.correctStreak,
    lastAnswerAt: lastAnswerAt ?? this.lastAnswerAt,
  );

  @override
  bool operator ==(Object other) =>
      other is MistakeEntry &&
      other.questionId == questionId &&
      other.game == game &&
      other.level == level &&
      other.mistakesCount == mistakesCount &&
      other.correctStreak == correctStreak &&
      other.lastAnswerAt == lastAnswerAt;

  @override
  int get hashCode => Object.hash(questionId, game, level, mistakesCount, correctStreak, lastAnswerAt);
}

/// Что сделать с записью после ответа.
sealed class MistakeChange {
  const MistakeChange();
}

class MistakeUpsert extends MistakeChange {
  const MistakeUpsert(this.entry);
  final MistakeEntry entry;
}

class MistakeRemove extends MistakeChange {
  const MistakeRemove(this.questionId);
  final String questionId;
}

class MistakeNoop extends MistakeChange {
  const MistakeNoop();
}

/// Правило «возврата ошибок» (ТЗ 4.8).
class MistakesPolicy {
  const MistakesPolicy({required this.removeAfterCorrectStreak});

  final int removeAfterCorrectStreak;

  MistakeChange apply({
    required MistakeEntry? existing,
    required String questionId,
    required GameId game,
    required int level,
    required bool correct,
    required bool usedHint,
    required DateTime now,
  }) {
    if (!correct) {
      return MistakeUpsert(
        existing?.copyWith(mistakesCount: existing.mistakesCount + 1, correctStreak: 0, lastAnswerAt: now) ??
            MistakeEntry(
              questionId: questionId,
              game: game,
              level: level,
              mistakesCount: 1,
              correctStreak: 0,
              lastAnswerAt: now,
            ),
      );
    }
    if (existing == null) return const MistakeNoop();
    if (usedHint) {
      // «Два раза подряд без подсказки»: ответ с подсказкой прерывает цепочку (A-22).
      return MistakeUpsert(existing.copyWith(correctStreak: 0, lastAnswerAt: now));
    }
    final streak = existing.correctStreak + 1;
    if (streak >= removeAfterCorrectStreak) return MistakeRemove(questionId);
    return MistakeUpsert(existing.copyWith(correctStreak: streak, lastAnswerAt: now));
  }
}
