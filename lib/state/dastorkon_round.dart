import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';

import '../data/store.dart';
import 'jylkychy_round.dart' show DropOutcome;
import 'round_recorder.dart';

/// [held] — кусок положен родственнику, но раздача ещё не подтверждена («Неожиданный гость»).
enum PieceStatus { plate, held, given, failed }

enum DishPhase { playing, explained, finished }

/// Режимы «Дасторкон» (меню 04): по одному устукану (L1–L3), всё блюдо (L2–L3),
/// неожиданный гость (L2–L3, D43).
enum TableMode { single, dish, guest }

/// Блюдо раунда: запись задания и слоты его кусков.
class Dish {
  const Dish(this.task, this.slots);

  final DastorkonTask task;
  final List<int> slots;
}

/// Раунд «Дасторкон»: по одному устукану, «Всё блюдо» со шкалой уважения или блюдо
/// с неожиданным гостем (ТЗ 4.3, 4.8, Q8).
class DastorkonRoundController extends ChangeNotifier {
  DastorkonRoundController._({
    required this.level,
    required this.config,
    required this.dishes,
    required this.recorder,
    required this.ustukanNames,
    required this.relativeNames,
    required Rng rng,
    required int evaluations,
    required this.spec,
    required this.mode,
  }) : session = RoundSession(
         RoundRules.standard(
           config,
           evaluations: evaluations,
           hintsEnabled: spec.hints && config.hintEffects[GameId.dastorkon] == HintEffect.disableWrongRecipient,
           earnPoints: spec.earnPoints,
         ),
       ),
       _rng = rng,
       _status = List.filled(evaluations, PieceStatus.plate) {
    _startDish();
  }

  static Future<DastorkonRoundController> create({
    required int level,
    required GameConfig config,
    required ContentBundle content,
    required GameStore store,
    required List<LevelRecord> levels,
    required int balance,
    required void Function(int) onBalance,
    Rng? rng,
    DateTime Function()? now,
    Future<void> Function()? afterFrame,
    RoundSpec spec = const RoundSpec(),
    TableMode mode = TableMode.single,
  }) async {
    final clock = now ?? DateTime.now;
    final random = rng ?? SplitMix64(clock().microsecondsSinceEpoch);
    // Шаг задания дня / финала берёт задания по id — любого вида; иначе — только своего режима.
    bool fits(DastorkonTask t) =>
        spec.fixedIds != null ||
        switch (mode) {
          TableMode.single => !t.isWholeDish,
          TableMode.dish => t.isWholeDish && !t.hasGuest,
          TableMode.guest => t.hasGuest,
        };
    final pool = {
      for (final t in content.games[GameId.dastorkon]?.forLevel(level) ?? const <TaskRecord>[])
        if (t is DastorkonTask && fits(t)) t.id: t,
    };
    final mistakes = await store.loadMistakes(game: GameId.dastorkon, level: level);
    final List<String> ids;
    final fixed = spec.fixedIds;
    if (fixed != null) {
      if (fixed.isEmpty || !fixed.every(pool.containsKey)) throw const RoundUnavailable();
      ids = fixed;
    } else {
      // Всё блюдо — ровно `dishes_per_round` блюд; с гостем — сколько есть, но не больше.
      final size = switch (mode) {
        TableMode.single => config.roundSizeFor(pool.length),
        TableMode.dish => pool.length >= config.dishesPerRound ? config.dishesPerRound : 0,
        TableMode.guest => pool.length < config.dishesPerRound ? pool.length : config.dishesPerRound,
      };
      if (size == 0) throw const RoundUnavailable();
      ids = buildRound(
        pool: pool.keys.toList(),
        mistakes: mistakes,
        size: size,
        maxRepeats: config.mistakesMaxPerRound,
        rng: random,
      ).ids;
    }
    final dishes = <Dish>[];
    var slot = 0;
    for (final id in ids) {
      final t = pool[id]!;
      dishes.add(Dish(t, [for (var i = 0; i < t.ustukans.length; i++) slot++]));
    }
    late final DastorkonRoundController c;
    final recorder = RoundRecorder(
      game: GameId.dastorkon,
      level: level,
      config: config,
      store: store,
      mistakes: mistakes,
      levels: levels,
      balance: balance,
      onBalance: onBalance,
      onChanged: () => c._notify(),
      now: clock,
      afterFrame: afterFrame,
    );
    c = DastorkonRoundController._(
      level: level,
      config: config,
      dishes: dishes,
      recorder: recorder,
      ustukanNames: {for (final e in content.ustukans.entries) e.key: e.value.name.ky},
      relativeNames: {for (final e in content.relatives.entries) e.key: e.value.name.ky},
      rng: random,
      evaluations: slot,
      spec: spec,
      mode: mode,
    );
    return c;
  }

