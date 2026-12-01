import '../config/game_config.dart';
import 'riddle_lines.dart';

/// Параметры одного раунда, собранные из конфига под игру и уровень.
/// Раунд состоит из N «оценок» (слотов): вопрос, лошадь табуна или кусок блюда.
class RoundRules {
  const RoundRules({
    required this.evaluations,
    required this.requiredCorrect,
    required this.correctPoints,
    required this.streakTiers,
    required this.hintPrice,
    required this.hintsPerSlot,
    required this.hintsPerRound,
    this.hintsEnabled = true,
    this.timeLimit,
    this.speedBonus,
    this.speedBonusWithHint = true,
    this.riddleLines,
  });

  /// Обычный раунд (10 вопросов). Для «Чечен» добавляются таймер и бонус за скорость.
  /// [earnPoints] = false — тренировка (повтор задания дня, D24): ответы оцениваются и серия
  /// растёт, но очков за ответы и скорость нет.
  factory RoundRules.standard(
    GameConfig c, {
    int? evaluations,
    bool timed = false,
    bool hintsEnabled = true,
    bool earnPoints = true,
  }) {
    final n = evaluations ?? c.roundSize;
    return RoundRules(
      evaluations: n,
      requiredCorrect: c.requiredCorrect(n),
      correctPoints: earnPoints ? c.correctPoints : 0,
      streakTiers: c.streakTiers,
      hintPrice: c.hintPrice,
      hintsPerSlot: c.hintsPerQuestion,
      hintsPerRound: c.hintsPerRound,
      hintsEnabled: hintsEnabled,
      timeLimit: timed ? c.chechenTimer : null,
      speedBonus: timed && earnPoints ? c.chechenSpeedBonus : null,
      speedBonusWithHint: c.chechenSpeedBonusWithHint,
      riddleLines: timed && earnPoints ? c.chechenRiddleLines : null,
    );
  }

  final int evaluations;
  final int requiredCorrect;
  final int correctPoints;
  final List<StreakTier> streakTiers;
  final int hintPrice;
  final int hintsPerSlot;
  final int hintsPerRound;
  final bool hintsEnabled;
  final Duration? timeLimit;
  final SpeedBonusConfig? speedBonus;
  final bool speedBonusWithHint;

  /// Загадка по строчкам «Чечен» (ТЗ 4.8): очки за ответ по открытым строкам вместо бонуса за скорость.
  final RiddleLinesConfig? riddleLines;

  /// Множитель для серии длины [streak]; ниже первого порога — ×1.
  double multiplierFor(int streak) {
    var m = 1.0;
    for (final t in streakTiers) {
      if (streak >= t.min) m = t.multiplier;
    }
    return m;
  }
}

enum HintBlock { none, disabled, alreadyUsedOnSlot, roundLimit, notEnoughPoints, slotAnswered }

class HintCheck {
  const HintCheck(this.block, this.price);

  final HintBlock block;
  final int price;

  bool get available => block == HintBlock.none;
}

class AnswerResult {
  const AnswerResult({
    required this.slot,
    required this.correct,
    required this.usedHint,
    required this.timedOut,
    required this.basePoints,
    required this.multiplier,
    required this.speedBonus,
    required this.streakBefore,
    required this.streakAfter,
  });

  final int slot;
  final bool correct;
  final bool usedHint;
  final bool timedOut;

  /// Очки за ответ с учётом множителя серии (без бонусов).
  final int basePoints;
  final double multiplier;

  /// Бонус за скорость — множитель на него не действует (ТЗ 4.8).
  final int speedBonus;
  final int streakBefore;
  final int streakAfter;

  int get totalPoints => basePoints + speedBonus;
  bool get multiplierChanged => multiplier != 1.0 && streakAfter != streakBefore;
}

enum BonusKind { dishPerfect }

class RoundOutcome {
  const RoundOutcome({
    required this.evaluations,
    required this.correct,
    required this.requiredCorrect,
    required this.answerPoints,
    required this.bonusPoints,
    required this.answers,
  });

  final int evaluations;
  final int correct;
  final int requiredCorrect;

  /// Очки за ответы (с множителем и бонусом скорости).
  final int answerPoints;

  /// Бонусы внутри раунда (за блюдо); бонус за уровень считается отдельно (LevelProgress).
  final int bonusPoints;
  final List<AnswerResult> answers;

  bool get passed => correct >= requiredCorrect;
  int get roundPoints => answerPoints + bonusPoints;
  List<AnswerResult> get mistakes => [
    for (final a in answers)
      if (!a.correct) a,
  ];
}

/// Состояние раунда: серия, подсказки, очки. Не знает о кошельке и хранилище —
/// баланс передаётся снаружи, начисление делает слой данных (ASSUMPTIONS A-01).
class RoundSession {
  RoundSession(this.rules);

  final RoundRules rules;

  final Map<int, AnswerResult> _answers = {};
  final Map<int, int> _hintsBySlot = {};
  int _streak = 0;
  int _hintsUsed = 0;
  int _bonusPoints = 0;

