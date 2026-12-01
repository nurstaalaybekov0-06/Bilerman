import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';

import '../data/store.dart';
import 'round_recorder.dart';

enum HorseStatus { meadow, placed, failed }

enum HerdPhase { playing, explained, finished }

/// Режимы «Жылкычы» (меню 04): по одной лошади (L1–L3), табун на время (L2–L3),
/// поймать бродящую лошадь (L3, одна за раз, D38).
enum HorseMode { single, herd, catchOne }

/// Итог отпускания лошади: принят ли выбор, и если да — верно ли.
class DropOutcome {
  const DropOutcome.ignored() : accepted = false, result = null;
  const DropOutcome.done(AnswerResult this.result) : accepted = true;

  /// Предварительная раздача («Неожиданный гость»): кусок положен, оценка — при подтверждении.
  const DropOutcome.held() : accepted = true, result = null;

  final bool accepted;
  final AnswerResult? result;
  bool get correct => result?.correct ?? false;
  bool get isHeld => accepted && result == null;
}

/// Раунд «Жылкычы»: по одной лошади, табуны на время или ловля бродящей лошади (ТЗ 4.3, 4.8).
class JylkychyRoundController extends ChangeNotifier {
  JylkychyRoundController._({
    required this.level,
    required this.config,
    required this.horses,
    required this.herds,
    required this.pens,
    required this.recorder,
    required this.allColors,
    required this.colorNames,
    required Rng rng,
    required this.spec,
    required this.mode,
  }) : session = RoundSession(
         RoundRules.standard(
           config,
           evaluations: horses.length,
           hintsEnabled: spec.hints && config.hintEffects[GameId.jylkychy] == HintEffect.disableWrongPen,
           earnPoints: spec.earnPoints,
         ),
       ),
       _rng = rng,
       _status = List.filled(horses.length, HorseStatus.meadow);