  final int level;
  final GameConfig config;
  final List<Dish> dishes;
  final RoundSession session;
  final RoundRecorder recorder;
  final RoundSpec spec;
  final TableMode mode;
  final Map<String, String> ustukanNames;
  final Map<String, String> relativeNames;
  final Rng _rng;

  final List<PieceStatus> _status;
  final Map<int, Set<String>> _eliminated = {};
  final Map<int, String> _given = {};
  final List<RoundMistake> _mistakes = [];
  int _dish = 0;
  int? _selected;
  DishTracker? _tracker;
  DishPhase _phase = DishPhase.playing;
  AnswerResult? _last;
  bool _disposed = false;
  bool _dishMistakeRecorded = false;

  /// «Неожиданный гость» (ТЗ 4.8): предварительная раздача — правила в core (HeldDistribution).
  HeldDistribution? _held;

  Dish get currentDish => dishes[_dish];
  int get dishIndex => _dish;
  bool get isWholeDish => currentDish.task.isWholeDish;
  bool get isLastDish => _dish == dishes.length - 1;
  DishPhase get phase => _phase;
  int get balance => recorder.balance;
  ValueNotifier<bool> get saveFailed => recorder.saveFailed;
  AnswerResult? get lastResult => _last;
  PieceStatus statusOf(int slot) => _status[slot];
  String? givenAt(int slot) => _given[slot];

  /// Блюдо с неожиданным гостем: куски можно переложить до подтверждения раздачи.
  bool get isGuestDish => currentDish.task.hasGuest;
  bool get guestArrived => _held?.guestArrived ?? false;
  String? heldAt(int slot) => _held?.heldAt(slot);

  /// Кто сидит за столом сейчас: гость — после [DastorkonTask.guestAfter] розданных кусков.
  List<String> get seats => _held?.seats ?? currentDish.task.seats;

  /// Все куски разложены — можно подтвердить раздачу.
  bool get canConfirm => _phase == DishPhase.playing && (_held?.complete ?? false);

  /// Шкала уважения (Q8) — только в «Всё блюдо».
  RespectMeter? get respect => _tracker?.respect;
  bool get dishBonusAwarded => _tracker?.bonusAwarded ?? false;
  bool get dishFailed => _tracker?.failed ?? false;

  int pieceIndex(int slot) => currentDish.slots.indexOf(slot);
  String ustukanOf(int slot) => currentDish.task.ustukans[pieceIndex(slot)];

  void _startDish() {
    _dishMistakeRecorded = false;
    _held = isGuestDish ? HeldDistribution(currentDish.task, currentDish.slots) : null;
    _tracker = isWholeDish
        ? DishTracker(
            session: session,
            slots: currentDish.slots,
            respect: RespectMeter.fromConfig(config),
            perfectBonus: config.dishPerfectBonus,
          )
        : null;
  }

  int? get takenSlot {
    final open = [
      for (final s in currentDish.slots)
        if (_status[s] == PieceStatus.plate || _status[s] == PieceStatus.held) s,
    ];
    if (_selected != null && open.contains(_selected)) return _selected;
    // Не выбрано — первая лошадь на лугу / верхний кусок (A-34): подсказка доступна всегда, когда хватает очков (ТЗ 4.2).
    return open.isEmpty ? null : open.first;
  }

  void take(int? slot) {
    _selected = slot;
    _notify();
  }

  Set<String> eliminatedFor(int? slot) => slot == null ? const {} : (_eliminated[slot] ?? const {});

  HintCheck get hintCheck {
    final slot = takenSlot;
    if (slot == null) return HintCheck(HintBlock.disabled, config.hintPrice);
    return session.checkHint(slot, balance: balance);
  }

  /// Подсказка на выбранный кусок: один неверный родственник затемняется (ТЗ 4.2, 4.8).
  Future<void> useHint() async {
    final slot = takenSlot;
    if (_phase != DishPhase.playing || slot == null || !hintCheck.available) return;
    final victim = pickHintElimination(
      candidates: currentDish.task.seats,
      correct: currentDish.task.correctRecipients[pieceIndex(slot)],
      alreadyEliminated: eliminatedFor(slot),
      rng: _rng,
    );
    if (victim == null) return;
    session.markHintUsed(slot, balance: balance);
    (_eliminated[slot] ??= {}).add(victim);
    _notify();
    await recorder.chargeHint(slot);
  }

