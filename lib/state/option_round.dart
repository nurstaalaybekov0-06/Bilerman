import 'dart:async';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';

import '../data/store.dart';
import 'round_recorder.dart';

export 'round_recorder.dart' show NextStep, RoundMistake, RoundSpec, RoundSummary, RoundUnavailable;

enum RoundPhase { answering, revealed, finished }

/// Раунд игры с вариантами (Туугандар, Малчы, Чечен). Правила — в [RoundSession]
/// и политиках core; запись в хранилище — [RoundRecorder]; здесь только порядок шагов.
class OptionRoundController extends ChangeNotifier {
  OptionRoundController._({
    required this.game,
    required this.level,
    required this.config,
    required this.tasks,
    required this.repeatIds,
    required this.recorder,
    required Rng rng,
    required this.spec,
    this.modeId,
    bool timed = false,
  }) : session = RoundSession(
         RoundRules.standard(
           config,
           evaluations: tasks.length,
           timed: timed,
           // Порядок работы подсказки — из конфига (ТЗ 4.2): здесь применим только «убрать вариант».
           hintsEnabled: spec.hints && config.hintEffects[game] == HintEffect.removeWrongOption,
           earnPoints: spec.earnPoints,
         ),
       ),
       _rng = rng,
       _order = [for (final t in tasks) shuffled(List.generate(t.options.length, (i) => i), rng)];

  /// Собирает раунд: повторы из списка ошибок + случайные вопросы уровня (ТЗ 4.8).
  static Future<OptionRoundController> create({
    required GameId game,
    required int level,
    required GameConfig config,
    required ContentBundle content,
    required GameStore store,
    required List<LevelRecord> levels,
    required int balance,
    required void Function(int) onBalance,
    bool Function(OptionQuestion q)? filter,
    bool timed = false,
    RoundSpec spec = const RoundSpec(),
    List<OptionQuestion>? source,
    bool keepOrder = false,
    String? modeId,
    Rng? rng,
    DateTime Function()? now,
    Future<void> Function()? afterFrame,
  }) async {
    final clock = now ?? DateTime.now;
    final random = rng ?? SplitMix64(clock().microsecondsSinceEpoch);
    // [source] — производные вопросы (обратный режим «Туугандар»), иначе — контент уровня.
    final records = source == null
        ? (content.games[game]?.forLevel(level) ?? const <TaskRecord>[])
        : [
            for (final q in source)
              if (q.level == level) q,
          ];
    final pool = {
      for (final t in records)
        if (t is OptionQuestion && (filter == null || filter(t))) t.id: t,
    };
    final mistakes = await store.loadMistakes(game: game, level: level);
    final List<String> ids;
    var repeatIds = <String>{};
    final fixed = spec.fixedIds;
    if (fixed != null) {
      if (fixed.isEmpty || !fixed.every(pool.containsKey)) throw const RoundUnavailable();
      ids = fixed;
    } else if (keepOrder) {
      // Порядок задан источником («Вырасти животное»: стадии подряд) — без перемешивания и повторов.
      if (pool.length < config.minRoundSize) throw const RoundUnavailable();
      ids = pool.keys.toList();
    } else {
      final size = config.roundSizeFor(pool.length);
      if (size == 0) throw const RoundUnavailable();
      final plan = buildRound(
        pool: pool.keys.toList(),
        mistakes: mistakes,
        size: size,
        maxRepeats: config.mistakesMaxPerRound,
        rng: random,
      );
      ids = plan.ids;
      repeatIds = plan.repeatIds;
    }
    late final OptionRoundController controller;
    final recorder = RoundRecorder(
      game: game,
      level: level,
      config: config,
      store: store,
      mistakes: mistakes,
      levels: levels,
      balance: balance,
      onBalance: onBalance,
      onChanged: () => controller._notify(),
      now: clock,
      afterFrame: afterFrame,
    );
    controller = OptionRoundController._(
      game: game,
      level: level,
      config: config,
      tasks: [for (final id in ids) pool[id]!],
      repeatIds: repeatIds,
      spec: spec,
      recorder: recorder,
      rng: random,
      timed: timed,
      modeId: modeId,
    );
    return controller;
  }

  final GameId game;
  final int level;
  final GameConfig config;
  final List<OptionQuestion> tasks;
  final Set<String> repeatIds;
  final RoundSession session;
  final RoundRecorder recorder;
  final RoundSpec spec;

  /// Режим игры для повтора с экрана итогов (`?mode=`), если не обычный.
  final String? modeId;

