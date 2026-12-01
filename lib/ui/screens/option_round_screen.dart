import 'dart:async';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../audio/sfx.dart';
import '../../games/drag/drag_kit.dart';
import '../../games/option_scenes.dart';
import '../../games/tuugandar/tree_view.dart';
import '../../juice/juice_layer.dart';
import '../../juice/juice_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/option_round.dart';
import '../glossary.dart';
import '../kit/controls.dart';
import '../kit/feedback.dart';
import '../kit/hud.dart';
import '../kit/game_visuals.dart';
import '../perf/preload.dart';
import '../theme/theme.dart';
import 'content_error_screen.dart';

/// Раунд игры с вариантами (кадры 15–18; P2: 30 «Обратный режим», 32 «Вырасти животное»,
/// 35 «Загадка по строчкам»). Сцена зависит от игры и режима; HUD, ответы 2×2, пояснение
/// и запись прогресса — общие. После ответа сцена сжимается, ответы скрываются, снизу —
/// карточка «Верно/Неверно» (макет).
class OptionRoundScreen extends ConsumerStatefulWidget {
  const OptionRoundScreen({
    super.key,
    required this.game,
    required this.level,
    this.mode,
    this.controller,
    this.spec = const RoundSpec(),
    this.timed,
  });

  final GameId game;
  final int level;

  /// Режим игры (меню 04); null — основной.
  final GameMode? mode;

  /// Готовый контроллер (тесты); иначе собирается из контента и хранилища.
  final OptionRoundController? controller;

  /// Обычный раунд или шаг задания дня / финала (возвращает итог через pop).
  final RoundSpec spec;

  /// Таймер «Чечен»: null — по игре; в финале выключен (D26).
  final bool? timed;

  @override
  ConsumerState<OptionRoundScreen> createState() => _OptionRoundScreenState();
}

class _OptionRoundScreenState extends ConsumerState<OptionRoundScreen> implements RoundDebug {
  @override
  Object? get debugController => _round;
  @override
  int debugBuilds = 0;

  OptionRoundController? _round;

  /// Деревья «Туугандар» глазами выбранной роли (с зеркальными вариантами, REQ-4.8-33).
  Map<String, FamilyTree>? _roleTrees;
  late GameMode _mode = widget.mode ?? GameMode.forGame(widget.game).first;
  bool _finishing = false;

  /// Короткое «нажато» перед раскрытием ответа (A-06), затем плитки показывают
  /// результат (краска, строчка, дрожь) и только потом выезжает пояснение.
  bool _holding = false;
  bool _showResult = false;
  int? _pressed;
  Timer? _holdTimer;
  Timer? _resultTimer;

  /// Обратный режим: выбранный человек до «Проверить» (кадр 30).
  String? _selectedNode;

  /// Таймер ответа — «Чечен» (ТЗ 4.3). Идёт по часам: сворачивание, смена языка и диалог
  /// выхода его не останавливают; если время вышло в фоне — одна ошибка по возвращении (D13).
  RoundTimer? _timer;

  bool get _timed => widget.timed ?? widget.game == GameId.chechen;
  bool get _grow => _mode == GameMode.herdGrow;
  bool get _find => _mode == GameMode.familyReverse;
  bool get _lines => _mode == GameMode.speechLines;
  ChechenMode? get _chechenMode => switch (_mode) {
    GameMode.speechMakal => ChechenMode.makal,
    GameMode.speechRiddle || GameMode.speechLines => ChechenMode.tabyshmak,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    if (_timed) _timer = RoundTimer(limit: ref.read(configProvider).chechenTimer, clock: clock.now);
    if (widget.controller != null) {
      _attach(widget.controller!);
    } else {
      _create();
    }
  }

  Future<void> _create({bool keepTimer = false}) async {
    final s = ref.read(servicesProvider);
    final OptionRoundController r;
    try {
      r = await _build(s);
    } on RoundUnavailable {
      // Пустой уровень (прямой переход по ссылке): экран «игра недоступна» вместо падения (ТЗ 4.4).
      if (!mounted) return;
      await showUnavailable(context, widget.game, replace: true);
      return;
    }
    if (mounted) _attach(r, keepTimer: keepTimer);
  }

