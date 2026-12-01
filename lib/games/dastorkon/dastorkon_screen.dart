import 'dart:async';
import 'dart:math' as math;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../audio/sfx.dart';
import '../../juice/juice_layer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/dastorkon_round.dart';
import '../../state/round_recorder.dart';
import '../../ui/kit/art.dart';
import '../../ui/kit/feast_art.dart';
import '../../ui/kit/portrait_art.dart';
import '../../ui/kit/controls.dart';
import '../../ui/kit/feedback.dart';
import '../../ui/kit/game_visuals.dart';
import '../../ui/kit/hud.dart';
import '../../ui/kit/icons.dart';
import '../../ui/perf/preload.dart';
import '../../ui/screens/content_error_screen.dart';
import '../../ui/theme/theme.dart';
import '../drag/drag_arena.dart';
import '../drag/drag_kit.dart';
import '../drag/fx.dart';

/// «Дасторкон» (кадры 24–28, 37): дастархан сверху, родственники по краю стола (4/6/8),
/// устукан в центре или на подносе. Перетащить кусок или нажать «кусок → родственник».
/// Режимы: по одному устукану, «Всё блюдо» со шкалой уважения, «Неожиданный гость».
class DastorkonScreen extends ConsumerStatefulWidget {
  const DastorkonScreen({super.key, required this.level, this.mode, this.spec = const RoundSpec()});

  final int level;
  final GameMode? mode;

  /// Обычный раунд или шаг задания дня / финала (возвращает итог через pop).
  final RoundSpec spec;

  @override
  ConsumerState<DastorkonScreen> createState() => _DastorkonScreenState();
}

class _DastorkonScreenState extends ConsumerState<DastorkonScreen> implements RoundDebug {
  /// Для тестов: контроллер раунда и счётчик перестроек экрана (перерисовка во время drag, ТЗ 4.9).
  @override
  Object? get debugController => _c;
  @override
  int debugBuilds = 0;

  DastorkonRoundController? _c;
  late final DragArenaController _arena = DragArenaController(
    onDrop: (item, target) => _drop(int.parse(item), target),
    // Кусок на блюде; в блюде с гостем — и уже положенный (его можно переложить другому, D43).
    canDrag: (item) {
      final c = _c;
      if (c == null || c.phase != DishPhase.playing) return false;
      final st = c.statusOf(int.parse(item));
      return st == PieceStatus.plate || (c.isGuestDish && st == PieceStatus.held);
    },
    // «Взятый» предмет известен с первого кадра жеста — затемнение подсказки действует в drag.
    onPick: (item) {
      _c?.take(int.tryParse(item ?? _arena.selected.value ?? ''));
      if (item != null) _juice?.pick();
    },
    onDelivered: (item, relative) => _arrived(int.parse(item), relative),
  );

  /// Куски, которые ещё летят к гостю: на его тарелке они появятся по прилёту.
  final Set<int> _incoming = {};

  /// Пульт эффектов экрана (слой Flame в `DragRoundScaffold`).
  JuiceController? get _juice =>
      _layerKey.currentContext == null ? null : JuiceLayer.maybeOf(_layerKey.currentContext!);
  final _layerKey = GlobalKey(debugLabel: 'dastorkon-header');

  /// Анимации: место → (вид, счётчик-триггер).
  final Map<String, (FxKind, int)> _fx = {};
  int _fxTick = 0;

  /// Временная подпись под столом («Вернулся · без штрафа», «Пришёл гость»).
  String? _transient;
  Timer? _transientTimer;

  /// Последняя реакция за столом во «Всё блюдо»: место → принял / отказал (до следующего куска).
  final Map<String, bool> _reaction = {};
  bool _finishing = false;
  bool _settling = false;
  Timer? _placementTimer;

  TableMode get _tableMode => switch (widget.mode) {
    GameMode.tableDish => TableMode.dish,
    GameMode.tableGuest => TableMode.guest,
    _ => TableMode.single,
  };

  @override
  void initState() {
    super.initState();
    _arena.selected.addListener(() => _c?.take(int.tryParse(_arena.selected.value ?? '')));
    _arena.returning.addListener(() {
      final back = _arena.returning.value;
      if (back == null || !mounted) return;
      // Отказ родственника — это ошибка, а не «вернулся без штрафа» (по статусу куска: при
      // вводе «нажатие → нажатие» кусок после отказа не возвращается).
      if (_c?.statusOf(int.parse(back.$1)) == PieceStatus.failed) return;
      _note(L10n.of(context).pieceReturned);
    });
    _create();
  }

