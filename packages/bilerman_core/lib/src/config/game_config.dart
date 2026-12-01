import 'dart:convert';

import '../game_id.dart';

/// Ошибка разбора конфига: путь к полю и причина.
class ConfigException implements Exception {
  ConfigException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'ConfigException($path): $message';
}

/// Что убирает подсказка (ТЗ 4.2, таблица «Что убирает подсказка»).
enum HintEffect {
  removeWrongOption('remove_wrong_option'),
  disableWrongPen('disable_wrong_pen'),
  disableWrongRecipient('disable_wrong_recipient'),
  pinOneItem('pin_one_item');

  const HintEffect(this.id);
  final String id;
}

class StreakTier {
  const StreakTier({required this.min, required this.multiplier});

  final int min;
  final double multiplier;
}

/// «Чечен» — загадка по строчкам (ТЗ 4.8): очки по числу открытых строк.
class RiddleLinesConfig {
  const RiddleLinesConfig({required this.firstLinePoints, required this.step, required this.minPoints});

  final int firstLinePoints;
  final int step;
  final int minPoints;
}

class SpeedBonusConfig {
  const SpeedBonusConfig({required this.within, required this.points});

  final Duration within;
  final int points;
}

/// Все числа п. 4.2 и 4.8 — только отсюда. Разбор строгий: нет поля — исключение,
/// чтобы опечатка в JSON не превращалась в молчаливое значение по умолчанию.
class GameConfig {
  GameConfig._({
    required this.roundSize,
    required this.minRoundSize,
    required this.correctPoints,
    required this.levelCount,
    required this.passRatio,
    required this.firstPassBonus,
    required this.hintPrice,
    required this.hintsPerQuestion,
    required this.hintsPerRound,
    required this.hintEffects,
    required this.orderingHintEffect,
    required this.streakTiers,
    required this.mistakesMaxPerRound,
    required this.mistakesRemoveAfterCorrectStreak,
    required this.chechenTimer,
    required this.chechenSpeedBonus,
    required this.chechenSpeedBonusWithHint,
    required this.chechenRiddleLines,
    required this.tabunHorsesPerRound,
    required this.tabunHerdSize,
    required this.tabunSecondsPerHorse,
    required this.tabunWanderLevel,
    required this.tabunWanderPeriod,
    required this.perfLowFps,
    required this.perfLowFpsWindow,
    required this.dishesPerRound,
    required this.dishPieces,
    required this.dishPerfectBonus,
    required this.respectStart,
    required this.respectPenalty,
    required this.respectFailAt,
    required this.yurtRequireLevels,
    required this.yurtParts,
    required this.yurtFinalPart,
    required this.examEnabled,
    required this.examQuestionsPerGame,
    required this.examLevel,
    required this.examPassCorrect,
    required this.dailyEnabled,
    required this.dailyReward,
    required this.dailyStreakBonusPerDay,
    required this.dailyStreakBonusMax,
    required this.dailyRewardRequiresPerfect,
    required this.dailyRepeatAnswerPoints,
  });

  final int roundSize;

  /// Меньше заданий на уровне — уровень недоступен: «мазмун жетишсиз» (A-30).
  final int minRoundSize;
  final int correctPoints;
  final int levelCount;
  final double passRatio;
  final Map<int, int> firstPassBonus;
  final int hintPrice;
  final int hintsPerQuestion;
  final int hintsPerRound;
  final Map<GameId, HintEffect> hintEffects;
  final HintEffect orderingHintEffect;
  final List<StreakTier> streakTiers;
  final int mistakesMaxPerRound;
  final int mistakesRemoveAfterCorrectStreak;
  final Duration chechenTimer;
  final SpeedBonusConfig chechenSpeedBonus;
  final bool chechenSpeedBonusWithHint;

  /// Загадка по строчкам: заменяет бонус за скорость (ТЗ 4.8).
  final RiddleLinesConfig chechenRiddleLines;
  final int tabunHorsesPerRound;
  final Map<int, int> tabunHerdSize;
  final int tabunSecondsPerHorse;

  /// Бродящие лошади (ТЗ 4.8): на каком уровне табун бродит (0 — нигде) и период движения.
  final int tabunWanderLevel;
  final Duration tabunWanderPeriod;