  /// «Туугандар»: вопросы и деревья от лица роли, выбранной в меню игры (ТЗ 4.8). Заранее
  /// выбранные вопросы задания дня и финала остаются в раунде при любой роли.
  RoleView? _roleView(AppServices s) {
    if (widget.game != GameId.tuugandar) return null;
    return tuugandarQuestions(
      base: s.content.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList(),
      trees: s.content.trees,
      role: ref.read(settingsProvider).role,
      roundSize: s.config.roundSize,
      reverse: _find,
      keep: {...?widget.spec.fixedIds},
    );
  }

  Future<OptionRoundController> _build(AppServices s) {
    final rng = ref.read(roundRngProvider)();
    final mode = _chechenMode;
    final roles = _roleView(s);
    _roleTrees = roles?.trees;
    return OptionRoundController.create(
      game: widget.game,
      level: widget.level,
      config: s.config,
      content: s.content,
      store: s.store,
      levels: ref.read(progressProvider).levels,
      balance: ref.read(balanceProvider),
      onBalance: (b) => ref.read(balanceProvider.notifier).set(b),
      rng: rng,
      timed: _timed,
      spec: widget.spec,
      filter: mode == null ? null : (q) => q.mode == mode && (!_lines || q.byLines),
      source: roles != null
          ? roles.questions
          : _grow
          ? growRound(species: s.content.species, level: widget.level, rng: rng)
          : null,
      keepOrder: _grow,
      modeId: _mode.isDefault ? null : _mode.id,
    );
  }

  void _attach(OptionRoundController r, {bool keepTimer = false}) {
    if (!keepTimer) _timer?.restart();
    final old = _round;
    setState(() => _round = r);
    if (old != null && old != r) {
      old.removeListener(_onChange);
      old.dispose();
    }
    r.addListener(_onChange);
    r.saveFailed.addListener(_onSaveFailed);
    _preloadNext();
  }

  /// Картинка следующего задания — заранее (ТЗ 4.9).
  void _preloadNext() {
    final r = _round;
    if (r == null || r.isLast) return;
    preloadAll(ref, context, [r.tasks[r.index + 1].image]);
  }

  /// Смена подрежима «Чечен» до первого ответа и подсказки: новый набор, тот же отсчёт (D32).
  bool get _canSwitchMode {
    final r = _round;
    return r != null &&
        widget.controller == null &&
        widget.spec.fixedIds == null &&
        (_mode == GameMode.speechMakal || _mode == GameMode.speechRiddle) &&
        r.session.answeredCount == 0 &&
        r.session.hintsUsed == 0;
  }

  Future<void> _switchMode(ChechenMode m) async {
    if (!_canSwitchMode) return;
    setState(() => _mode = m == ChechenMode.makal ? GameMode.speechMakal : GameMode.speechRiddle);
    await _create(keepTimer: true);
  }

  void _onTimeout() {
    final r = _round;
    if (r == null || r.phase != RoundPhase.answering) return;
    final res = r.answer(null, elapsed: _timer!.limit);
    _timer!.pause();
    if (res != null) {
      playSfx(ref, Sfx.wrong);
      _tapAt = null;
      _celebrate(res);
    }
  }

  void _onSaveFailed() {
    if (!mounted || _round?.saveFailed.value != true) return;
    showBToast(context, L10n.of(context).saveFailed);
  }

  void _onChange() {
    final r = _round;
    if (r != null && _selectedNode != null && r.eliminated.any((i) => r.current.options[i] == _selectedNode)) {
      _selectedNode = null;
    }
    if (mounted) setState(() {});
  }

  /// Сколько плитки показывают результат до пояснения.
  static const _resultHold = Duration(milliseconds: 820);

  @override
  void dispose() {
    _holdTimer?.cancel();
    _resultTimer?.cancel();
    _round?.removeListener(_onChange);
    _round?.dispose();
    super.dispose();
  }

  bool get _simple => ref.read(settingsProvider).simpleGraphics || MediaQuery.disableAnimationsOf(context);

  /// Дерево вопроса: зеркальное для роли, если оно есть, иначе из справочника.
  FamilyTree? _treeOf(OptionQuestion q, ContentBundle content) => _roleTrees?[q.treeId] ?? content.trees[q.treeId];

  /// Откуда выбран ответ (центр плитки или человека на дереве) — там появятся искры и «+N».
  Offset? _tapAt;

  /// Узлы дерева в обратном режиме — чтобы искры шли от выбранного человека.
  final Map<String, GlobalKey> _nodeKeys = {};

