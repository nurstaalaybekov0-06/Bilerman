import 'dart:async';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../audio/sfx.dart';
import '../../juice/juice_layer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/placement_round.dart';
import '../../state/round_recorder.dart';
import '../../ui/kit/art.dart';
import '../../ui/kit/controls.dart';
import '../../ui/kit/feedback.dart';
import '../../ui/kit/game_visuals.dart';
import '../../ui/kit/home_widgets.dart';
import '../../ui/kit/hud.dart';
import '../../ui/kit/icons.dart';
import '../../ui/kit/vector_art.dart';
import '../../ui/kit/world_art.dart';
import '../../ui/screens/content_error_screen.dart';
import '../../ui/theme/theme.dart';
import '../drag/drag_arena.dart';
import '../drag/drag_kit.dart';
import '../drag/fx.dart';
import '../option_scenes.dart';
import '../tuugandar/tree_view.dart';

/// Сборки P2 (кадры 31 «Собери дерево», 33 «Возрастная шкала», 34 «Сборка пословицы»):
/// вопрос, места 2×2 (sand, подпись и портрет), плашки 2×2 с переводом, «Проверить».
/// Плашка → место нажатиями или перетаскиванием; нажатие на занятое место возвращает плашку.
/// После проверки поле уступает место символу задания и карточке пояснения (P2-кадры «верно»).
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key, required this.game, required this.level, required this.kind});

  final GameId game;
  final int level;
  final PlacementKind kind;

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> implements RoundDebug {
  PlacementRoundController? _c;
  RoundTimer? _timer;
  late final DragArenaController _arena = DragArenaController(
    onDrop: (item, target) {
      final ok = _c?.place(target, int.parse(item)) ?? false;
      // Пока плашка летит, место ещё «пустое»: слово появится, когда она встанет.
      if (ok && !_simple) setState(() => _incoming.add(target));
      return ok;
    },
    canDrag: (item) => _c?.phase == PlacementPhase.placing && !(_c?.isTileUsed(int.parse(item)) ?? true),
    onPick: (item) {
      if (item != null) _juice?.pick();
    },
    onDelivered: (item, slot) => _snapped(slot),
  );
  bool _finishing = false;

  /// Места, к которым плашка ещё летит.
  final Set<String> _incoming = {};

  /// Отклики мест: место → (вид, счётчик-триггер).
  final Map<String, (FxKind, int)> _fx = {};
  int _fxTick = 0;

  /// После «Проверить» поле ещё показывает, что встало верно, а что нет; пояснение ждёт.
  bool _settling = false;
  Timer? _verdictTimer;

  bool get _simple => ref.read(settingsProvider).simpleGraphics || MediaQuery.disableAnimationsOf(context);

  /// Пульт эффектов экрана (слой Flame в `DragRoundScaffold`).
  JuiceController? get _juice =>
      _layerKey.currentContext == null ? null : JuiceLayer.maybeOf(_layerKey.currentContext!);
  final _layerKey = GlobalKey(debugLabel: 'placement-header');
  final _boardKey = GlobalKey(debugLabel: 'placement-board');

  /// Плашка встала на место: место «подпрыгивает», кольцо, лёгкая вибрация.
  void _snapped(String slot) {
    if (!mounted) return;
    // Плашка долетела уже после «Проверить» — итог на поле важнее.
    if (_c?.phase != PlacementPhase.placing) {
      setState(() => _incoming.remove(slot));
      return;
    }
    setState(() {
      _incoming.remove(slot);
      _fx[slot] = (FxKind.pop, ++_fxTick);
    });
    final at = JuiceController.centerOf(_arena.targetKey(slot));
    if (at != null) _juice?.snap(at, color: context.colors.sky);
  }

  /// Итог проверки на самом поле: верные места «подпрыгивают», неверные вздрагивают;
  /// искры и «+N» либо мягкая вспышка. Оценка уже записана — это только показ.
  void _showVerdict(PlacementRoundController c) {
    final total = c.lastAnswers.fold<int>(0, (s, a) => s + a.totalPoints);
    setState(() {
      _incoming.clear();
      for (final slot in c.current.slots) {
        final ok = c.result[slot];
        if (ok != null) _fx[slot] = (ok ? FxKind.pop : FxKind.shake, ++_fxTick);
      }
    });
    final at = JuiceController.centerOf(_boardKey);
    if (at != null) {
      if (total > 0) {
        _juice?.holdScore();
        _juice?.correct(at, streak: c.session.streak, points: total);
      } else {
        _juice?.wrong(at);
      }
    }
    if (_simple) return;
    _settling = true;
    _verdictTimer?.cancel();
    _verdictTimer = Timer(const Duration(milliseconds: 760), () {
      if (mounted) setState(() => _settling = false);
    });
  }

  @override
  Object? get debugController => _c;
  @override
  int debugBuilds = 0;

  @override
  void initState() {
    super.initState();
    if (widget.kind.timed) _timer = RoundTimer(limit: ref.read(configProvider).chechenTimer, clock: clock.now);
    _create();
  }

  Future<void> _create() async {
    final s = ref.read(servicesProvider);
    try {
      final c = await PlacementRoundController.create(
        kind: widget.kind,
        game: widget.game,
        level: widget.level,
        config: s.config,
        content: s.content,
        store: s.store,
        levels: ref.read(progressProvider).levels,
        balance: ref.read(balanceProvider),
        onBalance: (b) => ref.read(balanceProvider.notifier).set(b),
        rng: ref.read(roundRngProvider)(),
      );
      if (!mounted) return;
      c.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() => _c = c);
      _timer?.restart();
    } on RoundUnavailable {
      if (!mounted) return;
      await showUnavailable(context, widget.game, replace: true);
    }
  }

  void _check() {
    final c = _c!;
    // Двойной тап по «Проверить»: вторая проверка ничего не оценивает и не празднует.
    if (c.phase != PlacementPhase.placing || !c.allFilled) return;
    c.check(elapsed: _timer?.elapsed);
    _timer?.pause();
    playSfx(ref, c.lastCorrect ? Sfx.correct : Sfx.wrong);
    _showVerdict(c);
  }

  /// Время вышло (пословица, кадр 34 «timeout»): задание неверно, плашки не важны.
  void _onTimeout() {
    final c = _c;
    if (c == null || c.phase != PlacementPhase.placing) return;
    _arena.selected.value = null;
    c.timeout(_timer!.limit);
    _timer!.pause();
    playSfx(ref, Sfx.wrong);
    _showVerdict(c);
  }

  Future<void> _hint() async {
    final c = _c;
    if (c == null || !c.hintCheck.available) return;
    playSfx(ref, Sfx.hint);
    await c.useHint();
  }

  Future<void> _next() async {
    final c = _c!;
    final step = await c.next();
    if (step == NextStep.advanced) {
      _timer?.restart();
      _fx.clear();
      return;
    }
    // Двойной тап по «Дальше» не должен завершать раунд досрочно.
    if (step != NextStep.roundOver || _finishing) return;
    _finishing = true;
    final summary = await c.finish(yurtBefore: ref.read(progressProvider).yurt);
    await ref.read(progressProvider.notifier).reload();
    if (summary.levelBonus > 0 || summary.newParts.isNotEmpty) playSfx(ref, Sfx.award);
    if (mounted) context.pushReplacement('/results', extra: summary);
  }

  Future<void> _exit() async {
    final c = _c;
    if (c == null || c.session.answeredCount == 0) {
      context.pop();
      return;
    }
    if (!await confirmExitRound(context)) return;
    await c.flush();
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    _verdictTimer?.cancel();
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
    final simple =
        ref.watch(settingsProvider.select((s) => s.simpleGraphics)) || MediaQuery.disableAnimationsOf(context);
    final hint = c.hintCheck;
    final placing = c.phase == PlacementPhase.placing;
    final last = c.lastAnswers.lastOrNull;
    // После проверки и когда всё уже стоит верно подсказка не «запрещена», а израсходована (`Hint/answered`).
    final hintState = !placing || hint.block == HintBlock.disabled ? HintChipState.used : hintChipState(hint);
    final header = Column(
      children: [
        RoundTopBar(
          title: widget.game.title(l),
          subtitle: l.levelN(widget.level),
          balance: ref.watch(balanceProvider),
          onExit: _exit,
          simple: simple,
        ),
        const SizedBox(height: 8),
        RoundHudRow(
          accent: col.game(widget.game),
          progressLabel: l.progressCount(c.index + 1, c.tasks.length),
          progress: (c.index + 1) / c.tasks.length,
          streak: c.session.streak,
          multiplier: c.session.multiplier,
          hintState: hintState,
          hintPrice: hint.price,
          hintsUsed: c.session.hintsUsed,
          hintsPerRound: config.hintsPerRound,
          onHint: _hint,
          simple: simple,
          tierUp:
              last != null &&
              c.session.rules.multiplierFor(last.streakAfter) != c.session.rules.multiplierFor(last.streakBefore),
        ),
      ],
    );
    // Ключи: смена поля на пояснение и на следующую сборку — с плавным проявлением.
    return DragRoundScaffold(
      game: widget.game,
      simple: simple,
      header: KeyedSubtree(key: _layerKey, child: header),
      body: placing || _settling
          ? KeyedSubtree(key: ValueKey('play-${c.index}'), child: _playing(c, l, simple))
          : KeyedSubtree(key: ValueKey('feedback-${c.index}'), child: _feedback(c, l)),
      onExit: _exit,
    );
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  Widget _playing(PlacementRoundController c, L10n l, bool simple) {
    final compact = isCompact(context);
    final task = c.current;
    final col = context.colors;
    final t = context.type;
    final gap = compact ? 4.0 : 8.0;
    final prompt =
        task.prompt?.of(_lang) ??
        switch (widget.kind) {
          PlacementKind.buildTree => l.buildTreeHint,
          PlacementKind.ageScale => l.assembleScalePrompt,
          PlacementKind.proverb => l.assembleProverbPrompt,
        };
    final bonus = ref.read(configProvider).chechenSpeedBonus;
    return DragArena(
      controller: _arena,
      simple: simple,
      floatingSize: const Size(96, 80),
      floatingBuilder: (context, item) => _DragPreview(text: task.tiles[int.parse(item)]),
      // Всё задание — на белой карточке поверх кадра мира: читается на любом фото.
      child: SingleChildScrollView(
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            color: col.felt,
            borderRadius: BorderRadius.circular(BShape.rCard),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                prompt,
                style: t.question.copyWith(fontSize: compact ? 17 : 19),
                textAlign: TextAlign.center,
              ),
              if (task.note case final note?) ...[
                SizedBox(height: gap),
                Text(note.of(_lang), style: t.captionTight, textAlign: TextAlign.center),
              ],
              if (widget.kind == PlacementKind.ageScale && task.speciesId != null) ...[
                SizedBox(height: gap),
                _AnimalStrip(speciesId: task.speciesId!, note: l.assembleScaleNote),
              ],
              if (_timer != null) ...[
                SizedBox(height: gap),
                QuizTimer(
                  key: ValueKey('timer-${c.index}'),
                  timer: _timer!,
                  onExpired: _onTimeout,
                  noteColor: col.ink,
                  note: (elapsed) => (l.proverbSpeedNote(bonus.points, bonus.within.inSeconds), elapsed < bonus.within),
                ),
              ],
              SizedBox(height: gap),
              KeyedSubtree(key: _boardKey, child: _board(c, task)),
              SizedBox(height: gap),
              _bank(c, task),
              SizedBox(height: gap),
              BButton(
                label: l.checkButton,
                onPressed: c.allFilled && c.phase == PlacementPhase.placing ? _check : null,
              ),
              SizedBox(height: gap),
              if (compact)
                Text(l.assembleInstructionCompact, style: t.captionTight, textAlign: TextAlign.center)
              else ...[
                Text(l.assembleInstruction, style: t.captionTight, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  l.expertNote,
                  style: t.captionTight.copyWith(color: col.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Места 2×2 (`P2/ArrangementSlot`): у дерева — ветви за местами, портрет и подпись,
  /// у шкалы — возраст, у пословицы — номер слова.
  Widget _board(PlacementRoundController c, PlacementTask task) {
    // Дерево генератора (нет assemble.json): места — узлы настоящего дерева.
    if (task.treeId != null && task.slotLabels.isEmpty) return _tree(c, task);
    final height = switch (widget.kind) {
      PlacementKind.buildTree => 88.0,
      PlacementKind.ageScale => 72.0,
      PlacementKind.proverb => 52.0,
    };
    Widget cell(int i) =>
        i < task.slots.length ? SizedBox(height: height, child: _slot(c, task, i)) : const SizedBox.shrink();
    final grid = Column(
      children: [
        for (var i = 0; i < task.slots.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: cell(i)),
              const SizedBox(width: 8),
              Expanded(child: cell(i + 1)),
            ],
          ),
        ],
      ],
    );
    return SceneSurface(
      art: WorldArt.scene(widget.game),
      wash: context.colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: widget.kind == PlacementKind.buildTree
            ? CustomPaint(painter: _BranchesPainter(context.colors.sky), child: grid)
            : grid,
      ),
    );
  }

  Widget _slot(PlacementRoundController c, PlacementTask task, int i) {
    final l = L10n.of(context);
    final slot = task.slots[i];
    final label = task.slotLabels[slot]?.of(_lang);
    final value = c.tileAt(slot);
    final pinned = c.pinned.contains(slot);
    // После проверки место показывает, верно ли оно занято.
    final verdict = c.phase == PlacementPhase.placing ? null : c.result[slot];
    final fx = _fx[slot];
    return DropTarget(
      id: slot,
      controller: _arena,
      semanticsLabel: [l.assembleSlot(i + 1, label ?? '${i + 1}'), ?value].join(' · '),
      builder: (context, hovered, armed) => GestureDetector(
        onTap: value != null && !pinned && _arena.selected.value == null ? () => c.clear(slot) : null,
        child: Fx(
          kind: fx?.$1 ?? FxKind.pop,
          trigger: fx?.$2,
          simple: _simple,
          playOnMount: false,
          child: _SlotBox(
            kind: widget.kind,
            number: i + 1,
            label: label,
            portrait: task.slotPortraits[slot],
            value: value,
            arriving: _incoming.contains(slot),
            state: verdict != null
                ? (verdict ? _SlotState.correct : _SlotState.wrong)
                : pinned
                ? _SlotState.locked
                : hovered
                ? _SlotState.target
                : value == null || _incoming.contains(slot)
                ? _SlotState.empty
                : _SlotState.filled,
          ),
        ),
      ),
    );
  }

  /// Банк плашек 2×2 (`P2/Tile`): поставленная остаётся на месте — sand и ✓,
  /// закреплённая подсказкой — successSoft.
  Widget _bank(PlacementRoundController c, PlacementTask task) {
    final locked = {for (final s in c.pinned) ?c.tileIndexAt(s)};
    Widget tile(int i) {
      if (i >= task.tiles.length) return const SizedBox.shrink();
      final text = task.tiles[i];
      final translation = task.tileTranslations[text];
      final used = c.isTileUsed(i);
      return SizedBox(
        height: 64,
        child: DragSource(
          id: '$i',
          controller: _arena,
          enabled: !used,
          semanticsLabel: [text, ?translation].join(' · '),
          child: ValueListenableBuilder<String?>(
            valueListenable: _arena.selected,
            builder: (context, sel, _) => _TileBox(
              text: text,
              translation: translation,
              state: locked.contains(i)
                  ? _TileState.locked
                  : used
                  ? _TileState.used
                  : sel == '$i'
                  ? _TileState.selected
                  : _TileState.idle,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < task.tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: tile(i)),
              const SizedBox(width: 4),
              Expanded(child: tile(i + 1)),
            ],
          ),
        ],
      ],
    );
  }

  /// После проверки (кадры 31/33/34 «correct», «wrong», «timeout»): символ задания — түндүк
  /// или животное шкалы — и карточка: верная сборка через « / », справка, очки или «Серия сброшена».
  Widget _feedback(PlacementRoundController c, L10n l) {
    final task = c.current;
    final total = c.lastAnswers.fold<int>(0, (s, a) => s + a.totalPoints);
    final speed = c.lastAnswers.fold<int>(0, (s, a) => s + a.speedBonus);
    final kind = c.lastTimedOut
        ? FeedbackKind.timeout
        : c.lastCorrect
        ? FeedbackKind.correct
        : FeedbackKind.wrong;
    final subject = widget.kind == PlacementKind.ageScale && task.speciesId != null
        ? ArtImage(ArtPaths.animal(task.speciesId!), width: 112, height: 96)
        : const LogoTunduk(size: 96);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                SizedBox(height: 96, child: Center(child: subject)),
                const Spacer(),
                const SizedBox(height: 16),
                FeedbackCard(
                  key: ValueKey('explanation-${c.index}'),
                  kind: kind,
                  answer: c.solutionText,
                  prominentAnswer: true,
                  explanation: task.explanation.of(_lang),
                  gainLine: total > 0
                      ? (speed > 0 ? l.gainPointsSpeed(total, speed) : l.gainPoints(total))
                      : l.streakReset,
                  gainPositive: total > 0,
                  buttonLabel: l.nextButton,
                  onNext: _next,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// «Собери дерево» без `assemble.json`: пустые места — прямо на дереве из контента.
  Widget _tree(PlacementRoundController c, PlacementTask task) {
    final tree = ref.read(contentProvider).trees[task.treeId];
    if (tree == null) return const SizedBox.shrink();
    final col = context.colors;
    final number = {for (final (i, s) in task.slots.indexed) s: '${i + 1}'};
    return BCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: TreeView(
        tree: tree,
        target: null,
        height: isCompact(context) ? 220 : 280,
        captions: {for (final s in task.slots) s: c.tileAt(s) ?? number[s]!},
        states: const {},
        wrapNode: (id, node) {
          if (!task.slots.contains(id)) return node;
          final pinned = c.pinned.contains(id);
          return DropTarget(
            id: id,
            controller: _arena,
            semanticsLabel: c.tileAt(id) ?? number[id],
            builder: (context, hovered, armed) => GestureDetector(
              onTap: c.tileAt(id) != null && !pinned && _arena.selected.value == null ? () => c.clear(id) : null,
              child: Container(
                constraints: const BoxConstraints(minWidth: BShape.minTap, minHeight: BShape.minTap),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: hovered ? col.skySoft : null,
                  border: Border.all(
                    color: hovered
                        ? col.sky
                        : pinned
                        ? col.success
                        : (c.tileAt(id) == null ? col.border : Colors.transparent),
                    width: 2,
                  ),
                ),
                child: node,
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _SlotState { empty, filled, target, locked, correct, wrong }

/// Место сборки (`P2/ArrangementSlot/{tree,timeline,proverb}/{empty,filled,locked}`).
class _SlotBox extends StatelessWidget {
  const _SlotBox({
    required this.kind,
    required this.number,
    required this.label,
    required this.portrait,
    required this.value,
    required this.state,
    this.arriving = false,
  });

  /// Плашка ещё летит к месту: слово проявится, когда она встанет.
  final bool arriving;

  final PlacementKind kind;
  final int number;
  final String? label;
  final String? portrait;
  final String? value;
  final _SlotState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final (bg, border) = switch (state) {
      _SlotState.empty => (c.sand, c.border),
      _SlotState.filled || _SlotState.target => (c.skySoft, c.sky),
      _SlotState.locked || _SlotState.correct => (c.successSoft, c.success),
      _SlotState.wrong => (c.errorSoft, c.error),
    };
    // Слово появляется ровно в момент приземления плашки — без затухания, иначе место на
    // кадр-другой выглядело бы пустым.
    final shown = Opacity(
      opacity: arriving ? 0 : 1,
      child: Text(
        kind == PlacementKind.proverb ? '$number. ${value ?? '…'}' : (value ?? '—'),
        style: t.button,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final Widget body = switch (kind) {
      PlacementKind.buildTree => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (portrait != null) ...[
                ClipOval(child: ArtImage(ArtPaths.relative(portrait!), width: 28, height: 28, fit: BoxFit.cover)),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label ?? '$number',
                  style: t.captionTight.copyWith(color: c.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          shown,
        ],
      ),
      PlacementKind.ageScale => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label ?? '$number', style: t.captionTight, textAlign: TextAlign.center, maxLines: 1),
          const SizedBox(height: 8),
          shown,
        ],
      ),
      PlacementKind.proverb => Center(child: shown),
    };
    return AnimatedContainer(
      duration: GameMotionScope.reduced(context) ? Duration.zero : BMotion.hint,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: body,
    );
  }
}

enum _TileState { idle, selected, used, locked }

/// Плашка банка (`P2/Tile/{idle,selected,locked}`; поставленная — sand и ✓ в углу).
class _TileBox extends StatelessWidget {
  const _TileBox({required this.text, required this.translation, required this.state});

  final String text;
  final String? translation;
  final _TileState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final (bg, border) = switch (state) {
      _TileState.idle => (c.white, c.border),
      _TileState.selected => (c.skySoft, c.sky),
      _TileState.used => (c.sand, c.border),
      _TileState.locked => (c.successSoft, c.success),
    };
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedContainer(
            duration: GameMotionScope.reduced(context) ? Duration.zero : BMotion.press,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(text, style: t.button, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (translation != null && translation!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    translation!,
                    style: t.captionTight.copyWith(color: c.muted),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (state == _TileState.used)
          Positioned(top: 2, right: 4, child: BIconView(BIcon.check, size: 16, color: c.ink)),
      ],
    );
  }
}

/// Плашка под пальцем (`P2/DragPreview`, 96×80, skySoft, непрозрачность 92 %).
class _DragPreview extends StatelessWidget {
  const _DragPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: 0.92,
      child: Container(
        width: 96,
        height: 80,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: c.skySoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.sky),
        ),
        child: Text(text, style: context.type.button, textAlign: TextAlign.center, maxLines: 2),
      ),
    );
  }
}

/// Полоса шкалы (кадр 33): животное 88×64 и «От младшего к старшему» на skySoft.
class _AnimalStrip extends StatelessWidget {
  const _AnimalStrip({required this.speciesId, required this.note});

  final String speciesId;
  final String note;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    decoration: BoxDecoration(color: context.colors.skySoft, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        ArtImage(ArtPaths.animal(speciesId), width: 88, height: 64),
        const SizedBox(width: 8),
        Expanded(
          child: Text(note, style: context.type.captionTight.copyWith(color: context.colors.muted)),
        ),
      ],
    ),
  );
}

/// Ветви дерева двух семей за местами (`P2/TreeBranches`): от середины верха к центру,
/// перемычки сверху и посередине, две стойки по четвертям ширины.
class _BranchesPainter extends CustomPainter {
  const _BranchesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final w = size.width;
    final h = size.height;
    final (left, right, mid) = (w / 4, w * 3 / 4, h / 2);
    canvas
      ..drawLine(Offset(left, 2), Offset(right, 2), p)
      ..drawLine(Offset(w / 2, 2), Offset(w / 2, mid), p)
      ..drawLine(Offset(left, mid), Offset(right, mid), p)
      ..drawLine(Offset(left, 2), Offset(left, h), p)
      ..drawLine(Offset(right, 2), Offset(right, h), p);
  }

  @override
  bool shouldRepaint(_BranchesPainter old) => old.color != color;
}