  /// ТЗ 4.9: упрощённая графика предлагается, если частота кадров «долго» ниже [perfLowFps];
  /// «долго» — [perfLowFpsWindow] непрерывной отрисовки.
  final int perfLowFps;
  final Duration perfLowFpsWindow;
  final int dishesPerRound;
  final Map<int, int> dishPieces;
  final int dishPerfectBonus;
  final int respectStart;
  final int respectPenalty;
  final int respectFailAt;
  final int yurtRequireLevels;
  final Map<GameId, YurtPart> yurtParts;
  final YurtPart yurtFinalPart;
  final bool examEnabled;
  final int examQuestionsPerGame;
  final int examLevel;
  final int examPassCorrect;
  final bool dailyEnabled;
  final int dailyReward;
  final int dailyStreakBonusPerDay;
  final int dailyStreakBonusMax;

  /// Награда дня — только за все верные ответы (+25 за 5/5, D24).
  final bool dailyRewardRequiresPerfect;

  /// Начислять ли очки за ответы при повторном прохождении задания в тот же день (D24: нет).
  final bool dailyRepeatAnswerPoints;

  /// Сколько верных нужно, чтобы пройти раунд из [evaluations] оценок (Q3: ceil(доля × N)).
  int requiredCorrect(int evaluations) {
    // Эпсилон гасит ошибку double: 0.7 × 10 не должно стать 8.
    return (passRatio * evaluations - 1e-9).ceil();
  }

  int levelBonus(int level) => firstPassBonus[level] ?? 0;

  /// Длина раунда при пуле из [pool] заданий: не больше [roundSize] (A-25); 0 — уровень недоступен (A-30).
  int roundSizeFor(int pool) => pool < minRoundSize ? 0 : (pool < roundSize ? pool : roundSize);

  static GameConfig fromJsonString(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw ConfigException(r'$', 'битый JSON: ${e.message}');
    }
    return fromJson(_asMap(decoded, r'$'));
  }

  static GameConfig fromJson(Map<String, Object?> json) {
    final r = _Reader(json, r'$');
    final round = r.map('round');
    final scoring = r.map('scoring');
    final levels = r.map('levels');
    final hint = r.map('hint');
    final streak = r.map('streak');
    final mistakes = r.map('mistakes');
    final chechen = r.map('chechen');
    final speed = chechen.map('speed_bonus');
    final riddle = chechen.map('riddle_lines');
    final tabun = r.map('tabun');
    final wander = tabun.map('wander');
    final perf = r.map('performance');
    final dish = r.map('dish');
    final respect = r.map('respect');
    final yurt = r.map('yurt');
    final exam = r.map('exam');
    final daily = r.map('daily');

    final levelCount = levels.positiveInt('count');
    final effects = hint.map('effects');
    final hintEffects = <GameId, HintEffect>{for (final g in GameId.values) g: effects.hintEffect(g.id)};

    final tiers = <StreakTier>[];
    final rawTiers = streak.list('tiers');
    for (var i = 0; i < rawTiers.length; i++) {
      final t = _Reader(_asMap(rawTiers[i], '${streak.path}.tiers[$i]'), '${streak.path}.tiers[$i]');
      final tier = StreakTier(min: t.positiveInt('min'), multiplier: t.positiveDouble('multiplier'));
      if (tiers.isNotEmpty && tier.min <= tiers.last.min) {
        throw ConfigException(t.path, 'пороги серии должны возрастать');
      }
      tiers.add(tier);
    }

    final partsRaw = yurt.map('parts');
    final parts = <GameId, YurtPart>{for (final g in GameId.values) g: partsRaw.yurtPart(g.id)};
    final finalPart = yurt.yurtPart('final_part');
    final allParts = {...parts.values, finalPart};
    if (allParts.length != YurtPart.values.length) {
      throw ConfigException(yurt.path, 'каждая часть юрты должна выдаваться ровно один раз');
    }

    return GameConfig._(
      roundSize: round.positiveInt('size'),
      minRoundSize: round.positiveInt('min_size'),
      correctPoints: scoring.positiveInt('correct_points'),
      levelCount: levelCount,
      passRatio: levels.ratio('pass_ratio'),
      firstPassBonus: levels.levelMap('first_pass_bonus', levelCount, allowZero: true),
      hintPrice: hint.positiveInt('price'),
      hintsPerQuestion: hint.positiveInt('per_question'),
      hintsPerRound: hint.nonNegativeInt('per_round'),
      hintEffects: hintEffects,
      orderingHintEffect: effects.hintEffect('ordering'),
      streakTiers: List.unmodifiable(tiers),
      mistakesMaxPerRound: mistakes.nonNegativeInt('max_per_round'),
      mistakesRemoveAfterCorrectStreak: mistakes.positiveInt('remove_after_correct_streak'),
      chechenTimer: Duration(seconds: chechen.positiveInt('timer_seconds')),
      chechenSpeedBonus: SpeedBonusConfig(
        within: Duration(seconds: speed.positiveInt('within_seconds')),
        points: speed.nonNegativeInt('points'),
      ),
      chechenSpeedBonusWithHint: chechen.boolean('speed_bonus_with_hint'),
      chechenRiddleLines: RiddleLinesConfig(
        firstLinePoints: riddle.positiveInt('first_line_points'),
        step: riddle.nonNegativeInt('step'),
        minPoints: riddle.positiveInt('min_points'),
      ),
      tabunHorsesPerRound: tabun.positiveInt('horses_per_round'),
      tabunHerdSize: tabun.levelMap('herd_size', levelCount),
      tabunSecondsPerHorse: tabun.positiveInt('seconds_per_horse'),
      tabunWanderLevel: wander.nonNegativeInt('level'),
      tabunWanderPeriod: Duration(seconds: wander.positiveInt('period_seconds')),
      perfLowFps: perf.positiveInt('low_fps'),
      perfLowFpsWindow: Duration(seconds: perf.positiveInt('low_fps_seconds')),
      dishesPerRound: dish.positiveInt('dishes_per_round'),
      dishPieces: dish.levelMap('pieces', levelCount),
      dishPerfectBonus: dish.nonNegativeInt('perfect_bonus'),
      respectStart: respect.positiveInt('start'),
      respectPenalty: respect.positiveInt('penalty'),
      respectFailAt: respect.nonNegativeInt('fail_at'),
      yurtRequireLevels: yurt.positiveInt('require_levels'),
      yurtParts: parts,
      yurtFinalPart: finalPart,
      examEnabled: exam.boolean('enabled'),
      examQuestionsPerGame: exam.positiveInt('questions_per_game'),
      examLevel: exam.positiveInt('level'),
      examPassCorrect: exam.positiveInt('pass_correct'),
      dailyEnabled: daily.boolean('enabled'),
      dailyReward: daily.nonNegativeInt('reward'),
      dailyStreakBonusPerDay: daily.nonNegativeInt('streak_bonus_per_day'),
      dailyStreakBonusMax: daily.nonNegativeInt('streak_bonus_max'),
      dailyRewardRequiresPerfect: daily.boolean('reward_requires_perfect'),
      dailyRepeatAnswerPoints: daily.boolean('repeat_answer_points'),
    );
  }
}