  /// Пульт эффектов экрана (слой Flame вокруг раунда).
  JuiceController? get _juice =>
      _layerKey.currentContext == null ? null : JuiceLayer.maybeOf(_layerKey.currentContext!);
  final _layerKey = GlobalKey(debugLabel: 'option-header');

  /// Отклик на оценённый ответ: верно — искры, кольцо и «+N» к балансу; неверно — мягкая
  /// вспышка. Только представление: ответ уже засчитан.
  void _celebrate(AnswerResult res) {
    final juice = _juice;
    final at = _tapAt ?? JuiceController.centerOfContext(context);
    _tapAt = null;
    if (juice == null || at == null) return;
    if (res.correct) {
      juice.correct(at, streak: res.streakAfter, points: res.totalPoints);
    } else {
      juice.wrong(at);
    }
  }

  void _answer(int optionIndex) {
    final r = _round;
    if (r == null || r.phase != RoundPhase.answering || _holding) return;
    final res = r.answer(optionIndex, elapsed: _timer?.elapsed);
    if (res == null) return;
    // Пояснение открыто — следующий вопрос ещё не начат, время не идёт.
    _timer?.pause();
    _selectedNode = null;
    // Число баланса побежит, когда до него долетит «+N».
    if (res.correct) _juice?.holdScore();
    if (_simple) {
      _celebrate(res);
    } else {
      setState(() {
        _holding = true;
        _showResult = false;
        _pressed = optionIndex;
      });
      _holdTimer?.cancel();
      _resultTimer?.cancel();
      _resultTimer = Timer(BMotion.reveal, () {
        if (!mounted) return;
        setState(() => _showResult = true);
        // Плитка окрасилась — в этот же момент отклик.
        _celebrate(res);
      });
      _holdTimer = Timer(BMotion.reveal + _resultHold, () {
        if (mounted) {
          setState(() {
            _holding = false;
            _showResult = false;
          });
        }
      });
    }
    playSfx(ref, res.correct ? Sfx.correct : Sfx.wrong);
  }

  Future<void> _hint() async {
    final r = _round;
    if (r == null || !r.hintCheck.available) return;
    playSfx(ref, Sfx.hint);
    await r.useHint();
  }

  Future<void> _next() async {
    final r = _round!;
    final step = await r.next();
    if (step == NextStep.advanced) {
      _timer?.restart();
      _pressed = null;
      // Быстрое «Дальше» до конца подсветки нажатия: новый вопрос сразу принимает ответ.
      _holdTimer?.cancel();
      _resultTimer?.cancel();
      _holding = false;
      _showResult = false;
      if (mounted) setState(() {});
      _preloadNext();
      return;
    }
    // Двойной тап по «Дальше» не должен завершать раунд досрочно.
    if (step == NextStep.ignored || _finishing) return;
    _finishing = true;
    final summary = await r.finish(yurtBefore: ref.read(progressProvider).yurt);
    await ref.read(progressProvider.notifier).reload();
    if (widget.spec.isStep) {
      if (mounted) Navigator.of(context).pop(summary);
      return;
    }
    if (summary.levelBonus > 0 || summary.newParts.isNotEmpty) playSfx(ref, Sfx.award);
    if (mounted) context.pushReplacement('/results', extra: summary);
  }