  Future<void> _create() async {
    final s = ref.read(servicesProvider);
    try {
      final c = await DastorkonRoundController.create(
        level: widget.level,
        config: s.config,
        content: s.content,
        store: s.store,
        levels: ref.read(progressProvider).levels,
        balance: ref.read(balanceProvider),
        onBalance: (b) => ref.read(balanceProvider.notifier).set(b),
        rng: ref.read(roundRngProvider)(),
        spec: widget.spec,
        mode: _tableMode,
      );
      if (!mounted) return;
      c.addListener(_onChange);
      c.saveFailed.addListener(() {
        if (mounted && c.saveFailed.value) showBToast(context, L10n.of(context).saveFailed);
      });
      setState(() => _c = c);
      _preloadNext();
    } on RoundUnavailable {
      if (!mounted) return;
      await showUnavailable(context, GameId.dastorkon, replace: true);
    }
  }

  void _onChange() {
    final c = _c;
    if (c == null || !mounted) return;
    _arena.disabled = c.eliminatedFor(c.takenSlot);
    setState(() {});
  }

  void _note(String text) {
    _transientTimer?.cancel();
    setState(() => _transient = text);
    _transientTimer = Timer(BMotion.toastHold, () {
      if (mounted) setState(() => _transient = null);
    });
  }

  bool get _simple => ref.read(settingsProvider).simpleGraphics || MediaQuery.disableAnimationsOf(context);

  bool _drop(int slot, String relative) {
    final c = _c!;
    final hadGuest = c.guestArrived;
    final hadBonus = c.dishBonusAwarded;
    final out = c.drop(slot, relative);
    if (!out.accepted) return false;
    final l = L10n.of(context);
    if (out.isHeld) {
      // Предварительная раздача: без оценки и звука «верно/неверно» (D43). Место откликнется,
      // когда кусок долетит (_arrived).
      setState(() {
        if (!_simple) _incoming.add(slot);
      });
      if (!hadGuest && c.guestArrived) {
        final guest = c.currentDish.task.guest!;
        setState(() => _fx[guest] = (FxKind.pop, ++_fxTick));
        _note(l.guestArrived(c.relativeNames[guest] ?? guest));
        final at = JuiceController.centerOf(_arena.targetKey(guest));
        if (at != null) _juice?.tap(at);
      }
      if (!_simple) _holdPlacement(const Duration(milliseconds: 1000));
      return true;
    }
    playSfx(ref, out.correct ? Sfx.correct : Sfx.wrong);
    final rec = c.currentDish.task.correctRecipients[c.pieceIndex(slot)];
    setState(() {
      // Оценённый выбор важнее временной подписи («Вернулся · без штрафа»).
      _transientTimer?.cancel();
      _transient = null;
      _reaction.clear();
      if (out.correct) {
        // Родственник «принимает» кусок, когда тот долетит (_arrived).
        if (!_simple) _incoming.add(slot);
      } else {
        _reaction[relative] = false;
        _fx[relative] = (FxKind.refuse, ++_fxTick);
        for (final r in rec) {
          _fx[r] = (FxKind.pulse, ++_fxTick);
        }
      }
    });
    if (c.dishBonusAwarded) playSfx(ref, Sfx.award);
    if (out.correct) {
      // Число баланса побежит, когда до него долетит «+N» от гостя.
      _juice?.holdScore();
      // Страховка: поле не «зависнет», даже если прилёт не случится.
      if (!_simple) _holdPlacement(const Duration(milliseconds: 1000));
    } else {
      final at = JuiceController.centerOf(_arena.targetKey(relative));
      if (at != null) _juice?.wrong(at);
      // Дать увидеть отказ: родственник качает головой, кусок возвращается, потом — пояснение.
      if (!_simple) _holdPlacement(const Duration(milliseconds: 640));
    }
    if (!hadBonus && c.dishBonusAwarded) _bonusBurst();
    return out.correct;
  }

  /// Кусок долетел до принявшего его родственника: кивок, искры и «+N» к балансу (в блюде
  /// с гостем до подтверждения — только отклик места). Только представление: оценка уже
  /// записана в [_drop].
  void _arrived(int slot, String relative) {
    final c = _c;
    if (c == null || !mounted) return;
    final answer = c.session.answerFor(slot);
    setState(() {
      _incoming.remove(slot);
      if (answer == null) {
        _fx[relative] = (FxKind.pop, ++_fxTick);
      } else {
        _fx[relative] = (FxKind.nod, ++_fxTick);
        _reaction
          ..clear()
          ..[relative] = true;
      }
    });
    final at = JuiceController.centerOf(_arena.targetKey(relative));
    if (at != null) {
      if (answer == null) {
        _juice?.land(at, spread: 0.6);
      } else {
        _juice?.correct(at, streak: answer.streakAfter, points: answer.totalPoints);
      }
    }
    // Родственник успевает кивнуть — и только потом пояснение.
    if (!_simple && _settling) _holdPlacement(const Duration(milliseconds: 460));
  }

