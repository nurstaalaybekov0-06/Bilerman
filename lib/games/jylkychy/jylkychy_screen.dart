import 'dart:async';
import 'dart:math' as math;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../audio/sfx.dart';
import '../../juice/juice_layer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/jylkychy_round.dart';
import '../../state/option_round.dart';
import '../../ui/kit/art.dart';
import '../../ui/kit/feedback.dart';
import '../../ui/kit/hud.dart';
import '../../ui/kit/horse_art.dart';
import '../../ui/kit/paddock_art.dart';
import '../../ui/kit/game_visuals.dart';
import '../../ui/kit/icons.dart';
import '../../ui/kit/world_art.dart';
import '../../ui/perf/preload.dart';
import '../../ui/screens/content_error_screen.dart';
import '../../ui/theme/theme.dart';
import '../drag/drag_arena.dart';
import '../drag/drag_kit.dart';
import '../drag/fx.dart';
import '../option_scenes.dart';

/// «Жылкычы» (кадры 19–23, 36): загоны с табличками мастей, луг с лошадью; лошадь
/// перетаскивают в загон или нажимают «лошадь → загон». Режимы: по одной (L1 — 3 загона
/// с образцами, L2 — 4, L3 — 6), табун на время (L2/L3), «Поймай лошадь» (L3).
class JylkychyScreen extends ConsumerStatefulWidget {
  const JylkychyScreen({super.key, required this.level, this.mode, this.spec = const RoundSpec()});

  final int level;
  final GameMode? mode;

  /// Обычный раунд или шаг задания дня / финала (возвращает итог через pop).
  final RoundSpec spec;

  @override
  ConsumerState<JylkychyScreen> createState() => _JylkychyScreenState();
}