  /// Кусок [slot] отдан родственнику [relative]. В блюде с гостем — предварительно
  /// (можно переложить другому), оценка — в [confirm].
  DropOutcome drop(int slot, String relative) {
    final open = _status[slot] == PieceStatus.plate || (isGuestDish && _status[slot] == PieceStatus.held);
    if (_phase != DishPhase.playing || !currentDish.slots.contains(slot) || !open) {
      return const DropOutcome.ignored();
    }
    if (eliminatedFor(slot).contains(relative) || !seats.contains(relative)) return const DropOutcome.ignored();
    if (isGuestDish) {
      if (!_held!.give(slot, relative)) return const DropOutcome.ignored();
      _status[slot] = PieceStatus.held;
      if (_selected == slot) _selected = null;
      _notify();
      return const DropOutcome.held();
    }
    final main = _evaluate(slot, relative).first;
    _last = main;
    if (currentDish.slots.every(session.isAnswered)) _phase = DishPhase.explained;
    _notify();
    return DropOutcome.done(main);
  }

  /// Подтвердить раздачу блюда с гостем: каждый кусок оценивается как обычная раздача
  /// (шкала уважения, бонус за верное блюдо, список ошибок — по блюду).
  List<AnswerResult> confirm() {
    if (!canConfirm) return const [];
    final out = <AnswerResult>[];
    for (final slot in currentDish.slots) {
      if (session.isAnswered(slot)) continue;
      out.addAll(_evaluate(slot, _held!.heldAt(slot)!));
    }
    _last = out.isEmpty ? null : out.last;
    _phase = DishPhase.explained;
    _notify();
    return out;
  }

  /// Оценка куска [slot], отданного [relative]; первый результат — сам кусок, дальше —
  /// куски, проваленные из-за шкалы уважения (Q8).
  List<AnswerResult> _evaluate(int slot, String relative) {
    final t = currentDish.task;
    final piece = pieceIndex(slot);
    final correct = t.accepts(piece, relative);
    _given[slot] = relative;
    if (_selected == slot) _selected = null;
    final AnswerResult main;
    final tracker = _tracker;
    if (tracker == null) {
      main = session.answer(slot, correct: correct);
      _mark(main, given: relative);
      recorder.recordAnswer(slot, main, mistakeKey: t.id);
      return [main];
    } else {
      // «Всё блюдо»: при провале шкалы остальные куски — ошибки (Q8); список ошибок — по блюду (A-14).
      final results = tracker.answer(slot, correct: correct);
      main = results.first;
      for (final r in results) {
        // Блюдо с гостем: у кусков, проваленных шкалой, тоже есть получатель из предварительной раздачи.
        if (heldAt(r.slot) case final h?) _given[r.slot] ??= h;
        _mark(r, given: r.slot == slot ? relative : heldAt(r.slot));
        recorder.recordAnswer(r.slot, r);
      }
      // Ошибка на куске — блюдо сразу в списке ошибок (ТЗ 4.4: после каждого ответа), один раз за блюдо.
      if (!main.correct && !_dishMistakeRecorded) {
        _dishMistakeRecorded = true;
        recorder.recordMistake(t.id, correct: false, usedHint: false);
      }
      if (tracker.isDone && !_dishMistakeRecorded) {
        // Блюдо без ошибок — «верный ответ» для списка ошибок (A-14).
        recorder.recordMistake(t.id, correct: true, usedHint: currentDish.slots.any(session.hintUsedOn));
      }
      if (tracker.isDone) {
        if (tracker.bonusAwarded) recorder.recordDishBonus(_dish, config.dishPerfectBonus);
      }
      return results;
    }
  }

  void _mark(AnswerResult r, {String? given}) {
    _status[r.slot] = r.correct ? PieceStatus.given : PieceStatus.failed;
    if (!r.correct) {
      final t = currentDish.task;
      final p = pieceIndex(r.slot);
      _mistakes.add(
        RoundMistake(
          explanation: t.explanation,
          given: given == null ? null : '${ustukanNames[t.ustukans[p]]} · ${relativeNames[given] ?? given}',
          correct:
              '${ustukanNames[t.ustukans[p]]} · ${t.correctRecipients[p].map((x) => relativeNames[x] ?? x).join(' / ')}',
        ),
      );
    }
  }

  Future<NextStep> next() async {
    await recorder.flush();
    if (_phase != DishPhase.explained) return NextStep.ignored;
    if (isLastDish) return NextStep.roundOver;
    _dish++;
    _phase = DishPhase.playing;
    _last = null;
    _selected = null;
    _startDish();
    _notify();
    return NextStep.advanced;
  }

  Future<RoundSummary> finish({required Set<YurtPart> yurtBefore}) async {
    final s = await recorder.finish(
      session,
      _mistakes,
      yurtBefore: yurtBefore,
      countsForLevel: spec.countsForLevel,
      modeId: switch (mode) {
        TableMode.single => null,
        TableMode.dish => 'dish',
        TableMode.guest => 'guest',
      },
    );
    _phase = DishPhase.finished;
    _notify();
    return s;
  }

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