  /// Блюдо роздано без ошибок: золотой сноп над столом.
  void _bonusBurst() {
    final at = JuiceController.centerOfContext(context);
    if (at != null) _juice?.streakUp(at);
  }

  /// Устуканы и родственники следующего блюда — заранее (ТЗ 4.9), пока раздают текущее.
  void _preloadNext() {
    final c = _c;
    if (c == null || !mounted || c.isLastDish) return;
    final t = c.dishes[c.dishIndex + 1].task;
    preloadAll(ref, context, [
      for (final u in t.ustukans) ArtPaths.ustukan(u),
      for (final r in [...t.seats, ?t.guest]) ArtPaths.relative(r),
    ]);
  }

  /// «Неожиданный гость»: подтвердить раздачу — оценка всех кусков сразу (D43).
  void _confirm() {
    final c = _c!;
    final hadBonus = c.dishBonusAwarded;
    final results = c.confirm();
    if (results.isEmpty) return;
    _arena.selected.value = null;
    playSfx(ref, results.every((r) => r.correct) ? Sfx.correct : Sfx.wrong);
    if (c.dishBonusAwarded) playSfx(ref, Sfx.award);
    // Каждый гость отвечает на свою порцию: кивает или качает головой; очки летят к балансу.
    final points = <String, int>{};
    setState(() {
      _reaction.clear();
      for (final slot in c.currentDish.slots) {
        final seat = c.givenAt(slot);
        final answer = c.session.answerFor(slot);
        if (seat == null || answer == null) continue;
        _reaction[seat] = (_reaction[seat] ?? true) && answer.correct;
        points[seat] = (points[seat] ?? 0) + answer.totalPoints;
      }
      for (final e in _reaction.entries) {
        _fx[e.key] = (e.value ? FxKind.nod : FxKind.refuse, ++_fxTick);
      }
    });
    final juice = _juice;
    if (juice != null) {
      if (points.values.any((p) => p > 0)) juice.holdScore();
      var scolded = false;
      for (final e in _reaction.entries) {
        final at = JuiceController.centerOf(_arena.targetKey(e.key));
        if (at == null) continue;
        if (e.value) {
          juice.correct(at, streak: c.session.streak, points: points[e.key] ?? 0);
        } else if (!scolded) {
          // Одна мягкая вспышка на все отказы — без «наказания».
          scolded = true;
          juice.wrong(at);
        }
      }
    }
    if (!hadBonus && c.dishBonusAwarded) _bonusBurst();
    // Дать увидеть реакцию гостей, потом — сводный лист.
    if (!_simple) _holdPlacement(const Duration(milliseconds: 900));
  }

  Future<void> _hint() async {
    final c = _c;
    if (c == null || !c.hintCheck.available) return;
    playSfx(ref, Sfx.hint);
    await c.useHint();
    final taken = c.takenSlot;
    if (taken != null && _arena.selected.value != '$taken') _arena.selected.value = '$taken';
  }

