import 'dart:async';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../data/store.dart';

/// Итог «Кийинки суроо»: перешли дальше, раунд окончен или нажатие проигнорировано
/// (двойной тап, ответа ещё нет) — последнее не должно завершать раунд досрочно.
enum NextStep { advanced, roundOver, ignored }

/// На уровне нет заданий (или их меньше минимума, A-30) — раунд не собрать.
class RoundUnavailable implements Exception {
  const RoundUnavailable();
}

/// Режим раунда. Обычный — уровень, бонус, части юрты. «Шаг» задания дня или испытания —
/// заданные id заданий, без записи уровня; в испытании подсказки выключены (ТЗ 4.8).
/// Шаг задания дня или финального испытания (кадры 12, 13): экран игры с заголовком
/// «Бүгүн» / «Финал», подзаголовком «Игра · L3» и прогрессом всей серии (1/5, 1/15).
class StepFrame {
  const StepFrame({required this.exam, required this.index, required this.total, this.practice = false});

  /// true — финальное испытание, false — задание дня.
  final bool exam;

  /// Номер шага (с нуля) и число шагов серии.
  final int index;
  final int total;

  /// Повтор задания дня — тренировка без очков (D24).
  final bool practice;
}

class RoundSpec {
  const RoundSpec({this.fixedIds, this.countsForLevel = true, this.hints = true, this.frame});

  const RoundSpec.step(List<String> ids, {bool hints = true, StepFrame? frame})
    : this(fixedIds: ids, countsForLevel: false, hints: hints, frame: frame);

  final List<String>? fixedIds;
  final bool countsForLevel;
  final bool hints;

  /// Шаг задания дня / финала: заголовок и прогресс серии (null — обычный раунд).
  final StepFrame? frame;

  /// false — очков за ответы нет (повтор задания дня, D24).
  bool get earnPoints => !(frame?.practice ?? false);

  bool get isStep => fixedIds != null;
}

/// Ошибка раунда для экрана итогов: пояснение, ответ игрока, верный ответ.
class RoundMistake {
  const RoundMistake({required this.explanation, required this.given, required this.correct});

  final Bilingual explanation;

  /// null — время вышло / не успел.
  final String? given;
  final String correct;
}

class RoundSummary {
  const RoundSummary({
    required this.game,
    required this.level,
    required this.outcome,
    required this.levelBonus,
    required this.balanceAfter,
    required this.newParts,
    required this.mistakes,
    required this.newlyPassed,
    this.mode,
    this.modeId,
    this.hintsSpent = 0,
  });

  /// Потрачено на подсказки в раунде (итоги показывают отдельной строкой, T021).
  final int hintsSpent;

  final ChechenMode? mode;

  /// Режим для «Кайра ойноо» / «Кийинки деңгээл» (?mode=…): подрежим «Чечен» или режим «Туугандар».
  final String? modeId;
  final GameId game;
  final int level;
  final RoundOutcome outcome;
  final int levelBonus;
  final int balanceAfter;
  final Set<YurtPart> newParts;
  final List<RoundMistake> mistakes;
  final bool newlyPassed;
}

/// Общая для всех игр запись раунда в хранилище: ответы, список ошибок, подсказки,
/// бонус за блюдо, итог. Контроллеры игр решают «что произошло», здесь — «как сохранить».
class RoundRecorder {
  RoundRecorder({
    required this.game,
    required this.level,
    required this.config,
    required this.store,
    required List<MistakeEntry> mistakes,
    required List<LevelRecord> levels,
    required int balance,
    required this.onBalance,
    required this.onChanged,
    DateTime Function()? now,
    Future<void> Function()? afterFrame,
  }) : _mistakes = {for (final m in mistakes) m.questionId: m},
       _levels = levels,
       _balance = balance,
       _now = now ?? DateTime.now,
       _afterFrame = afterFrame ?? (() => SchedulerBinding.instance.endOfFrame),
       roundId = '${game.id}-$level-${(now ?? DateTime.now)().microsecondsSinceEpoch}';

  final GameId game;
  final int level;
  final GameConfig config;
  final GameStore store;
  final String roundId;
  final void Function(int) onBalance;
  final VoidCallback onChanged;

  /// true — последняя запись в БД не удалась (экран показывает сообщение, ТЗ 4.4).
  final ValueNotifier<bool> saveFailed = ValueNotifier(false);

  final Map<String, MistakeEntry> _mistakes;
  final List<LevelRecord> _levels;
  final DateTime Function() _now;
  final Future<void> Function() _afterFrame;
  int _balance;
  Future<void> _pending = Future.value();

  int get balance => _balance;