  Future<void> _exit() async {
    final r = _round;
    if (r == null || r.session.answeredCount == 0) {
      Navigator.of(context).pop();
      return;
    }
    final l = L10n.of(context);
    // Диалог таймер не останавливает (D13).
    final stay = await showBDialog(
      context,
      title: l.exitRoundTitle,
      body: l.exitRoundBody,
      primary: l.stay,
      secondary: l.exitRound,
    );
    if (stay != false) return;
    await r.flush();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    debugBuilds++;
    final r = _round;
    final c = context.colors;
    if (r == null) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: c.brand)),
      );
    }
    final l = L10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final config = ref.watch(configProvider);
    final content = ref.watch(contentProvider);
    final q = r.current;
    final compact = isCompact(context);
    final revealed = r.phase != RoundPhase.answering && !_holding;
    final simple =
        ref.watch(settingsProvider.select((s) => s.simpleGraphics)) || MediaQuery.disableAnimationsOf(context);
    final res = r.lastResult;
    final repeat = r.repeatIds.contains(q.id);
    final hint = r.hintCheck;
    final hintState = hintChipState(hint);
    final subtitle = [l.levelN(widget.level), if (_mode.shortTitle(l).isNotEmpty) _mode.shortTitle(l)].join(' · ');
    final frame = widget.spec.frame;
    final heading = roundHeading(l, frame, game: widget.game, level: widget.level, subtitle: subtitle);

    String reasonLine() {
      if (r.eliminated.isNotEmpty) return l.hintReasonOption;
      return switch (hintState) {
        HintChipState.low => '${l.hint}: ${l.hintReasonLow(hint.price)}',
        HintChipState.limit => l.hintReasonLimit(config.hintsPerRound),
        _ when repeat => l.repeatProgress(0, config.mistakesRemoveAfterCorrectStreak),
        _ when _find => l.findHint,
        _ when _lines => l.riddleLinesNote(config.chechenTimer.inSeconds ~/ (q.lines?.length ?? 3)),
        _ => l.chooseAnswer,
      };
    }

    AnswerState stateOf(int option) {
      if (r.eliminated.contains(option)) return AnswerState.eliminated;
      if (r.phase == RoundPhase.answering) return AnswerState.normal;
      final given = r.givenAt(r.index);
      if (_holding && !_showResult) return option == _pressed ? AnswerState.pressed : AnswerState.normal;
      if (option == q.correct) return AnswerState.correct;
      if (option == given) return AnswerState.wrong;
      return AnswerState.disabled;
    }

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(BShape.gutter, 8, BShape.gutter, 0),
      child: Column(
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
            accent: c.game(widget.game),
            progressLabel: frame != null
                ? l.progressCount(frame.index + 1, frame.total)
                : repeat
                ? l.progressRepeat(r.index + 1, r.tasks.length)
                : l.progressCount(r.index + 1, r.tasks.length),
            progress: frame != null ? (frame.index + 1) / frame.total : (r.index + 1) / r.tasks.length,
            streak: r.session.streak,
            multiplier: r.session.multiplier,
            hintState: hintState,
            hintPrice: hint.price,
            hintsUsed: r.session.hintsUsed,
            hintsPerRound: config.hintsPerRound,
            onHint: _hint,
            simple: simple,
            tierUp:
                res != null &&
                r.session.rules.multiplierFor(res.streakAfter) != r.session.rules.multiplierFor(res.streakBefore),
          ),
          if (_chechenMode != null && !_lines && widget.spec.fixedIds == null) ...[
            const SizedBox(height: 8),
            ChechenModeToggle(mode: _chechenMode!, onChanged: _canSwitchMode ? _switchMode : null),
          ],
          if (_timer != null) ...[
            const SizedBox(height: 8),
            QuizTimer(
              key: ValueKey('timer-${r.index}'),
              timer: _timer!,
              onExpired: _onTimeout,
              note: (elapsed) {
                if (q.byLines && _lines) {
                  final shown = riddleLinesShown(elapsed: elapsed, limit: _timer!.limit, lines: q.lines!.length);
                  return (l.pointsShort(riddleLinePoints(config.chechenRiddleLines, shown)), true);
                }
                final bonus = config.chechenSpeedBonus;
                final open = elapsed < bonus.within;
                return (open ? l.speedBonusOpen(bonus.points) : l.speedBonusClosed(bonus.points), open);
              },
            ),
          ],
        ],
      ),
    );

    final scene = _scene(q, small: compact || revealed, revealed: revealed, simple: simple);
    final prompt = _promptFor(q);

    // Содержимое войлочного листа строится в светлой теме — свои цвета и стили.
    Widget sheet(BuildContext context) {
      final c = context.colors;
      final t = context.type;
      final question = prompt == null
          // Сцена «Чечен» сама содержит текст; ключ с id — для тестов.
          ? SizedBox.shrink(key: ValueKey('question-${q.id}'))
          : GameEntrance(
              key: ValueKey('question-${q.id}'),
              trigger: q.id,
              child: Column(
                children: [
                  Text(
                    prompt.ky,
                    textAlign: TextAlign.center,
                    style: compact ? t.question.copyWith(fontSize: 18, height: 24 / 18) : t.question,
                  ),
                  if (!(compact && revealed)) ...[
                    const SizedBox(height: 4),
                    Text(
                      prompt.ru,
                      textAlign: TextAlign.center,
                      style: (compact ? t.caption : t.secondary).copyWith(color: c.muted),
                    ),
                  ],
                ],
              ),
            );

      final answers = _find
          ? BButton(
              label: l.checkButton,
              onPressed: _selectedNode == null || r.eliminated.any((i) => q.options[i] == _selectedNode)
                  ? null
                  : () {
                      final key = _nodeKeys[_selectedNode];
                      _tapAt = key == null ? null : JuiceController.centerOf(key);
                      _tapNode(q, _treeOf(q, content)!, _selectedNode!);
                    },
            )
          : AnswerGrid(
              children: [
                for (final option in r.displayOrder)
                  AnswerTile(
                    key: ValueKey('option-${r.index}-$option'),
                    term: q.options[option],
                    number: r.displayOrder.indexOf(option) + 1,
                    accent: c.game(widget.game),
                    translation: translationOf(content, q.options[option], lang),
                    state: stateOf(option),
                    compact: compact || _grow || _lines,
                    simple: simple,
                    onTapAt: (at) => _tapAt = at,
                    onTap: () => _answer(option),
                  ),
              ],
            );

      final feedback = res == null
          ? null
          : FeedbackCard(
              key: ValueKey('explanation-${r.index}'),
              bare: true,
              kind: res.timedOut ? FeedbackKind.timeout : (res.correct ? FeedbackKind.correct : FeedbackKind.wrong),
              answer: l.correctAnswer(q.correctLabel),
              answerTranslation: translationOf(content, q.correctLabel, lang),
              explanation: q.explanation.of(lang),
              gainLine: _gainLine(l, res),
              gainPositive: res.correct,
              buttonLabel: l.nextButton,
              onNext: _next,
            );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!revealed) ...[
            question,
            if (prompt != null) const SizedBox(height: 14),
            // «+N» вылетает из выбранной плитки и летит к балансу — слой эффектов (_celebrate).
            answers,
            const SizedBox(height: 10),
            HintReasonLine(reasonLine(), strong: r.eliminated.isNotEmpty),
          ] else
            ?feedback,
        ],
      );
    }

    final bottom = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        // Слой эффектов Flame — поверх всего экрана: «+N» летит от плитки к балансу в шапке.
        body: JuiceLayer(
          reduced: simple,
          haptics: ref.watch(settingsProvider.select((s) => s.haptics)),
          onCue: juiceSounds(ref),
          child: GameBackdrop(
            game: widget.game,
            simple: simple,
            trigger: q.id,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  KeyedSubtree(key: _layerKey, child: header),
                  Expanded(
                    // Лист прижат к низу, сцена — по центру свободного места над ним; если
                    // всё не помещается (360×640, крупный шрифт) — экран прокручивается.
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox.shrink(),
                              // Сцена: герой задания стоит прямо в кадре мира.
                              Padding(
                                padding: const EdgeInsets.fromLTRB(BShape.gutter, 10, BShape.gutter, 18),
                                child: Center(
                                  child: GameEntrance(
                                    trigger: q.id,
                                    child: simple
                                        ? scene
                                        : AnimatedSize(
                                            duration: BMotion.sheet,
                                            curve: BMotion.emphasized,
                                            alignment: Alignment.bottomCenter,
                                            child: scene,
                                          ),
                                  ),
                                ),
                              ),
                              GameSheet(
                                padding: EdgeInsets.fromLTRB(BShape.gutter, 22, BShape.gutter, 14 + bottom),
                                child: Builder(
                                  builder: (context) => simple
                                      ? sheet(context)
                                      : AnimatedSize(
                                          duration: BMotion.sheet,
                                          curve: BMotion.emphasized,
                                          alignment: Alignment.topCenter,
                                          child: sheet(context),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _gainLine(L10n l, AnswerResult res) {
    if (!res.correct) return l.streakReset;
    return [l.gainAnswer(res.basePoints), if (res.speedBonus > 0) l.gainSpeed(res.speedBonus)].join(' · ');
  }

  /// Вопрос на двух языках (кыргызский крупно, русский ниже — как в макете). У производных
  /// вопросов (обратный режим) фраза — из l10n; «Чечен» — текст в карточке.
  Bilingual? _promptFor(OptionQuestion q) {
    if (widget.game == GameId.chechen) return null;
    final ky = lookupL10n(const Locale('ky'));
    final ru = lookupL10n(const Locale('ru'));
    if (_find) return Bilingual(ky.findPrompt(q.correctLabel), ru.findPrompt(q.correctLabel));
    if (widget.game == GameId.malchy) return Bilingual(ky.malchyQuestion, ru.malchyQuestion);
    return q.prompt;
  }

  /// Ответ в обратном режиме. Узел вне вариантов — либо «Сен» (не ответ), либо человек с тем же
  /// термином, что и цель (`reverseQuestions` исключает таких из вариантов): он тоже верный.
  void _tapNode(OptionQuestion q, FamilyTree tree, String id) {
    final i = q.options.indexOf(id);
    if (i >= 0) return _answer(i);
    if (tree.node(id)?.isMe ?? true) return;
    _answer(q.correct);
  }

  /// Обратный режим: выбран, убран подсказкой, верно, неверно, верный после ошибки.
  Map<String, NodeState> _nodeStates(OptionQuestion q) {
    final r = _round!;
    final out = <String, NodeState>{for (final i in r.eliminated) q.options[i]: NodeState.eliminated};
    if (r.phase == RoundPhase.answering) {
      if (_selectedNode != null && out[_selectedNode] != NodeState.eliminated) out[_selectedNode!] = NodeState.selected;
      return out;
    }
    final given = r.givenAt(r.index);
    if (given != null && given != q.correct) out[q.options[given]] = NodeState.wrong;
    out[q.options[q.correct]] = given == q.correct ? NodeState.correct : NodeState.revealedCorrect;
    return out;
  }

  Widget _scene(OptionQuestion q, {required bool small, required bool revealed, required bool simple}) {
    final l = L10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final content = ref.read(contentProvider);
    switch (widget.game) {
      case GameId.tuugandar:
        final tree = _treeOf(q, content);
        if (tree == null) return const SizedBox.shrink();
        final me = tree.nodes.where((n) => n.isMe).firstOrNull;
        final r = _round!;
        final res = r.lastResult;
        // Путь родства — как только плитки показали результат (или сразу, без анимаций).
        final showPath = res != null && !(_holding && !_showResult);
        final answerId = _find ? q.options[q.correct] : q.target;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_find && me != null && !small)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xF2FFFFFF), borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    me.sex == Sex.male ? l.roleMale : l.roleFemale,
                    style: context.type.captionTight.copyWith(color: const Color(0xFF000000)),
                  ),
                ),
              ),
            TreeView(
              tree: tree,
              target: _find ? null : q.target,
              // В обратном режиме узлы — кнопки: узел ≥ 48 (ТЗ 4.7).
              height: isCompact(context) ? 212 : 268,
              compact: isCompact(context),
              states: _find ? _nodeStates(q) : const {},
              reveal: showPath && answerId != null
                  ? TreeReveal(to: answerId, correct: res.correct, term: _find ? null : q.correctLabel)
                  : null,
              onTapNode: _find && r.phase == RoundPhase.answering
                  ? (id) {
                      if (!r.eliminated.any((i) => q.options[i] == id)) setState(() => _selectedNode = id);
                    }
                  : null,
              // Метки узлов — только пока выбирают (то же условие, что у касаний: раскладка
              // дерева не меняется).
              wrapNode: _find && r.phase == RoundPhase.answering
                  ? (id, node) => KeyedSubtree(key: _nodeKeys.putIfAbsent(id, GlobalKey.new), child: node)
                  : null,
            ),
          ],
        );
      case GameId.malchy:
        final sp = content.species[q.species];
        if (sp == null) return const SizedBox.shrink();
        if (growStage(q) case final stage?) {
          return GrowCard(
            speciesId: sp.id,
            age: q.age?.of(lang) ?? '',
            stage: stage,
            stages: sp.stages.length,
            simple: simple,
            compact: small,
          );
        }
        final age = q.age;
        return AnimalCard(
          speciesId: sp.id,
          title: '${sp.name.ky} · ${sp.name.ru.toLowerCase()}',
          age: age == null ? '' : '${age.ky} · ${age.ru}',
          small: small,
        );
      case GameId.chechen:
        if (q.byLines && _timer != null && _lines) {
          final cfg = ref.read(configProvider).chechenRiddleLines;
          return RiddleLinesView(
            lines: q.linesOf(Localizations.localeOf(context).languageCode)!,
            timer: _timer!,
            revealed: revealed,
            rewards: [for (var i = 1; i <= q.lines!.length; i++) riddleLinePoints(cfg, i)],
          );
        }
        return ProverbCard(
          text: q.prompt.ky,
          translation: q.prompt.ru,
          answer: q.correctOption,
          revealed: revealed,
          compact: small,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