  int get streak => _streak;
  double get multiplier => rules.multiplierFor(_streak);
  int get hintsUsed => _hintsUsed;
  int get hintsLeft => rules.hintsPerRound - _hintsUsed;
  int get answeredCount => _answers.length;
  int get correctCount => _answers.values.where((a) => a.correct).length;
  bool get isComplete => _answers.length >= rules.evaluations;
  bool isAnswered(int slot) => _answers.containsKey(slot);
  AnswerResult? answerFor(int slot) => _answers[slot];
  bool hintUsedOn(int slot) => (_hintsBySlot[slot] ?? 0) > 0;
  int get roundPoints => _answers.values.fold(0, (s, a) => s + a.totalPoints) + _bonusPoints;

  HintCheck checkHint(int slot, {required int balance}) {
    _checkSlot(slot);
    HintBlock block;
    if (!rules.hintsEnabled) {
      block = HintBlock.disabled;
    } else if (_answers.containsKey(slot)) {
      block = HintBlock.slotAnswered;
    } else if ((_hintsBySlot[slot] ?? 0) >= rules.hintsPerSlot) {
      block = HintBlock.alreadyUsedOnSlot;
    } else if (_hintsUsed >= rules.hintsPerRound) {
      block = HintBlock.roundLimit;
    } else if (balance < rules.hintPrice) {
      block = HintBlock.notEnoughPoints;
    } else {
      block = HintBlock.none;
    }
    return HintCheck(block, rules.hintPrice);
  }

  /// Отмечает подсказку как использованную. Вызывать после показа подсказки;
  /// повторный вызов для того же слота — ошибка (защита от двойного тапа).
  void markHintUsed(int slot, {required int balance}) {
    final check = checkHint(slot, balance: balance);
    if (!check.available) throw StateError('подсказка недоступна: ${check.block}');
    _hintsBySlot[slot] = (_hintsBySlot[slot] ?? 0) + 1;
    _hintsUsed++;
  }

  /// Регистрирует ответ на слот. [elapsed] нужен только для раундов с таймером:
  /// ответ после истечения времени — неверный, независимо от [correct] (ТЗ 4.3).
  /// [linesShown] — загадка по строчкам: сколько строк открыто к моменту ответа (ТЗ 4.8).
  AnswerResult answer(int slot, {required bool correct, Duration? elapsed, int? linesShown}) {
    _checkSlot(slot);
    if (_answers.containsKey(slot)) throw StateError('слот $slot уже отвечен');

    final limit = rules.timeLimit;
    final timedOut = limit != null && elapsed != null && elapsed >= limit;
    final isCorrect = correct && !timedOut;
    final usedHint = hintUsedOn(slot);
    final before = _streak;

    var base = 0;
    var mult = 1.0;
    var speed = 0;
    if (isCorrect) {
      // Ответ с подсказкой серию не увеличивает и не сбрасывает (Q2).
      if (!usedHint) _streak++;
      mult = rules.multiplierFor(_streak);
      final riddle = rules.riddleLines;
      final byLines = riddle != null && linesShown != null;
      // Загадка по строчкам (ТЗ 4.8, D33): база 20/15/10 по числу открытых строк умножается
      // на серию и заменяет бонус за скорость.
      final points = byLines ? riddleLinePoints(riddle, linesShown) : rules.correctPoints;
      base = (points * mult - 1e-9).ceil();
      final bonus = rules.speedBonus;
      if (byLines) {
        speed = 0;
      } else if (bonus != null &&
          elapsed != null &&
          elapsed < bonus.within &&
          (!usedHint || rules.speedBonusWithHint)) {
        speed = bonus.points;
      }
    } else {
      _streak = 0;
    }

    final result = AnswerResult(
      slot: slot,
      correct: isCorrect,
      usedHint: usedHint,
      timedOut: timedOut,
      basePoints: base,
      multiplier: mult,
      speedBonus: speed,
      streakBefore: before,
      streakAfter: _streak,
    );
    _answers[slot] = result;
    return result;
  }

  /// Бонус внутри раунда (за полностью верное блюдо). Множитель не применяется (A-10).
  void addBonus(BonusKind kind, int points) {
    if (points < 0) throw ArgumentError.value(points, 'points');
    _bonusPoints += points;
  }

  RoundOutcome finish() {
    final ordered = _answers.keys.toList()..sort();
    final answers = [for (final k in ordered) _answers[k]!];
    return RoundOutcome(
      evaluations: rules.evaluations,
      correct: correctCount,
      requiredCorrect: rules.requiredCorrect,
      answerPoints: answers.fold(0, (s, a) => s + a.totalPoints),
      bonusPoints: _bonusPoints,
      answers: answers,
    );
  }

  void _checkSlot(int slot) {
    if (slot < 0 || slot >= rules.evaluations) throw RangeError.range(slot, 0, rules.evaluations - 1, 'slot');
  }
}