  static Future<JylkychyRoundController> create({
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
    HorseMode mode = HorseMode.single,
  }) async {
    final clock = now ?? DateTime.now;
    final random = rng ?? SplitMix64(clock().microsecondsSinceEpoch);
    final pool = {
      for (final t in content.games[GameId.jylkychy]?.forLevel(level) ?? const <TaskRecord>[])
        if (t is HorseTask) t.id: t,
    };
    final mistakes = await store.loadMistakes(game: GameId.jylkychy, level: level);
    final List<String> ids;
    final fixed = spec.fixedIds;
    if (fixed != null) {
      if (fixed.isEmpty || !fixed.every(pool.containsKey)) throw const RoundUnavailable();
      ids = fixed;
    } else {
      final size = playableEvaluations(config, GameId.jylkychy, level, pool.length);
      if (size == 0) throw const RoundUnavailable();
      ids = buildRound(
        pool: pool.keys.toList(),
        mistakes: mistakes,
        size: size,
        maxRepeats: config.mistakesMaxPerRound,
        rng: random,
      ).ids;
    }
    final horses = [for (final id in ids) pool[id]!];
    // Табуны: размер из конфига, последний может быть меньше (ТЗ 4.8); остальные режимы
    // и шаг задания дня — по одной лошади.
    final herdSize = spec.isStep || mode != HorseMode.herd ? 1 : (config.tabunHerdSize[level] ?? 1);
    final herds = spec.isStep || herdSize == 1
        ? [
            for (var i = 0; i < horses.length; i++) [i],
          ]
        : [
            // Табуны — из core (planTabun), обрезанные по фактическому числу лошадей.
            for (final h in planTabun(config, level).herds)
              if (h.where((i) => i < horses.length).isNotEmpty) h.where((i) => i < horses.length).toList(),
          ];
    final allColors = content.horseColors.keys.toList();
    final pens = <List<String>>[
      for (final h in herds)
        h.length == 1
            ? horses[h.first].pens
            : herdPens(
                horseColors: [for (final i in h) horses[i].horseColor],
                firstHorsePens: horses[h.first].pens,
                allColors: allColors,
                count: horses[h.first].pens.length,
                rng: random,
              ),
    ];
    late final JylkychyRoundController c;
    final recorder = RoundRecorder(
      game: GameId.jylkychy,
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
    c = JylkychyRoundController._(
      level: level,
      config: config,
      horses: horses,
      herds: herds,
      pens: pens,
      recorder: recorder,
      allColors: allColors,
      colorNames: {for (final e in content.horseColors.entries) e.key: e.value.name.ky},
      rng: random,
      spec: spec,
      mode: spec.isStep ? HorseMode.single : mode,
    );
    return c;
  }

  final int level;
  final GameConfig config;
  final List<HorseTask> horses;
  final List<List<int>> herds;
  final List<List<String>> pens;
  final List<String> allColors;

  /// Названия мастей (ky) — для списка ошибок в итогах.
  final Map<String, String> colorNames;
  final RoundSession session;
  final RoundRecorder recorder;
  final RoundSpec spec;
  final HorseMode mode;
  final Rng _rng;

  final List<HorseStatus> _status;
  final Map<int, Set<String>> _eliminated = {};
  final Map<int, String> _given = {};
  final List<RoundMistake> _mistakes = [];
  int _herd = 0;
  int? _selected;
  HerdPhase _phase = HerdPhase.playing;
  AnswerResult? _last;
  bool _disposed = false;

  int get herdIndex => _herd;
  List<int> get currentHerd => herds[_herd];
  List<String> get currentPens => pens[_herd];
  bool get isTabun => herds.any((h) => h.length > 1);
  bool get isLastHerd => _herd == herds.length - 1;
  HerdPhase get phase => _phase;
  int get balance => recorder.balance;
  ValueNotifier<bool> get saveFailed => recorder.saveFailed;
  AnswerResult? get lastResult => _last;
  HorseStatus statusOf(int slot) => _status[slot];
  String? givenAt(int slot) => _given[slot];

  /// «Поймай лошадь» (кадр 36, D38): лошадь бродит по лугу, первое касание её ловит,
  /// следующий жест — перенос в загон. В шаге задания дня брожения нет.
  bool get wandering => mode == HorseMode.catchOne && !spec.isStep;

  /// Правило поимки — в core (CatchState).
  late final CatchState _catch = CatchState(active: wandering);

  /// Поймана ли лошадь (без брожения — все «пойманы»).
  bool isCaught(int slot) => _catch.isCaught(slot);

  /// Касание бродящей лошади — она поймана и больше не бродит.
  void catchHorse(int slot) {
    if (!wandering || _phase != HerdPhase.playing || !currentHerd.contains(slot)) return;
    if (_status[slot] != HorseStatus.meadow) return;
    if (_catch.catchHorse(slot)) _notify();
  }

  /// Время на табун: 10 с × лошадей (ТЗ 4.8); null — L1 без таймера.
  Duration? get herdTime => isTabun ? Duration(seconds: currentHerd.length * config.tabunSecondsPerHorse) : null;

  /// «Взятая» лошадь: выбранная тапом/жестом, а если на лугу одна — она (подсказка действует на неё).
  int? get takenSlot {
    final open = [
      for (final s in currentHerd)
        if (_status[s] == HorseStatus.meadow) s,
    ];
    if (_selected != null && open.contains(_selected)) return _selected;
    // Бродящие лошади: подсказка — прежде всего для уже пойманной.
    if (wandering) {
      for (final s in open) {
        if (isCaught(s)) return s;
      }
    }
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

  /// Подсказка на взятую лошадь: один неверный загон затемняется (ТЗ 4.2, 4.8).
  Future<void> useHint() async {
    final slot = takenSlot;
    if (_phase != HerdPhase.playing || slot == null || !hintCheck.available) return;
    final victim = pickHintElimination(
      candidates: currentPens,
      correct: {horses[slot].horseColor},
      alreadyEliminated: eliminatedFor(slot),
      rng: _rng,
    );
    if (victim == null) return;
    session.markHintUsed(slot, balance: balance);
    (_eliminated[slot] ??= {}).add(victim);
    _notify();
    await recorder.chargeHint(slot);
  }

  /// Лошадь [slot] отпущена над загоном [pen].
  DropOutcome drop(int slot, String pen) {
    if (_phase != HerdPhase.playing || !currentHerd.contains(slot) || _status[slot] != HorseStatus.meadow) {
      return const DropOutcome.ignored();
    }
    // Непойманную бродящую лошадь увести нельзя (ТЗ 4.8).
    if (!isCaught(slot)) return const DropOutcome.ignored();
    // Затемнённый подсказкой загон лошадь не принимает.
    if (eliminatedFor(slot).contains(pen) || !currentPens.contains(pen)) return const DropOutcome.ignored();
    final h = horses[slot];
    final result = session.answer(slot, correct: pen == h.horseColor);
    _given[slot] = pen;
    // Неверно отведённая лошадь — одна ошибка, дальше не перетаскивается (A-24).
    _status[slot] = result.correct ? HorseStatus.placed : HorseStatus.failed;
    _last = result;
    if (_selected == slot) _selected = null;
    if (!result.correct) {
      _mistakes.add(RoundMistake(explanation: h.explanation, given: colorNames[pen] ?? pen, correct: _name(h)));
    }
    recorder.recordAnswer(slot, result, mistakeKey: h.id);
    _maybeHerdDone();
    _notify();
    return DropOutcome.done(result);
  }

  /// Время табуна вышло: неразведённые лошади — ошибки (ТЗ 4.8).
  List<AnswerResult> expire() {
    if (_phase != HerdPhase.playing) return const [];
    final results = expireHerd(session, currentHerd);
    for (final r in results) {
      final h = horses[r.slot];
      _status[r.slot] = HorseStatus.failed;
      _mistakes.add(RoundMistake(explanation: h.explanation, given: null, correct: _name(h)));
      recorder.recordAnswer(r.slot, r, mistakeKey: h.id);
    }
    if (results.isNotEmpty) _last = results.last;
    _maybeHerdDone();
    _notify();
    return results;
  }

  String _name(HorseTask h) => colorNames[h.horseColor] ?? h.horseColor;

  void _maybeHerdDone() {
    if (currentHerd.every(session.isAnswered)) _phase = HerdPhase.explained;
  }

  Future<NextStep> next() async {
    await recorder.flush();
    if (_phase != HerdPhase.explained) return NextStep.ignored;
    if (isLastHerd) return NextStep.roundOver;
    _herd++;
    _phase = HerdPhase.playing;
    _last = null;
    _selected = null;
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
        HorseMode.single => null,
        HorseMode.herd => 'herd',
        HorseMode.catchOne => 'catch',
      },
    );
    _phase = HerdPhase.finished;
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