class _JylkychyScreenState extends ConsumerState<JylkychyScreen>
    with SingleTickerProviderStateMixin
    implements RoundDebug {
  /// Для тестов: контроллер раунда и счётчик перестроек экрана (перерисовка во время drag, ТЗ 4.9).
  @override
  Object? get debugController => _c;
  @override
  int debugBuilds = 0;

  JylkychyRoundController? _c;
  late final DragArenaController _arena = DragArenaController(
    onDrop: (item, target) => _drop(int.parse(item), target),
    canDrag: (item) =>
        _c?.statusOf(int.parse(item)) == HorseStatus.meadow &&
        _c?.phase == HerdPhase.playing &&
        (_c?.isCaught(int.parse(item)) ?? false),
    // Бродящую лошадь сначала ловят касанием — подсказать, если тянут сразу.
    onBlocked: (item) {
      final c = _c;
      if (c != null && c.wandering && !c.isCaught(int.parse(item))) _note(L10n.of(context).catchFirst);
    },
    // «Взятый» предмет известен с первого кадра жеста — затемнение подсказки действует в drag.
    onPick: (item) {
      _c?.take(int.tryParse(item ?? _arena.selected.value ?? ''));
      if (item != null) _juice?.pick();
    },
    onDelivered: (item, pen) => _arrived(int.parse(item), pen),
  );
  RoundTimer? _timer;
  bool _finishing = false;

  /// Поле ещё показывает, чем закончился выбор (лошадь идёт в загон / отказ), пояснение ждёт.
  bool _settling = false;
  Timer? _placementTimer;

  /// Загоны, к которым лошадь ещё идёт: калитка открыта, внутри пока пусто.
  final Set<String> _incoming = {};

  /// Загон, который только что «отказал» (неверный выбор) — красная подсветка на миг.
  String? _rejected;

  Timer? _rejectTimer;

  /// Сколько идёт лошадь от луга до загона.
  static const _walkIn = Duration(milliseconds: 760);

  /// Пульт эффектов экрана (слой Flame в `DragRoundScaffold`); null — до первого кадра.
  JuiceController? get _juice =>
      _layerKey.currentContext == null ? null : JuiceLayer.maybeOf(_layerKey.currentContext!);
  final _layerKey = GlobalKey(debugLabel: 'jylkychy-header');

  /// Временная подпись под лугом («Вернулась · без штрафа», «Сначала поймай касанием»).
  String? _transient;
  Timer? _transientTimer;

  /// Анимации обратной связи: ключ ('pen:id' / 'horse:slot') → (вид, счётчик-триггер).
  final Map<String, (FxKind, int)> _fx = {};
  int _fxTick = 0;

  /// «Поймай лошадь»: лошадь бродит по лугу (цикл 6 с); один тикер, перерисовывается только она.
  late final Ticker _wanderTicker = createTicker(_onWander);
  final ValueNotifier<Duration> _wanderT = ValueNotifier(Duration.zero);
  Duration _wanderBase = Duration.zero;
  final Map<int, Duration> _frozenAt = {};

  void _onWander(Duration elapsed) => _wanderT.value = _wanderBase + elapsed;

  /// Тикер идёт, только пока лошадь не поймана, нет перетаскивания и графика не упрощена (ТЗ 4.9).
  void _syncWander() {
    final c = _c;
    final run =
        c != null &&
        mounted &&
        _arena.dragging.value == null &&
        c.wandering &&
        c.phase == HerdPhase.playing &&
        !_simple &&
        c.currentHerd.any((s) => c.statusOf(s) == HorseStatus.meadow && !c.isCaught(s));
    if (run && !_wanderTicker.isActive) _wanderTicker.start();
    if (!run && _wanderTicker.isActive) {
      _wanderBase = _wanderT.value;
      _wanderTicker.stop();
    }
  }

  void _catch(int slot) {
    final c = _c;
    if (c == null || c.isCaught(slot)) return;
    _frozenAt[slot] = _wanderT.value;
    c.catchHorse(slot);
    final at = JuiceController.centerOf(_arena.sourceKey('$slot'));
    if (at != null) _juice?.tap(at);
    // Поймана — сразу выбрана: дальше перетаскивание или нажатие на загон.
    _arena.tapItem('$slot');
  }

  void _note(String text) {
    _transientTimer?.cancel();
    setState(() => _transient = text);
    _transientTimer = Timer(BMotion.toastHold, () {
      if (mounted) setState(() => _transient = null);
    });
  }

  HorseMode get _horseMode => switch (widget.mode) {
    GameMode.horseHerd => HorseMode.herd,
    GameMode.horseCatch => HorseMode.catchOne,
    _ => HorseMode.single,
  };

  @override
  void initState() {
    super.initState();
    _arena.selected.addListener(() => _c?.take(int.tryParse(_arena.selected.value ?? '')));
    _arena.dragging.addListener(_syncWander);
    _arena.returning.addListener(() {
      final back = _arena.returning.value;
      if (back == null || !mounted) return;
      // Отказ загона — это ошибка, а не «вернулась без штрафа» (статус, а не флаг: при вводе
      // «нажатие → нажатие» лошадь после отказа не возвращается, флаг бы «залип»).
      if (_c?.statusOf(int.parse(back.$1)) == HorseStatus.failed) return;
      _note(L10n.of(context).horseReturned);
    });
    _create();
  }

  Future<void> _create() async {
    final s = ref.read(servicesProvider);
    try {
      final c = await JylkychyRoundController.create(
        level: widget.level,
        config: s.config,
        content: s.content,
        store: s.store,
        levels: ref.read(progressProvider).levels,
        balance: ref.read(balanceProvider),
        onBalance: (b) => ref.read(balanceProvider.notifier).set(b),
        rng: ref.read(roundRngProvider)(),
        spec: widget.spec,
        mode: _horseMode,
      );
      if (!mounted) return;
      c.addListener(_onChange);
      c.saveFailed.addListener(() {
        if (mounted && c.saveFailed.value) showBToast(context, L10n.of(context).saveFailed);
      });
      setState(() => _c = c);
      _startHerd();
      _syncWander();
    } on RoundUnavailable {
      if (!mounted) return;
      await showUnavailable(context, GameId.jylkychy, replace: true);
    }
  }

  /// Картинки следующего табуна — заранее (ТЗ 4.9), пока разводят текущий.
  void _preloadNext() {
    final c = _c;
    if (c == null || !mounted || c.herdIndex + 1 >= c.herds.length) return;
    preloadAll(ref, context, [for (final s in c.herds[c.herdIndex + 1]) ArtPaths.horse(c.horses[s].horseColor)]);
  }

  void _startHerd() {
    final c = _c!;
    _preloadNext();
    final limit = c.herdTime;
    // Таймер табуна идёт по часам: сворачивание и диалог выхода его не останавливают (D44).
    _timer = limit == null ? null : (RoundTimer(limit: limit, clock: clock.now)..restart());
    _arena.disabled = {};
  }

  void _onChange() {
    final c = _c;
    if (c == null || !mounted) return;
    _arena.disabled = c.eliminatedFor(c.takenSlot);
    if (c.phase != HerdPhase.playing) _timer?.pause();
    for (final s in c.currentHerd) {
      if (c.statusOf(s) != HorseStatus.meadow) _frozenAt.putIfAbsent(s, () => _wanderT.value);
    }
    setState(() {});
    _syncWander();
  }

  bool get _simple => ref.read(settingsProvider).simpleGraphics || MediaQuery.disableAnimationsOf(context);

  bool _drop(int slot, String pen) {
    final c = _c!;
    final out = c.drop(slot, pen);
    if (!out.accepted) return false;
    playSfx(ref, out.correct ? Sfx.correct : Sfx.wrong);
    setState(() {
      // Оценённый выбор важнее временной подписи («Вернулась · без штрафа»).
      _transientTimer?.cancel();
      _transient = null;
      if (out.correct) {
        // Калитка открыта, пока лошадь идёт; загон «принимает» её по приходу (_arrived).
        if (!_simple) _incoming.add(pen);
      } else {
        _fx['horse:$slot'] = (FxKind.shake, ++_fxTick);
        _fx['pen:${c.horses[slot].horseColor}'] = (FxKind.pulse, ++_fxTick);
        _rejected = pen;
      }
    });
    if (out.correct) {
      // Число баланса побежит, когда до него долетит «+N» от загона.
      _juice?.holdScore();
      // Страховка: поле не «зависнет», даже если прилёт не случится.
      if (!_simple) _holdPlacement(_walkIn + const Duration(milliseconds: 600));
    } else {
      final at = JuiceController.centerOf(_arena.targetKey(pen));
      if (at != null) _juice?.wrong(at);
      _rejectTimer?.cancel();
      _rejectTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) setState(() => _rejected = null);
      });
      // Дать увидеть отказ: лошадь упирается и возвращается, потом — пояснение.
      if (!_simple) _holdPlacement(const Duration(milliseconds: 620));
    }
    // Неверно: лошадь возвращается с ✕, в загон не заходит.
    return out.correct;
  }

  /// Лошадь дошла до принявшего её загона: загон «подпрыгивает», пыль из-под копыт,
  /// искры и «+N» к балансу. Только представление — оценка уже записана в [_drop].
  void _arrived(int slot, String pen) {
    final c = _c;
    if (c == null || !mounted) return;
    setState(() {
      _incoming.remove(pen);
      _fx['pen:$pen'] = (FxKind.pop, ++_fxTick);
    });
    final key = _arena.targetKey(pen);
    final box = key.currentContext?.findRenderObject();
    final answer = c.session.answerFor(slot);
    if (box is RenderBox && box.attached && box.hasSize) {
      final juice = _juice;
      juice?.land(box.localToGlobal(Offset(box.size.width / 2, box.size.height * .86)));
      juice?.correct(
        box.localToGlobal(Offset(box.size.width / 2, box.size.height * .58)),
        streak: answer?.streakAfter ?? 0,
        points: answer?.totalPoints ?? 0,
      );
    }
    // Калитка закрывается, загон успевает «подпрыгнуть» — и только потом пояснение.
    if (!_simple && _settling) _holdPlacement(const Duration(milliseconds: 460));
  }

  void _expire() {
    final res = _c?.expire() ?? const [];
    if (res.isNotEmpty) playSfx(ref, Sfx.wrong);
  }

  Future<void> _hint() async {
    final c = _c;
    if (c == null || !c.hintCheck.available) return;
    playSfx(ref, Sfx.hint);
    await c.useHint();
    final taken = c.takenSlot;
    if (taken != null && c.isCaught(taken) && _arena.selected.value != '$taken') _arena.selected.value = '$taken';
  }

  Future<void> _next() async {
    final c = _c!;
    final step = await c.next();
    if (step == NextStep.advanced) {
      _arena.selected.value = null;
      _startHerd();
      if (mounted) setState(() {});
      _syncWander();
      return;
    }
    if (step == NextStep.ignored || _finishing) return;
    _finishing = true;
    final summary = await c.finish(yurtBefore: ref.read(progressProvider).yurt);
    await ref.read(progressProvider.notifier).reload();
    if (widget.spec.isStep) {
      if (mounted) Navigator.of(context).pop(summary);
      return;
    }
    if (summary.levelBonus > 0 || summary.newParts.isNotEmpty) playSfx(ref, Sfx.award);
    if (mounted) context.pushReplacement('/results', extra: summary);
  }

  Future<void> _exit() async {
    final c = _c;
    if (c == null || c.session.answeredCount == 0) {
      Navigator.of(context).pop();
      return;
    }
    if (!await confirmExitRound(context)) return;
    // Время вышло, пока был открыт диалог, — засчитать до выхода.
    if (_timer?.expired ?? false) _expire();
    await c.flush();
    if (mounted) Navigator.of(context).pop();
  }

  void _holdPlacement(Duration hold) {
    _settling = true;
    _placementTimer?.cancel();
    _placementTimer = Timer(hold, () {
      if (mounted) {
        setState(() {
          _settling = false;
          _incoming.clear();
        });
      }
    });
  }

  @override
  void dispose() {
    _placementTimer?.cancel();
    _rejectTimer?.cancel();
    _transientTimer?.cancel();
    _wanderTicker.dispose();
    _wanderT.dispose();
    _c?.removeListener(_onChange);
    _c?.dispose();
    _arena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugBuilds++;
    final c = _c;
    final col = context.colors;
    if (c == null) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: col.brand)),
      );
    }
    final l = L10n.of(context);
    final config = ref.watch(configProvider);
    final content = ref.watch(contentProvider);
    final simple =
        ref.watch(settingsProvider.select((s) => s.simpleGraphics)) || MediaQuery.disableAnimationsOf(context);
    _syncWander();
    final res = c.lastResult;
    final hint = c.hintCheck;
    final first = c.currentHerd.first;
    final subtitle = [
      l.levelN(widget.level),
      if (widget.mode != null && widget.mode!.shortTitle(l).isNotEmpty) widget.mode!.shortTitle(l),
    ].join(' · ');
    final frame = widget.spec.frame;
    final heading = roundHeading(l, frame, game: GameId.jylkychy, level: widget.level, subtitle: subtitle);
    final answered = [for (var i = 0; i < c.horses.length; i++) i].where(c.session.isAnswered).length;
    final header = Column(
      children: [
        RoundTopBar(
          title: heading.$1,
          subtitle: heading.$2,
          balance: ref.watch(balanceProvider),
          onExit: _exit,
          simple: simple,
        ),
        const SizedBox(height: 8),
        RoundHudRow(
          accent: col.game(GameId.jylkychy),
          progressLabel: frame != null
              ? l.progressCount(frame.index + 1, frame.total)
              : l.progressCount(math.min(answered + 1, c.horses.length), c.horses.length),
          progress: frame != null
              ? (frame.index + 1) / frame.total
              : math.min(answered + 1, c.horses.length) / c.horses.length,
          streak: c.session.streak,
          multiplier: c.session.multiplier,
          hintState: c.takenSlot == null && c.isTabun ? HintChipState.select : hintChipState(hint),
          hintPrice: hint.price,
          hintsUsed: c.session.hintsUsed,
          hintsPerRound: config.hintsPerRound,
          onHint: _hint,
          simple: simple,
          tierUp:
              res != null &&
              c.session.rules.multiplierFor(res.streakAfter) != c.session.rules.multiplierFor(res.streakBefore),
        ),
        if (_timer != null && c.phase == HerdPhase.playing) ...[
          const SizedBox(height: 8),
          QuizTimer(
            key: ValueKey('herd-timer-${c.herdIndex}'),
            timer: _timer!,
            onExpired: _expire,
            color: col.game(GameId.jylkychy),
            noteColor: col.ink,
            note: (_) => (
              l.herdCounts(c.herdIndex + 1, c.herds.length, math.min(answered + 1, c.horses.length), c.horses.length),
              true,
            ),
          ),
        ],
      ],
    );

    // Ключи: смена поля на пояснение и на следующий табун — с плавным проявлением.
    final Widget body;
    if (c.phase == HerdPhase.explained && !_settling && !c.isTabun) {
      body = KeyedSubtree(key: ValueKey('reveal-${c.herdIndex}'), child: _revealed(c, first, content, l));
    } else if (c.phase == HerdPhase.explained && !_settling) {
      body = SingleChildScrollView(key: ValueKey('summary-${c.herdIndex}'), child: _herdSummary(c, content, l));
    } else {
      body = KeyedSubtree(key: ValueKey('play-${c.herdIndex}'), child: _playing(c, content, l, simple));
    }
    return DragRoundScaffold(
      header: KeyedSubtree(key: _layerKey, child: header),
      body: body,
      onExit: _exit,
      game: GameId.jylkychy,
      simple: simple,
    );
  }

  String _instruction(JylkychyRoundController c, L10n l) {
    if (_transient != null) return _transient!;
    final taken = c.takenSlot;
    final hint = c.hintCheck;
    if (taken != null && c.eliminatedFor(taken).isNotEmpty) return l.penRemoved;
    return switch (hintChipState(hint)) {
      HintChipState.low => '${l.hint}: ${l.hintReasonLow(hint.price)}',
      HintChipState.limit => l.hintReasonLimit(ref.read(configProvider).hintsPerRound),
      _ => c.wandering && taken != null && !c.isCaught(taken) ? l.catchFirst : l.dragHintHorseShort,
    };
  }

  Widget _playing(JylkychyRoundController c, ContentBundle content, L10n l, bool simple) {
    final compact = isCompact(context);
    final pens = c.currentPens;
    final samples = pens.length <= 3;
    return DragArena(
      controller: _arena,
      simple: simple,
      floatingSize: const Size(96, 80),
      // В загон лошадь идёт шагом по земле, а не летит по дуге.
      deliveryDuration: _walkIn,
      deliveryArc: 0,
      deliveryScale: 0.62,
      deliveryCurve: Curves.easeInOutSine,
      deliveryOvershoot: 0,
      floatingBuilder: (context, item) {
        final coat = c.horses[int.parse(item)].horseColor;
        final flight = DragFlight.maybeOf(context);
        // Под пальцем — неподвижна и подсвечена; в пути — перебирает ногами и смотрит,
        // куда идёт (в загон или обратно на луг).
        if (flight == null) {
          return HorseArt(coat: coat, width: 96, height: 80, selected: true, animate: false, idle: false);
        }
        return AnimatedBuilder(
          animation: flight.progress,
          builder: (context, _) => HorseArt(
            coat: coat,
            width: 96,
            height: 80,
            animate: false,
            idle: false,
            walkPhase: flight.progress.value * (flight.delivery ? 3.5 : 1.5),
            facingRight: flight.to.dx > flight.from.dx + 4,
          ),
        );
      },
      child: SceneSurface(
        art: WorldArt.meadow,
        radius: 26,
        child: DecoratedBox(
          decoration: const BoxDecoration(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: TimberPlaque(
                  child: Text(
                    c.wandering ? l.catchTitle : l.horseTitle,
                    style: context.type.button.copyWith(color: const Color(0xFFFFF0CF)),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              _PenGrid(
                pens: pens,
                builder: (pen, w, h) => _penTarget(c, content, pen, samples, compact, w, h),
                compact: compact,
              ),
              Expanded(child: _meadow(c, simple)),
              Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8), child: InstructionLine(_instruction(c, l))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _penTarget(
    JylkychyRoundController c,
    ContentBundle content,
    String pen,
    bool sample,
    bool compact,
    double w,
    double h,
  ) {
    final l = L10n.of(context);
    final color = content.horseColors[pen];
    final fx = _fx['pen:$pen'];
    final eliminated = c.eliminatedFor(c.takenSlot).contains(pen);
    final occupied = c.currentHerd.any(
      (slot) => c.statusOf(slot) == HorseStatus.placed && c.horses[slot].horseColor == pen,
    );
    return Fx(
      kind: fx?.$1 ?? FxKind.pop,
      trigger: fx?.$2,
      simple: _simple,
      child: DropTarget(
        id: pen,
        controller: _arena,
        semanticsLabel: l.penSemantics(color?.name.ky ?? pen, color?.name.ru ?? ''),
        builder: (context, hovered, armed) => PenCard(
          term: color?.name.ky ?? pen,
          translation: color?.name.ru,
          // Пока лошадь в пути, в загоне её ещё нет (на L1 там стоит образец масти).
          sampleCoat: sample || (occupied && !_incoming.contains(pen)) ? pen : null,
          gateOpen: _incoming.contains(pen),
          seed: pen.hashCode & 0xff,
          state: eliminated
              ? PenState.hint
              : hovered
              ? PenState.target
              : _rejected == pen
              ? PenState.rejected
              : occupied && !_incoming.contains(pen)
              ? PenState.accepted
              : PenState.idle,
          width: w,
          height: h,
        ),
      ),
    );
  }

  Widget _meadow(JylkychyRoundController c, bool simple) {
    final l = L10n.of(context);
    final herd = c.currentHerd;
    final open = [
      for (final s in herd)
        if (c.statusOf(s) == HorseStatus.meadow) s,
    ];
    final single = herd.length == 1;
    return LayoutBuilder(
      builder: (context, box) {
        // Табун занимает луг целиком: лошади настолько крупные, насколько позволяет место
        // (не меньше 68×80 — ТЗ 4.7), и стоят «вразброс», а не шеренгой.
        const gap = 8.0;
        var herdW = 68.0;
        if (!single) {
          for (var rows = 1; rows <= 2; rows++) {
            final cols = (herd.length / rows).ceil();
            final byWidth = (box.maxWidth - gap * (cols - 1)) / cols;
            final byHeight = (box.maxHeight - gap * (rows - 1)) / rows / 1.14 * 68 / 80;
            herdW = math.max(herdW, math.min(byWidth, byHeight));
          }
          herdW = herdW.clamp(68.0, 128.0).floorToDouble();
        }
        final itemH = single ? math.min(box.maxHeight, c.wandering ? 148.0 : 264.0) : herdW * 80 / 68;
        final itemW = single ? math.min(280.0, itemH * 192 / 184) : herdW;
        final perRow = math.max(1, ((box.maxWidth + gap) / (itemW + gap)).floor());
        final herdRows = (herd.length / perRow).ceil();
        // Сдвиг «вразброс» — только если на него есть место (на 360×640 его может не быть).
        final scatter = single
            ? 0.0
            : math.max(
                0.0,
                math.min(itemH * .14, (box.maxHeight - herdRows * itemH - gap * (herdRows - 1)) / herdRows),
              );
        Widget horse(int slot, {double? phase, bool facingRight = false, double graze = 0}) {
          final fx = _fx['horse:$slot'];
          final item = DragSource(
            id: '$slot',
            controller: _arena,
            enabled: c.phase == HerdPhase.playing,
            semanticsLabel: l.horseSemantics(slot + 1),
            onTap: c.wandering && !c.isCaught(slot) ? () => _catch(slot) : null,
            child: Fx(
              kind: fx?.$1 ?? FxKind.shake,
              trigger: fx?.$2,
              simple: simple,
              child: ValueListenableBuilder<String?>(
                valueListenable: _arena.selected,
                builder: (context, sel, _) => _HorseCard(
                  coat: c.horses[slot].horseColor,
                  number: slot + 1,
                  width: itemW,
                  height: itemH,
                  selected: sel == '$slot',
                  walkPhase: phase,
                  facingRight: facingRight,
                  graze: graze,
                  seed: slot,
                ),
              ),
            ),
          );
          return item;
        }

        Widget roamingHorse(int slot) {
          if (!c.wandering || simple) return horse(slot);
          Widget at(Duration t, {required bool walking}) {
            final r = _roam(t, config: ref.read(configProvider));
            final travel = math.min(1.0, math.max(0.0, (box.maxWidth - itemW) / 148));
            return Transform.translate(
              offset: Offset(r.x * travel, 0),
              child: horse(
                slot,
                phase: walking && r.moving ? t.inMilliseconds / 1050 : null,
                facingRight: r.facingRight,
                graze: walking ? r.graze : 0,
              ),
            );
          }

          if (c.isCaught(slot)) return at(_frozenAt[slot] ?? _wanderT.value, walking: false);
          return ValueListenableBuilder<Duration>(
            valueListenable: _wanderT,
            builder: (context, t, _) => at(t, walking: true),
          );
        }

        // Место лошади в табуне постоянно: ушла в загон — её место пустует, остальные не
        // «перепрыгивают»; ошибочная возвращается на своё место с ✕ и больше не берётся.
        Widget place(int slot) => switch (c.statusOf(slot)) {
          HorseStatus.meadow => roamingHorse(slot),
          HorseStatus.failed => KeyedSubtree(
            key: _arena.sourceKey('$slot'),
            child: ListenableBuilder(
              listenable: _arena.flying,
              builder: (context, child) =>
                  Opacity(opacity: _arena.flying.value.contains('$slot') ? 0 : 1, child: child),
              child: Fx(
                kind: _fx['horse:$slot']?.$1 ?? FxKind.shake,
                trigger: _fx['horse:$slot']?.$2,
                simple: simple,
                // На лугу — сама лошадь с ✕, без цветной плашки: она просто не пошла в загон.
                child: _HorseCard(
                  coat: c.horses[slot].horseColor,
                  number: slot + 1,
                  width: itemW,
                  height: itemH,
                  result: false,
                  plain: true,
                  enter: false,
                  seed: slot,
                ),
              ),
            ),
          ),
          _ => SizedBox(width: itemW, height: itemH),
        };

        return Center(
          child: c.wandering && open.length == 1
              ? roamingHorse(open.single)
              : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (i, slot) in herd.indexed)
                      Padding(
                        padding: EdgeInsets.only(top: i.isOdd ? scatter : 0),
                        child: place(slot),
                      ),
                  ],
                ),
        );
      },
    );
  }

  /// Бродящая лошадь (макет `p2-roam`): −74 → +58 → +8 → −74 за период ровным шагом,
  /// с двумя остановками — на них она опускает голову к траве. Возвращает смещение по x,
  /// направление взгляда (туда, куда шла), идёт ли она сейчас и насколько опущена голова.
  ({double x, bool facingRight, bool moving, double graze}) _roam(Duration t, {required GameConfig config}) {
    final period = config.tabunWanderPeriod.inMicroseconds;
    final p = (t.inMicroseconds % period) / period;
    // Отрезки пропорциональны пути (132, 50, 82 точки) — шаг ровный; остановки по 15 % периода.
    const keys = [(0.0, -74.0), (0.35, 58.0), (0.50, 58.0), (0.6326, 8.0), (0.7826, 8.0), (1.0, -74.0)];
    var lastDirRight = false;
    for (var i = 0; i < keys.length - 1; i++) {
      final (a, x0) = keys[i];
      final (b, x1) = keys[i + 1];
      if (x1 != x0) lastDirRight = x1 > x0;
      if (p > b) continue;
      final k = (p - a) / (b - a);
      if (x1 == x0) {
        // Остановка: голова плавно вниз и обратно, взгляд — туда, куда шла.
        return (x: x0, facingRight: lastDirRight, moving: false, graze: math.sin(math.pi * k));
      }
      return (x: x0 + (x1 - x0) * Curves.easeInOut.transform(k), facingRight: x1 > x0, moving: true, graze: 0.0);
    }
    return (x: keys.last.$2, facingRight: false, moving: false, graze: 0.0);
  }

  /// После ответа на одну лошадь (кадр 19 «принял / отказал»): верный загон, карточка лошади
  /// со статусом и пояснение снизу.
  Widget _revealed(JylkychyRoundController c, int slot, ContentBundle content, L10n l) {
    final lang = Localizations.localeOf(context).languageCode;
    final h = c.horses[slot];
    final r = c.session.answerFor(slot)!;
    final color = content.horseColors[h.horseColor];
    final name = color?.name.ky ?? h.horseColor;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Верно — загон «подпрыгивает», неверно — верный загон пульсирует, лошадь качается
              // (ТЗ 4.7: не только цветом).
              Expanded(
                child: Fx(
                  kind: _fx['pen:${h.horseColor}']?.$1 ?? FxKind.pop,
                  trigger: _fx['pen:${h.horseColor}']?.$2,
                  simple: _simple,
                  child: PenCard(
                    term: name,
                    translation: color?.name.ru,
                    sampleCoat: h.horseColor,
                    state: r.correct ? PenState.accepted : PenState.correctShown,
                    width: 175,
                    height: 152,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Fx(
                  kind: _fx['horse:$slot']?.$1 ?? FxKind.shake,
                  trigger: _fx['horse:$slot']?.$2,
                  simple: _simple,
                  child: _HorseCard(coat: h.horseColor, number: slot + 1, width: 128, height: 112, result: r.correct),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FeedbackCard(
            key: ValueKey('explanation-${c.herdIndex}'),
            kind: r.correct ? FeedbackKind.correct : FeedbackKind.wrong,
            answer: l.correctPen(name),
            answerTranslation: color?.name.ru,
            explanation: h.explanation.of(lang),
            gainLine: r.correct ? l.gainPoints(r.totalPoints) : l.streakReset,
            gainPositive: r.correct,
            buttonLabel: l.nextButton,
            onNext: _next,
          ),
        ],
      ),
    );
  }

  /// Сводный лист табуна (кадр 22 «итоги табуна», D11): по строке на лошадь.
  Widget _herdSummary(JylkychyRoundController c, ContentBundle content, L10n l) {
    final lang = Localizations.localeOf(context).languageCode;
    return SummaryCard(
      key: ValueKey('herd-${c.herdIndex}'),
      title: l.herdSummary(c.herdIndex + 1, c.herds.length),
      rows: [
        for (final slot in c.currentHerd)
          SummaryRow(
            correct: c.session.answerFor(slot)!.correct,
            term: content.horseColors[c.horses[slot].horseColor]?.name.ky ?? '',
            translation: content.horseColors[c.horses[slot].horseColor]?.name.ru,
            gain: c.session.answerFor(slot)!.totalPoints,
            note: c.givenAt(slot) == null ? l.horseNotPlaced : c.horses[slot].explanation.of(lang),
          ),
      ],
      buttonLabel: l.nextButton,
      onNext: _next,
    );
  }
}

/// Раскладка загонов: 3 в ряд (L1, с образцами), иначе 2 колонки (4 — 2×2, 6 — 2×3).
class _PenGrid extends StatelessWidget {
  const _PenGrid({required this.pens, required this.builder, required this.compact});

  final List<String> pens;
  final Widget Function(String pen, double w, double h) builder;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final perRow = pens.length <= 3 ? pens.length : 2;
    final rows = (pens.length / perRow).ceil();
    final h = switch (rows) {
      1 => compact ? 128.0 : 152.0,
      2 => compact ? 104.0 : 128.0,
      _ => compact ? 96.0 : 116.0,
    };
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 8 * (perRow - 1)) / perRow;
        return Column(
          children: [
            for (var r = 0; r < rows; r++) ...[
              if (r > 0) const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = r * perRow; i < math.min(pens.length, (r + 1) * perRow); i++) ...[
                    if (i > r * perRow) const SizedBox(width: 8),
                    SizedBox(width: w, height: h, child: builder(pens[i], w, h)),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

enum PenState { idle, target, hint, accepted, rejected, correctShown }

/// Загон (`PenCard`): ограда на траве, табличка масти 16/24 и перевод 12/16, на L1 — образец
/// масти. Состояния: цель «Сюда», «Убран» подсказкой, «Принял», «Отказ», «Верный» — с ✓/✕.
class PenCard extends StatelessWidget {
  const PenCard({
    super.key,
    required this.term,
    required this.translation,
    required this.state,
    required this.width,
    required this.height,
    this.sampleCoat,
    this.gateOpen = false,
    this.seed = 0,
  });

  final String term;
  final String? translation;
  final PenState state;
  final double width;
  final double height;
  final String? sampleCoat;
  final bool gateOpen;

  /// Ритм idle-жизни лошади в загоне.
  final int seed;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.type;
    final glow = switch (state) {
      PenState.target => const Color(0xFFFFDB85),
      PenState.accepted || PenState.correctShown => const Color(0xFF9AD68B),
      PenState.rejected => const Color(0xFFEFA08C),
      _ => null,
    };
    final status = switch (state) {
      PenState.target => l.penStatusHere,
      PenState.hint => l.penStatusRemoved,
      PenState.accepted => l.penStatusAccepted,
      PenState.rejected => l.penStatusRejected,
      PenState.correctShown => l.penStatusCorrect,
      PenState.idle => null,
    };
    return Opacity(
      opacity: state == PenState.hint ? .4 : 1,
      child: SizedBox(
        width: width,
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: state == PenState.target || gateOpen ? 1.0 : 0.0),
          duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 300),
          builder: (context, gate, _) => Stack(
            fit: StackFit.expand,
            children: [
              PaddockArt(gate: gate, highlight: glow),
              if (sampleCoat != null)
                Positioned(
                  left: width * .18,
                  right: width * .18,
                  top: height * .36,
                  bottom: height * .2,
                  child: HorseArt(
                    coat: sampleCoat!,
                    width: width * .64,
                    height: height * .44,
                    animate: false,
                    seed: seed,
                  ),
                ),
              PaddockArt(gate: gate, highlight: glow, foreground: true),
              Positioned(
                left: 5,
                right: 5,
                top: 0,
                child: TimberPlaque(
                  highlighted: state == PenState.target,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        term,
                        style: t.button.copyWith(color: const Color(0xFFFFF1D2)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (translation != null && height >= 110)
                        Text(
                          translation!,
                          style: t.captionTight.copyWith(color: const Color(0xFFE5CBA4)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              if (status != null)
                Positioned(
                  left: 4,
                  right: 4,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: const Color(0xFFFFF1D2), borderRadius: BorderRadius.circular(6)),
                    child: Row(
                      children: [
                        if (state == PenState.accepted || state == PenState.correctShown)
                          const BIconView(BIcon.check, size: 14, color: Color(0xFF375938)),
                        if (state == PenState.rejected)
                          const BIconView(BIcon.cross, size: 14, color: Color(0xFF9C4030)),
                        Expanded(
                          child: Text(
                            status,
                            style: t.captionTight.copyWith(color: const Color(0xFF433221)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Лошадь на лугу (`Horse/DragItem`): выбранная — контур sky на skySoft; после ответа —
/// successSoft/errorSoft с ✓/✕.
class _HorseCard extends StatelessWidget {
  const _HorseCard({
    required this.coat,
    required this.number,
    required this.width,
    required this.height,
    this.selected = false,
    this.result,
    this.walkPhase,
    this.facingRight = false,
    this.seed = 0,
    this.plain = false,
    this.enter = true,
    this.graze = 0,
  });

  /// Голова к траве на остановке бродящей лошади (0…1).
  final double graze;

  /// Лошадь входит в кадр шагом (новое задание); вернувшаяся после отказа — уже на месте.
  final bool enter;

  /// Результат показывается только значком ✓/✕ рядом с лошадью (на лугу), без плашки.
  final bool plain;

  final String coat;
  final int number;

  /// Ритм idle-жизни: у каждой лошади табуна свой.
  final int seed;
  final double width;
  final double height;
  final bool selected;
  final bool? result;
  final double? walkPhase;
  final bool facingRight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, border) = switch (plain ? null : result) {
      true => (c.successSoft, c.success),
      false => (c.errorSoft, c.error),
      null => (Colors.transparent, Colors.transparent),
    };
    return AnimatedContainer(
      duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 200),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: border == Colors.transparent ? 0 : 2),
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: HorseArt(
                  coat: coat,
                  width: width,
                  height: height - 16,
                  selected: selected,
                  animate: enter,
                  walkPhase: walkPhase,
                  facingRight: facingRight,
                  graze: graze,
                  seed: seed,
                ),
              ),
              Container(
                height: 16,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(color: c.white.withValues(alpha: .9), borderRadius: BorderRadius.circular(8)),
                child: Text('$number', style: context.type.captionTight),
              ),
            ],
          ),
          if (result != null && !plain)
            Positioned(
              right: 4,
              top: 4,
              child: BIconView(
                result! ? BIcon.check : BIcon.cross,
                size: 16,
                color: result! ? c.success : c.error,
                strokeWidth: 2.4,
              ),
            ),
          if (result != null && plain)
            Positioned(
              right: width * .16,
              top: height * .06,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: result! ? c.success : c.error, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: BIconView(
                  result! ? BIcon.check : BIcon.cross,
                  size: 13,
                  color: const Color(0xFFFFFFFF),
                  strokeWidth: 3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