  final Rng _rng;

  /// Порядок вариантов на экране для каждого вопроса (индексы в options).
  final List<List<int>> _order;
  final Map<int, Set<int>> _eliminated = {};
  final List<RoundMistake> _roundMistakes = [];
  final Map<int, int> _given = {};

  int _index = 0;
  RoundPhase _phase = RoundPhase.answering;
  AnswerResult? _last;
  bool _disposed = false;

  int get index => _index;
  int get balance => recorder.balance;
  ValueNotifier<bool> get saveFailed => recorder.saveFailed;
  RoundPhase get phase => _phase;
  OptionQuestion get current => tasks[_index];
  AnswerResult? get lastResult => _last;
  bool get isLast => _index == tasks.length - 1;

  /// Варианты текущего вопроса в порядке показа: индексы в `current.options`.
  List<int> get displayOrder => _order[_index];
  Set<int> get eliminated => _eliminated[_index] ?? const {};

  /// Что игрок выбрал на вопросе [i] (индекс в options) или null.
  int? givenAt(int i) => _given[i];

  HintCheck get hintCheck => session.checkHint(_index, balance: balance);

  /// Подсказка: убрать один неверный вариант. Списание — после кадра с показом (A-04).
  Future<void> useHint() async {
    if (_phase != RoundPhase.answering || !hintCheck.available) return;
    final victim = pickHintElimination(
      candidates: displayOrder,
      correct: {current.correct},
      alreadyEliminated: eliminated,
      rng: _rng,
    );
    if (victim == null) return;
    final slot = _index;
    // Сразу отмечаем, чтобы второй тап не взял вторую подсказку.
    session.markHintUsed(slot, balance: balance);
    (_eliminated[slot] ??= {}).add(victim);
    _notify();
    await recorder.chargeHint(slot);
  }

  /// Ответ вариантом [optionIndex] (индекс в options). Повторный тап игнорируется.
  /// [elapsed] — для раундов с таймером; [optionIndex] = null — время вышло.
  AnswerResult? answer(int? optionIndex, {Duration? elapsed}) {
    if (_phase != RoundPhase.answering || session.isAnswered(_index)) return null;
    if (optionIndex != null && eliminated.contains(optionIndex)) return null;
    final q = current;
    // Недопустимый вариант (например, нажатие мимо вариантов) — не ответ.
    if (optionIndex != null && (optionIndex < 0 || optionIndex >= q.options.length)) return null;
    final slot = _index;
    // Загадка по строчкам (ТЗ 4.8): очки — по числу строк, открытых к моменту ответа.
    final limit = session.rules.timeLimit;
    final linesShown = q.byLines && limit != null && elapsed != null
        ? riddleLinesShown(elapsed: elapsed, limit: limit, lines: q.lines!.length)
        : null;
    final result = session.answer(slot, correct: optionIndex == q.correct, elapsed: elapsed, linesShown: linesShown);
    if (optionIndex != null) _given[slot] = optionIndex;
    _last = result;
    _phase = RoundPhase.revealed;
    if (!result.correct) {
      _roundMistakes.add(
        RoundMistake(
          explanation: q.explanation,
          // В обратном режиме варианты — id узлов: в итогах показываем только верный термин.
          given: optionIndex == null || q.answerLabel != null ? null : q.options[optionIndex],
          correct: q.correctLabel,
        ),
      );
    }
    _notify();
    recorder.recordAnswer(slot, result, mistakeKey: q.id);
    return result;
  }

  /// К следующему вопросу.
  Future<NextStep> next() async {
    await recorder.flush();
    if (_phase != RoundPhase.revealed) return NextStep.ignored;
    if (isLast) return NextStep.roundOver;
    _index++;
    _phase = RoundPhase.answering;
    _last = null;
    _notify();
    return NextStep.advanced;
  }

  Future<RoundSummary> finish({required Set<YurtPart> yurtBefore, bool examPassed = false}) async {
    final summary = await recorder.finish(
      session,
      _roundMistakes,
      yurtBefore: yurtBefore,
      examPassed: examPassed,
      mode: tasks.first.mode,
      modeId: modeId ?? (tasks.first.answerLabel != null ? TuugandarMode.find.id : null),
      countsForLevel: spec.countsForLevel,
    );
    _phase = RoundPhase.finished;
    _notify();
    return summary;
  }

  /// Дождаться записи последнего ответа (выход из раунда).
  Future<void> flush() => recorder.flush();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    recorder.dispose();
    _disposed = true;
    super.dispose();
  }
}