  MistakeChange _mistake(String key, {required bool correct, required bool usedHint}) {
    final change = MistakesPolicy(removeAfterCorrectStreak: config.mistakesRemoveAfterCorrectStreak).apply(
      existing: _mistakes[key],
      questionId: key,
      game: game,
      level: level,
      correct: correct,
      usedHint: usedHint,
      now: _now(),
    );
    switch (change) {
      case MistakeUpsert(:final entry):
        _mistakes[key] = entry;
      case MistakeRemove():
        _mistakes.remove(key);
      case MistakeNoop():
        break;
    }
    return change;
  }

  void _enqueue(Future<int> Function() write, String what) {
    _pending = _pending.then(
      (_) => write().then(_setBalance).catchError((Object e, StackTrace st) {
        debugPrint('$what: $e\n$st');
        saveFailed.value = true;
      }),
    );
  }

  /// Сохраняет оценку слота сразу после ответа (ТЗ 4.4). [mistakeKey] — запись списка ошибок
  /// для этого ответа (id задания); null — список обновит вызывающий (блюдо целиком, A-14).
  void recordAnswer(int slot, AnswerResult result, {String? mistakeKey}) {
    final change = mistakeKey == null
        ? const MistakeNoop()
        : _mistake(mistakeKey, correct: result.correct, usedHint: result.usedHint);
    _enqueue(
      () => store.commitAnswer(
        roundId: roundId,
        game: game,
        level: level,
        slot: slot,
        points: result.basePoints,
        speedBonus: result.speedBonus,
        mistake: change,
      ),
      'commitAnswer',
    );
  }

  /// Отдельное обновление списка ошибок (блюдо целиком, A-14).
  void recordMistake(String key, {required bool correct, required bool usedHint}) {
    final change = _mistake(key, correct: correct, usedHint: usedHint);
    _pending = _pending.then(
      (_) => store.applyMistake(change).catchError((Object e, StackTrace st) {
        debugPrint('applyMistake: $e\n$st');
        saveFailed.value = true;
      }),
    );
  }

  void recordDishBonus(int dishIndex, int points) => _enqueue(
    () => store.creditDishBonus(roundId: roundId, dishIndex: dishIndex, points: points, game: game, level: level),
    'creditDishBonus',
  );

  /// Списание за подсказку — после кадра, в котором подсказка показана (A-04).
  Future<void> chargeHint(int slot) async {
    await _afterFrame();
    try {
      final charge = await store.chargeHint(
        roundId: roundId,
        slot: slot,
        price: config.hintPrice,
        game: game,
        level: level,
      );
      _setBalance(charge.balance);
    } catch (e, st) {
      // Сбой при покупке: подсказка уже показана, очки не списаны (ТЗ 4.4).
      debugPrint('chargeHint: $e\n$st');
    }
  }

  /// Конец раунда: уровень, бонус за первое прохождение, части юрты — одной транзакцией.
  Future<RoundSummary> finish(
    RoundSession session,
    List<RoundMistake> mistakes, {
    required Set<YurtPart> yurtBefore,
    bool examPassed = false,
    ChechenMode? mode,
    String? modeId,
    bool countsForLevel = true,
  }) async {
    await _pending;
    if (!session.isComplete) {
      throw StateError('раунд не окончен: ${session.answeredCount}/${session.rules.evaluations}');
    }
    final outcome = session.finish();
    if (!countsForLevel) {
      // Шаг задания дня / испытания: очки за ответы уже начислены, уровень не трогаем.
      return RoundSummary(
        game: game,
        level: level,
        outcome: outcome,
        levelBonus: 0,
        balanceAfter: _balance,
        newParts: const {},
        mistakes: List.unmodifiable(mistakes),
        newlyPassed: false,
        mode: mode,
        modeId: modeId ?? mode?.id,
        hintsSpent: session.hintsUsed * config.hintPrice,
      );
    }
    final progress = ProgressState(_levels);
    final update = progress.applyRound(
      config: config,
      game: game,
      level: level,
      passed: outcome.passed,
      correct: outcome.correct,
      score: outcome.roundPoints,
      total: outcome.evaluations,
    );
    final after = earnedYurtParts(config: config, progress: progress, examPassed: examPassed);
    final newParts = after.difference(yurtBefore);
    final balance = await store.commitRoundEnd(
      record: update.record,
      levelBonus: update.levelBonus,
      newParts: newParts,
    );
    _setBalance(balance);
    return RoundSummary(
      game: game,
      level: level,
      outcome: outcome,
      levelBonus: update.levelBonus,
      balanceAfter: balance,
      newParts: newParts,
      mistakes: List.unmodifiable(mistakes),
      newlyPassed: update.newlyPassed,
      mode: mode,
      modeId: modeId ?? mode?.id,
      hintsSpent: session.hintsUsed * config.hintPrice,
    );
  }

  /// Дождаться записи (переход, выход из раунда).
  Future<void> flush() => _pending;

  void _setBalance(int b) {
    _balance = b;
    onBalance(b);
    onChanged();
  }

  void dispose() => saveFailed.dispose();
}