  Future<void> _next() async {
    final c = _c!;
    final step = await c.next();
    if (step == NextStep.advanced) {
      _arena.selected.value = null;
      _reaction.clear();
      _preloadNext();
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
    _transientTimer?.cancel();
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
    final res = c.lastResult;
    final hint = c.hintCheck;
    final total = c.session.rules.evaluations;
    final answered = [for (var i = 0; i < total; i++) i].where(c.session.isAnswered).length;
    final subtitle = [
      l.levelN(widget.level),
      if (widget.mode != null && widget.mode!.shortTitle(l).isNotEmpty) widget.mode!.shortTitle(l),
    ].join(' · ');
    final frame = widget.spec.frame;
    final heading = roundHeading(l, frame, game: GameId.dastorkon, level: widget.level, subtitle: subtitle);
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
          accent: col.game(GameId.dastorkon),
          progressLabel: frame != null
              ? l.progressCount(frame.index + 1, frame.total)
              : l.progressCount(math.min(answered + 1, total), total),
          progress: frame != null ? (frame.index + 1) / frame.total : math.min(answered + 1, total) / total,
          streak: c.session.streak,
          multiplier: c.session.multiplier,
          hintState: hintChipState(hint),
          hintPrice: hint.price,
          hintsUsed: c.session.hintsUsed,
          hintsPerRound: config.hintsPerRound,
          onHint: _hint,
          simple: simple,
          tierUp:
              res != null &&
              c.session.rules.multiplierFor(res.streakAfter) != c.session.rules.multiplierFor(res.streakBefore),
        ),
      ],
    );
    // Ключи: смена стола на пояснение и на следующее блюдо — с плавным проявлением.
    final Widget body;
    if (c.phase == DishPhase.explained && !_settling && !c.isWholeDish) {
      body = KeyedSubtree(key: ValueKey('reveal-${c.dishIndex}'), child: _revealed(c, content, l));
    } else if (c.phase == DishPhase.explained && !_settling) {
      body = SingleChildScrollView(key: ValueKey('summary-${c.dishIndex}'), child: _dishSummary(c, content, l));
    } else {
      body = KeyedSubtree(key: ValueKey('play-${c.dishIndex}'), child: _playing(c, content, l, simple));
    }
    return DragRoundScaffold(
      header: KeyedSubtree(key: _layerKey, child: header),
      body: body,
      onExit: _exit,
      game: GameId.dastorkon,
      simple: simple,
    );
  }

  String _instruction(DastorkonRoundController c, L10n l) {
    if (_transient != null) return _transient!;
    final taken = c.takenSlot;
    final hint = c.hintCheck;
    if (taken != null && c.eliminatedFor(taken).isNotEmpty) return l.recipientRemoved;
    return switch (hintChipState(hint)) {
      HintChipState.low => '${l.hint}: ${l.hintReasonLow(hint.price)}',
      HintChipState.limit => l.hintReasonLimit(ref.read(configProvider).hintsPerRound),
      _ => l.dragHintTableShort,
    };
  }

  Widget _playing(DastorkonRoundController c, ContentBundle content, L10n l, bool simple) {
    final lang = Localizations.localeOf(context).languageCode;
    final t = c.currentDish.task;
    final compact = isCompact(context);
    final whole = c.isWholeDish;
    final single = c.currentDish.slots.first;
    final u = content.ustukans[c.ustukanOf(single)];
    // Ориентир (ТЗ 4.3): L1 — кому отдать, L2 — ситуация, L3 — без ориентира.
    final orient = t.situation?.of(lang);
    final table = _Table(
      c: c,
      content: content,
      arena: _arena,
      fx: _fx,
      reaction: _reaction,
      incoming: _incoming,
      simple: simple,
      compact: compact,
      centre: whole
          ? _CentrePlate(
              guest: c.isGuestDish,
              arrived: c.guestArrived,
              guestName: t.guest == null ? null : c.relativeNames[t.guest],
            )
          : _pieceSource(c, single, content, plate: true),
    );
    return DragArena(
      controller: _arena,
      simple: simple,
      floatingSize: const Size(80, 80),
      floatingBuilder: (context, item) =>
          ArtImage(ArtPaths.ustukan(c.ustukanOf(int.parse(item))), width: 80, height: 80),
      child: Column(
        children: [
          if (whole) ...[
            // Потеря уважения — шкала вздрагивает (не только цветом).
            Fx(
              kind: FxKind.shake,
              trigger: (c.respect?.value ?? 0) < (c.respect?.start ?? 0) ? c.respect?.value : null,
              simple: simple,
              playOnMount: false,
              child: _RespectStrip(
                value: c.respect?.value ?? 0,
                max: c.respect?.start ?? 1,
                right: c.isGuestDish
                    ? (c.guestArrived ? l.guestNew(c.relativeNames[t.guest] ?? '') : l.guestComing)
                    : l.dishCount(c.dishIndex + 1, c.dishes.length),
              ),
            ),
            const SizedBox(height: 8),
          ] else ...[
            Text(u?.name.ky ?? '', style: context.type.section, textAlign: TextAlign.center),
            Text(u?.name.ru ?? '', style: context.type.captionTight.copyWith(color: context.colors.muted)),
            if (orient != null) ...[
              const SizedBox(height: 8),
              Text(orient, style: context.type.button, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 8),
          ],
          if (whole) table else Expanded(child: table),
          if (whole) ...[
            const SizedBox(height: 8),
            _Tray(
              columns: c.isGuestDish || c.currentDish.slots.length > 4 ? 3 : 2,
              gap: c.isGuestDish || compact ? 4 : 8,
              children: [for (final s in c.currentDish.slots) _pieceSource(c, s, content, plate: false)],
            ),
          ],
          const SizedBox(height: 8),
          // «Неожиданный гость» (кадр 37): под порциями — только «Подтвердить»; о приходе гостя
          // говорят полоса уважения и центр стола.
          if (c.isGuestDish)
            SizedBox(
              width: double.infinity,
              child: BButton(label: l.confirmShort, onPressed: c.canConfirm ? _confirm : null),
            )
          else ...[
            InstructionLine(_instruction(c, l)),
            const SizedBox(height: 4),
            Text(
              l.expertNote,
              style: context.type.captionTight.copyWith(
                color: const Color(0xFFFFFFFF),
                shadows: const [Shadow(color: Color(0x99000000), blurRadius: 6)],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pieceSource(DastorkonRoundController c, int slot, ContentBundle content, {required bool plate}) {
    final l = L10n.of(context);
    final id = c.ustukanOf(slot);
    final u = content.ustukans[id];
    final st = c.statusOf(slot);
    final holder = c.heldAt(slot) ?? c.givenAt(slot);
    final open = st == PieceStatus.plate || (c.isGuestDish && st == PieceStatus.held);
    return DragSource(
      id: '$slot',
      controller: _arena,
      enabled: open && c.phase == DishPhase.playing,
      semanticsLabel: l.pieceSemantics(c.pieceIndex(slot) + 1, u?.name.ky ?? id),
      child: plate && st == PieceStatus.given
          ? const SizedBox.expand()
          : ValueListenableBuilder<String?>(
              valueListenable: _arena.selected,
              builder: (context, sel, _) => _PieceCard(
                ustukan: id,
                term: u?.name.ky ?? id,
                // Порция гостя (кадр 37): внизу — кому отдана, пока никому — «—».
                translation: c.isGuestDish ? '—' : u?.name.ru,
                holder: holder == null ? null : (c.relativeNames[holder] ?? holder),
                plate: plate,
                selected: sel == '$slot',
                state: switch (st) {
                  PieceStatus.given => true,
                  PieceStatus.failed => false,
                  _ => null,
                },
              ),
            ),
    );
  }

  /// После ответа на один устукан (кадр 24 «принял / отказал»): верный получатель, кусок
  /// со статусом и пояснение снизу.
  Widget _revealed(DastorkonRoundController c, ContentBundle content, L10n l) {
    final lang = Localizations.localeOf(context).languageCode;
    final slot = c.currentDish.slots.first;
    final t = c.currentDish.task;
    final r = c.session.answerFor(slot)!;
    final rec = t.correctRecipients.first;
    final first = rec.first;
    final u = content.ustukans[c.ustukanOf(slot)];
    final names = rec.map((x) => c.relativeNames[x] ?? x).join(' / ');
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  height: 120,
                  // Верно — родственник кивает, неверно — верный пульсирует (ТЗ 4.7: не только цветом).
                  child: Fx(
                    kind: _fx[first]?.$1 ?? FxKind.nod,
                    trigger: _fx[first]?.$2,
                    simple: _simple,
                    child: _SeatCard(
                      relative: first,
                      term: c.relativeNames[first] ?? first,
                      translation: content.relatives[first]?.name.ru.toLowerCase(),
                      state: r.correct ? _SeatState.accepted : _SeatState.correctShown,
                      trigger: c.dishIndex,
                      served: r.correct ? [c.ustukanOf(slot)] : const [],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: SizedBox(
                    width: 104,
                    height: 104,
                    child: _PieceCard(
                      ustukan: c.ustukanOf(slot),
                      term: u?.name.ky ?? '',
                      plate: true,
                      state: r.correct,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FeedbackCard(
            key: ValueKey('explanation-${c.dishIndex}'),
            kind: r.correct ? FeedbackKind.correct : FeedbackKind.wrong,
            answer: l.tableAnswer(u?.name.ky ?? '', names),
            answerTranslation:
                '${u?.name.ru ?? ''} · ${rec.map((x) => content.relatives[x]?.name.ru.toLowerCase() ?? x).join(' / ')}',
            explanation: t.explanation.of(lang),
            gainLine: r.correct ? l.gainPoints(r.totalPoints) : l.streakReset,
            gainPositive: r.correct,
            buttonLabel: l.nextButton,
            onNext: _next,
          ),
        ],
      ),
    );
  }

  /// Сводный лист блюда (кадр 27 «сводный лист», D11): по строке на кусок, статус блюда.
  Widget _dishSummary(DastorkonRoundController c, ContentBundle content, L10n l) {
    final lang = Localizations.localeOf(context).languageCode;
    final t = c.currentDish.task;
    final ok = c.currentDish.slots.where((s) => c.session.answerFor(s)?.correct ?? false).length;
    final respect = c.respect?.value ?? 0;
    final status = c.dishFailed
        ? l.dishFailedStatus
        : c.dishBonusAwarded
        ? l.dishPerfectStatus(c.config.dishPerfectBonus, respect)
        : l.dishPlainStatus(respect);
    return SummaryCard(
      key: ValueKey('dish-${c.dishIndex}'),
      title: l.dishSummaryTitleN(c.dishIndex + 1, c.dishes.length, ok, c.currentDish.slots.length),
      rows: [
        for (final slot in c.currentDish.slots)
          SummaryRow(
            correct: c.session.answerFor(slot)!.correct,
            term:
                '${c.ustukanNames[c.ustukanOf(slot)]} · ${t.correctRecipients[c.pieceIndex(slot)].map((x) => c.relativeNames[x] ?? x).join(' / ')}',
            gain: c.session.answerFor(slot)!.totalPoints,
            note: c.givenAt(slot) == null ? l.pieceNotGiven : t.noteFor(c.pieceIndex(slot)).of(lang),
          ),
      ],
      status: status,
      buttonLabel: c.isLastDish ? l.nextButton : l.nextDish,
      onNext: _next,
    );
  }
}

/// Шкала уважения (`Table/Respect`): «Уважение 100 · Блюдо 1/2», полоса цвета игры.
class _RespectStrip extends StatelessWidget {
  const _RespectStrip({required this.value, required this.max, required this.right});

  final int value;
  final int max;
  final String right;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final low = value <= max * 0.2;
    return Semantics(
      label: '${l.respectN(value)}. $right',
      liveRegion: true,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: GameMotionScope.reduced(context) ? Duration.zero : BMotion.grow,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: low ? c.errorSoft : c.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: (low ? c.error : c.game(GameId.dastorkon)).withValues(alpha: 0.18)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                BIconView(BIcon.heart, size: 14, color: low ? c.error : c.game(GameId.dastorkon)),
                const SizedBox(width: 5),
                Expanded(child: Text(l.respectN(value), style: t.secondaryStrong, maxLines: 1)),
                Flexible(
                  child: Text(right, style: t.captionTight, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: max == 0 ? 0 : value / max),
                duration: GameMotionScope.reduced(context) ? Duration.zero : BMotion.grow,
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: c.sand,
                  color: low ? c.error : c.game(GameId.dastorkon),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Стол 3×3 (`Table/Dastarkhan`): места по краю — 4 (углы), 6 (верх и низ), 8 (весь край);
/// в центре — устукан или блюдо. Реалистичная ткань и посуда — [WorldArt.table].
class _Table extends StatelessWidget {
  const _Table({
    required this.c,
    required this.content,
    required this.arena,
    required this.fx,
    required this.reaction,
    required this.incoming,
    required this.simple,
    required this.compact,
    required this.centre,
  });

  /// Куски, которые ещё летят к гостям (на тарелках их пока нет).
  final Set<int> incoming;

  final DastorkonRoundController c;
  final ContentBundle content;
  final DragArenaController arena;
  final Map<String, (FxKind, int)> fx;
  final Map<String, bool> reaction;
  final bool simple;
  final bool compact;
  final Widget centre;

  /// Клетки 3×3 для N мест (0..8, 4 — центр).
  static List<int> cellsFor(int n) => switch (n) {
    <= 4 => [0, 2, 6, 8],
    <= 6 => [0, 1, 2, 6, 7, 8],
    _ => [0, 1, 2, 3, 5, 6, 7, 8],
  };

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = c.currentDish.task;
    // Гость занимает своё место с начала блюда (плашка «Ждём»), садится после N кусков (D43).
    final seats = [...t.seats, ?t.guest];
    final cells = cellsFor(seats.length);
    final taken = c.takenSlot;
    final eliminated = c.eliminatedFor(taken);
    // Что лежит на тарелке гостя: принятые и предварительно отданные куски. Отвергнутый
    // кусок на тарелку не попадает, летящий — появится по прилёту.
    List<String> plateOf(String r) => [
      for (final s in c.currentDish.slots)
        if ((c.heldAt(s) == r || c.givenAt(s) == r) && c.statusOf(s) != PieceStatus.failed && !incoming.contains(s))
          c.ustukanOf(s),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        // Высота стола по кадрам: «по одному» и «Всё блюдо» — 364 (360×640 — 272),
        // «Неожиданный гость» — 320 (224): ниже ещё порции и кнопка подтверждения.
        final h = box.hasBoundedHeight
            ? box.maxHeight
            : c.isGuestDish
            ? (compact ? 224.0 : 320.0)
            : (compact ? 272.0 : 364.0);
        final cw = (w - 8) / 3;
        final ch = (h - 8) / 3;
        Widget at(int cell, Widget child) =>
            Positioned(left: (cell % 3) * (cw + 4), top: (cell ~/ 3) * (ch + 4), width: cw, height: ch, child: child);
        // Стол — сам кадр дасторкона позади экрана: гости сидят прямо на скатерти.
        return SizedBox(
          height: h,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, r) in seats.indexed)
                at(
                  cells[math.min(i, cells.length - 1)],
                  GameEntrance(
                    key: ValueKey('seat-$r'),
                    trigger: (c.dishIndex, r == t.guest && c.guestArrived),
                    delay: Duration(milliseconds: i * 35),
                    child: r == t.guest && !c.guestArrived
                        ? _SeatCard(relative: r, term: '…', translation: l.waitingGuest, state: _SeatState.waiting)
                        : Fx(
                            kind: fx[r]?.$1 ?? FxKind.nod,
                            trigger: fx[r]?.$2,
                            simple: simple,
                            child: DropTarget(
                              id: r,
                              controller: arena,
                              semanticsLabel: '${c.relativeNames[r] ?? r} · ${content.relatives[r]?.name.ru ?? ''}',
                              builder: (context, hovered, armed) => _SeatCard(
                                relative: r,
                                armed: armed,
                                trigger: fx[r]?.$2,
                                term: c.relativeNames[r] ?? r,
                                translation: content.relatives[r]?.name.ru.toLowerCase(),
                                served: plateOf(r),
                                count: plateOf(r).length,
                                state: eliminated.contains(r)
                                    ? _SeatState.hint
                                    : hovered
                                    ? _SeatState.target
                                    : switch (reaction[r]) {
                                        true => _SeatState.accepted,
                                        false => _SeatState.rejected,
                                        null => _SeatState.idle,
                                      },
                              ),
                            ),
                          ),
                  ),
                ),
              at(4, Padding(padding: const EdgeInsets.all(4), child: centre)),
            ],
          ),
        );
      },
    );
  }
}

enum _SeatState { idle, target, hint, accepted, rejected, correctShown, waiting }

/// Место за столом (`PersonSeat`): портрет, термин 16/24 и перевод 12/16; цель — sky,
/// убран подсказкой — disabled, принял — success, отказал — error, гость ещё не пришёл — «Ждём».
class _SeatCard extends StatelessWidget {
  const _SeatCard({
    required this.relative,
    required this.term,
    this.translation,
    required this.state,
    this.count = 0,
    this.served = const [],
    this.armed = false,
    this.trigger,
  });

  final String relative;
  final String term;
  final String? translation;
  final _SeatState state;
  final bool armed;
  final Object? trigger;

  /// Сколько кусков уже у этого родственника («Всё блюдо», гость).
  final int count;
  final List<String> served;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    const white = Color(0xFFFFFFFF);
    final ring = switch (state) {
      _SeatState.target => c.gold,
      _SeatState.hint || _SeatState.waiting => const Color(0x66FFFFFF),
      _SeatState.accepted || _SeatState.correctShown => c.success,
      _SeatState.rejected => c.error,
      _SeatState.idle => armed ? white : const Color(0xD9FFFFFF),
    };
    final badge = switch (state) {
      _SeatState.accepted || _SeatState.correctShown => BIcon.check,
      _SeatState.rejected => BIcon.cross,
      _ => null,
    };
    final reduced = GameMotionScope.reduced(context);
    return LayoutBuilder(
      builder: (context, box) {
        final portrait = math.min(84.0, box.maxHeight - 40).clamp(30.0, 84.0);
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: box.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedScale(
                        scale: state == _SeatState.target ? 1.1 : 1,
                        duration: reduced ? Duration.zero : BMotion.hint,
                        curve: Curves.easeOutBack,
                        child: AnimatedContainer(
                          duration: reduced ? Duration.zero : BMotion.hint,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              if (state == _SeatState.target)
                                BoxShadow(color: c.gold.withValues(alpha: 0.7), blurRadius: 18, spreadRadius: 2),
                            ],
                          ),
                          child: FamilyPortrait(
                            relative: relative,
                            size: portrait,
                            ringColor: ring,
                            ringWidth: state == _SeatState.idle ? 2 : 3.5,
                            opacity: state == _SeatState.waiting || state == _SeatState.hint ? .4 : 1,
                            trigger: (trigger, state),
                            mood: switch (state) {
                              _SeatState.accepted || _SeatState.correctShown => PortraitMood.pleased,
                              _SeatState.rejected => PortraitMood.unsure,
                              _SeatState.target => PortraitMood.welcoming,
                              _SeatState.waiting || _SeatState.hint => PortraitMood.waiting,
                              _SeatState.idle => PortraitMood.neutral,
                            },
                          ),
                        ),
                      ),
                      if (served.isNotEmpty)
                        Positioned(
                          bottom: -4,
                          right: -6,
                          width: 32,
                          height: 32,
                          child: GuestPlate(
                            highlight: state == _SeatState.accepted,
                            child: ArtImage(ArtPaths.ustukan(served.last), width: 24, height: 24),
                          ),
                        ),
                      if (badge != null)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: BIconView(badge, size: 13, color: white, strokeWidth: 3),
                          ),
                        ),
                      if (count > 0)
                        Positioned(
                          top: -2,
                          left: -2,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 22),
                            height: 22,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(11)),
                            alignment: Alignment.center,
                            child: Text('$count', style: t.captionTight.copyWith(color: const Color(0xFF000000))),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      color: state == _SeatState.target ? c.gold : const Color(0xB3000000),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          term,
                          style: t.secondaryStrong.copyWith(
                            color: state == _SeatState.target ? const Color(0xFF000000) : white,
                            height: 1.25,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        if (translation != null)
                          Text(
                            translation!,
                            style: t.captionTight.copyWith(
                              color: state == _SeatState.target ? const Color(0xB3000000) : const Color(0xCCFFFFFF),
                              fontSize: 11,
                              height: 1.25,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Блюдо в центре стола («Всё блюдо», гость): «Раздай» / «Ждём гостя» и общий устукан.
class _CentrePlate extends StatelessWidget {
  const _CentrePlate({required this.guest, required this.arrived, this.guestName});

  final bool guest;
  final bool arrived;

  /// Имя пришедшего гостя — под «Новый гость» (кадр 37).
  final String? guestName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: const RadialGradient(colors: [Color(0xFFFFFBEE), Color(0xFFE8D7B5)]),
        borderRadius: BorderRadius.circular(48),
        border: Border.all(color: const Color(0xFFC4A16C), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x3052391F), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(guest ? (arrived ? l.guestNewShort : l.guestWaitShort) : l.tableCentre, style: t.button),
              if (guest && arrived && guestName != null)
                Text(guestName!, style: t.button)
              else ...[
                const SizedBox(height: 4),
                ArtImage(ArtPaths.ustukan('jambash'), width: 32, height: 32),
              ],
              Text(guest && arrived ? l.reassign : l.exampleMark, style: t.captionTight.copyWith(color: c.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Поднос кусков «Всё блюдо» и порции гостя (`Table/DragItem`, `P2/Portion`): карточки 64 в
/// высоту, две колонки на 4 куска, три — на 6 и у гостя; зазор 8, на 360×640 и у гостя — 4.
class _Tray extends StatelessWidget {
  const _Tray({required this.children, required this.columns, required this.gap});

  final List<Widget> children;
  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var r = 0; r * columns < children.length; r++) ...[
        if (r > 0) SizedBox(height: gap),
        Row(
          children: [
            for (var k = 0; k < columns; k++) ...[
              if (k > 0) SizedBox(width: gap),
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: r * columns + k < children.length ? children[r * columns + k] : null,
                ),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}

/// Устукан (`Table/DragItem`): на блюде — крупная картинка; на подносе — картинка, термин,
/// перевод или кому отдан. Выбран — контур sky; принят — success; отказ — error с ✕.
class _PieceCard extends StatelessWidget {
  const _PieceCard({
    required this.ustukan,
    required this.term,
    this.translation,
    this.holder,
    required this.plate,
    this.selected = false,
    this.state,
  });

  final String ustukan;
  final String term;
  final String? translation;
  final String? holder;
  final bool plate;
  final bool selected;
  final bool? state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final (bg, border, bw) = switch (state) {
      true => (c.successSoft, c.success, 2.0),
      false => (c.errorSoft, c.error, 2.0),
      // Порция гостя уже назначена (`P2/Portion/assigned`) — sand, до подтверждения можно переложить.
      null =>
        selected
            ? (c.skySoft, c.sky, 2.0)
            : holder != null
            ? (c.sand, c.border, 1.0)
            : (c.white, c.border, 1.0),
    };
    final icon = switch (state) {
      true => BIconView(BIcon.check, size: 16, color: c.success, strokeWidth: 2.4),
      false => BIconView(BIcon.cross, size: 16, color: c.error, strokeWidth: 2.4),
      null => null,
    };
    return Container(
      decoration: BoxDecoration(
        color: plate ? const Color(0xFFFFF9E9) : bg,
        shape: plate ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: plate ? null : BorderRadius.circular(12),
        border: Border.all(
          color: plate && !selected && state == null ? const Color(0xFFC4A16C) : border,
          width: plate ? 2 : bw,
        ),
        gradient: plate ? const RadialGradient(colors: [Color(0xFFFFFDF5), Color(0xFFE3D2AF)]) : null,
        boxShadow: plate ? const [BoxShadow(color: Color(0x4052391F), blurRadius: 10, offset: Offset(0, 5))] : null,
      ),
      child: Stack(
        children: [
          if (plate)
            LayoutBuilder(
              builder: (context, box) {
                final size = math.max(0.0, math.min(box.maxWidth, box.maxHeight) - 12);
                return Center(
                  child: ArtImage(ArtPaths.ustukan(ustukan), width: size, height: size),
                );
              },
            )
          else
            // Карточка подноса (`Table/DragItem`, `P2/Portion`): картинка 32, название 14/20 до двух
            // строк, внизу — кому отдан кусок или перевод.
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 4, 4, 4),
              child: Row(
                children: [
                  ArtImage(ArtPaths.ustukan(ustukan), width: 32, height: 40),
                  const SizedBox(width: 2),
                  Expanded(
                    child: ShrinkToFit(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        height: 56,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(term, style: t.secondaryStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const Spacer(),
                            Text(
                              holder ?? translation ?? '',
                              style: t.captionTight.copyWith(color: c.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (icon != null) Positioned(right: 4, top: 4, child: icon),
        ],
      ),
    );
  }
}