Map<String, Object?> _asMap(Object? value, String path) {
  if (value is Map<String, Object?>) return value;
  throw ConfigException(path, 'ожидался объект');
}

class _Reader {
  _Reader(this.json, this.path);

  final Map<String, Object?> json;
  final String path;

  Object? _get(String key) {
    if (!json.containsKey(key)) throw ConfigException('$path.$key', 'нет поля');
    return json[key];
  }

  _Reader map(String key) => _Reader(_asMap(_get(key), '$path.$key'), '$path.$key');

  List<Object?> list(String key) {
    final v = _get(key);
    if (v is List<Object?>) return v;
    throw ConfigException('$path.$key', 'ожидался массив');
  }

  bool boolean(String key) {
    final v = _get(key);
    if (v is bool) return v;
    throw ConfigException('$path.$key', 'ожидалось true/false');
  }

  int nonNegativeInt(String key) {
    final v = _get(key);
    if (v is int && v >= 0) return v;
    throw ConfigException('$path.$key', 'ожидалось целое не меньше 0');
  }

  int positiveInt(String key) {
    final v = nonNegativeInt(key);
    if (v > 0) return v;
    throw ConfigException('$path.$key', 'ожидалось целое > 0');
  }

  double positiveDouble(String key) {
    final v = _get(key);
    if (v is num && v > 0) return v.toDouble();
    throw ConfigException('$path.$key', 'ожидалось число > 0');
  }

  double ratio(String key) {
    final v = positiveDouble(key);
    if (v <= 1) return v;
    throw ConfigException('$path.$key', 'ожидалась доля в (0; 1]');
  }

  /// Объект вида {"1": n, "2": n, "3": n} — по значению на каждый уровень.
  Map<int, int> levelMap(String key, int levelCount, {bool allowZero = false}) {
    final m = map(key);
    return {
      for (var level = 1; level <= levelCount; level++)
        level: allowZero ? m.nonNegativeInt('$level') : m.positiveInt('$level'),
    };
  }

  HintEffect hintEffect(String key) {
    final v = _get(key);
    for (final e in HintEffect.values) {
      if (e.id == v) return e;
    }
    throw ConfigException('$path.$key', 'неизвестный эффект подсказки: $v');
  }

  YurtPart yurtPart(String key) {
    final v = _get(key);
    final part = YurtPart.tryParse(v is String ? v : null);
    if (part != null) return part;
    throw ConfigException('$path.$key', 'неизвестная часть юрты: $v');
  }
}
