import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../audio/sfx.dart';
import '../../games/dastorkon/dastorkon_screen.dart';
import '../../games/jylkychy/jylkychy_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/round_recorder.dart';
import '../kit/controls.dart';
import '../kit/icons.dart';
import '../kit/vector_art.dart';
import '../theme/theme.dart';
import 'option_round_screen.dart';

enum MixedKind { daily, exam }

/// Шаг смешанного раунда: игра, уровень и задание.
class MixedStep {
  const MixedStep(this.game, this.level, this.taskId, this.mode);

  final GameId game;
  final int level;
  final String taskId;
  final ChechenMode? mode;
}

/// Задание дня (кадр 12) и финальное испытание (кадр 13): экран старта, шаги — экраны игр
/// с заголовком «Бүгүн» / «Финал» и прогрессом серии, итог с начислениями и ошибками.
/// Повтор задания дня — тренировка без очков; +25 — один раз в день за 5/5 (D24, D25).
class MixedRunScreen extends ConsumerStatefulWidget {
  const MixedRunScreen({super.key, required this.kind});

  final MixedKind kind;

  @override
  ConsumerState<MixedRunScreen> createState() => _MixedRunScreenState();
}

enum _Phase { loading, landing, result, unavailable }

class _MixedRunScreenState extends ConsumerState<MixedRunScreen> {
  // День фиксируется при открытии: начатое в 23:59 засчитывается за этот день (A-37).
  late final String _day = dayKey(clock.now());
  List<MixedStep> _steps = const [];
  final List<RoundSummary> _results = [];
  _Phase _phase = _Phase.loading;
  DailyState _daily = const DailyState();
  DailyCompletion? _completion;
  bool _practice = false;
  bool _locked = false;
  bool _passed = false;
  Set<YurtPart> _newParts = const {};
  int _balance = 0;

  bool get _isDaily => widget.kind == MixedKind.daily;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  /// Шаг серии — одно оцениваемое задание: вопрос, одна лошадь, один устукан; у «Чечен» —
  /// пословица (как в банке макета для дня и финала).
  static bool _single(TaskRecord t) => switch (t) {
    OptionQuestion(:final mode) => mode == null || mode == ChechenMode.makal,
    DastorkonTask(:final isWholeDish) => !isWholeDish,
    _ => true,
  };

  Future<void> _prepare() async {
    final s = ref.read(servicesProvider);
    final content = s.content;
    final progress = ref.read(progressProvider);
    MixedStep step(TaskRecord t) => MixedStep(t.game, t.level, t.id, t is OptionQuestion ? t.mode : null);
    final byId = {
      for (final g in content.games.values)
        for (final t in g.tasks) t.id: t,
    };
    List<String> pool(GameId g, int level) => [
      for (final t in content.games[g]?.forLevel(level) ?? const <TaskRecord>[])
        if (_single(t)) t.id,
    ];

    if (_isDaily) {
      _daily = await s.store.loadDaily();
      _practice = _daily.doneOn(_day);
      // Максимальный открытый уровень каждой доступной игры (ТЗ 4.8).
      final sel = dailySelection(
        day: _day,
        pools: {
          for (final g in content.games.keys) g: pool(g, progress.state.maxUnlockedLevel(g, s.config.levelCount)),
        },
      );
      _steps = [
        for (final g in GameId.values)
          if (sel[g] != null) step(byId[sel[g]!]!),
      ];
    } else {
      _locked = !examUnlocked(s.config, progress.yurt);
      final sel = examSelection(
        config: s.config,
        pools: {for (final g in GameId.values) g: pool(g, s.config.examLevel)},
        rng: ref.read(roundRngProvider)(),
      );
      _steps = sel == null
          ? const []
          : [
              for (final g in GameId.values)
                for (final id in sel[g]!) step(byId[id]!),
            ];
    }
    if (!mounted) return;
    setState(() => _phase = _steps.isEmpty && !_locked ? _Phase.unavailable : _Phase.landing);
  }

  Widget _screenFor(MixedStep st, int index) {
    final spec = RoundSpec.step(
      [st.taskId],
      // В испытании подсказки недоступны (ТЗ 4.8).
      hints: _isDaily,
      frame: StepFrame(exam: !_isDaily, index: index, total: _steps.length, practice: _isDaily && _practice),
    );
    return switch (st.game) {
      GameId.jylkychy => JylkychyScreen(level: st.level, spec: spec),
      GameId.dastorkon => DastorkonScreen(level: st.level, spec: spec),
      _ => OptionRoundScreen(
        game: st.game,
        level: st.level,
        mode: st.mode == ChechenMode.tabyshmak ? GameMode.speechRiddle : null,
        spec: spec,
        // Финал — без таймера «Чечен» (D26).
        timed: _isDaily ? null : false,
      ),
    };
  }

  Future<void> _run() async {
    while (_results.length < _steps.length) {
      final i = _results.length;
      final summary = await Navigator.of(
        context,
      ).push<RoundSummary>(MaterialPageRoute(builder: (_) => _screenFor(_steps[i], i)));
      if (!mounted) return;
      // Вышли из шага — пройденные шаги сохраняются, «Продолжить» ведёт дальше.
      if (summary == null) return setState(() {});
      setState(() => _results.add(summary));
    }
    await _finish();
  }

  /// «Ещё раз»: задание дня — тот же набор как тренировка, финал — новый набор заданий.
  Future<void> _again() async {
    _results.clear();
    _completion = null;
    _newParts = const {};
    if (_isDaily) {
      setState(() => _practice = true);
    } else {
      await _prepare();
      if (_steps.isEmpty) return;
    }
    await _run();
  }

  int get _correct => _results.fold(0, (s, r) => s + r.outcome.correct);
  int get _total => _results.fold(0, (s, r) => s + r.outcome.evaluations);

  /// Шагов испытания без ошибок (шаг верен, если верны все его оценки).
  int get _correctSteps => _results.where((r) => r.outcome.correct == r.outcome.evaluations).length;

  Future<void> _finish() async {
    final s = ref.read(servicesProvider);
    if (_isDaily) {
      final done = completeDaily(config: s.config, state: _daily, day: _day, correct: _correct, total: _total);
      _balance = await s.store.completeDaily(day: _day, completion: done);
      ref.read(balanceProvider.notifier).set(_balance);
      _completion = done;
      _daily = done.state;
      ref.read(dailyProvider.notifier).set(done.state);
      if (done.total > 0) playSfx(ref, Sfx.award);
    } else {
      _passed = examPassed(s.config, _correctSteps);
      final yurt = ref.read(progressProvider).yurt;
      _newParts = _passed && !yurt.contains(s.config.yurtFinalPart) ? {s.config.yurtFinalPart} : const {};
      await s.store.recordExam(correct: _correctSteps, passed: _passed, newParts: _newParts);
      await ref.read(progressProvider.notifier).reload();
      _balance = ref.read(balanceProvider);
      if (_passed) playSfx(ref, Sfx.award);
    }
    if (mounted) setState(() => _phase = _Phase.result);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final title = _isDaily ? l.dailyTitle : l.examTitle;
    final (body, buttons) = switch (_phase) {
      _Phase.loading => (const SizedBox.shrink(), const <Widget>[]),
      _Phase.unavailable => (
        _Notice(text: _isDaily ? l.levelNoContent : l.examNoContent),
        [BButton.secondary(label: l.toHome, onPressed: () => context.go('/home'))],
      ),
      _Phase.landing => _isDaily ? _dailyLanding(l) : _examLanding(l),
      _Phase.result => _result(l),
    };
    final result = _phase == _Phase.result;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 8, BShape.gutter, BShape.gutter),
                children: [
                  // Итог — без «назад» (кадры «passed»/«failed»): дальше только кнопками.
                  if (result)
                    Semantics(header: true, child: Text(title, style: context.type.heading))
                  else
                    ScreenHeader(title: title, onBack: () => context.pop()),
                  const SizedBox(height: 16),
                  body,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(height: 8), b],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _startLabel => L10n.of(context).continueRun;

  /// Кадр 12 «start» / «done» / «reward».
  (Widget, List<Widget>) _dailyLanding(L10n l) {
    final c = context.colors;
    final config = ref.read(configProvider);
    final n = _steps.length;
    final yesterday = dayKey(DateTime.parse(_day).subtract(const Duration(days: 1)));
    final alive = _daily.lastDay == _day || _daily.lastDay == yesterday;
    final notes = _practice
        ? [l.dailyPracticeRule, _daily.rewardedOn(_day) ? l.dailyRewardTaken : l.dailyRewardHint(n)]
        : [l.dailyLocalDate(_day), l.dailyFirstRound];
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LandingCard(
          icon: const SunCoin(size: 88),
          title: _practice ? l.dailyDoneToday : l.dailyTitle,
          subtitle: l.dailyGamesOne(n),
        ),
        const SizedBox(height: 16),
        _InfoCard(
          color: c.goldSoft,
          title: l.dailyStreakDays(alive ? _daily.streakDays : 0),
          lines: [l.dailyRewardRule(n, config.dailyReward), ...notes],
        ),
        const SizedBox(height: 16),
        Text(l.expertNote, style: context.type.captionTight.copyWith(color: c.muted)),
      ],
    );
    final start = _results.isNotEmpty ? _startLabel : (_practice ? l.repeatButton : l.start);
    return (
      body,
      [
        BButton(label: start, onPressed: _steps.isEmpty ? null : _run),
        BButton.secondary(label: l.toHome, onPressed: () => context.go('/home')),
      ],
    );
  }

  /// Кадр 13 «locked» / «open».
  (Widget, List<Widget>) _examLanding(L10n l) {
    final c = context.colors;
    final config = ref.read(configProvider);
    final n = examQuestionCount(config);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LandingCard(
          icon: const LogoTunduk(size: 96),
          title: l.examTitle,
          subtitle: l.examLanding(n, config.examLevel),
        ),
        const SizedBox(height: 16),
        _locked
            ? _InfoCard(
                color: c.sand,
                title: l.examLockedTitle(config.yurtParts.length),
                body: l.examLockedBody(GameId.values.length, config.levelCount),
                lines: [l.yurtNoteFinal],
              )
            : _InfoCard(
                color: c.goldSoft,
                title: l.examOpenTitle,
                body: l.examOpenThreshold(config.examPassCorrect, n),
                lines: [l.yurtNoteFinal],
              ),
        const SizedBox(height: 16),
        Text(l.expertNote, style: context.type.captionTight.copyWith(color: c.muted)),
      ],
    );
    return (
      body,
      [
        BButton(
          label: _results.isNotEmpty ? _startLabel : l.examStart,
          onPressed: _locked || _steps.isEmpty ? null : _run,
        ),
        BButton.secondary(label: l.toHome, onPressed: () => context.go('/home')),
      ],
    );
  }

  /// Кадры 12/13 «passed» / «failed»: итог, начисления, серия дней или новая часть, ошибки.
  (Widget, List<Widget>) _result(L10n l) {
    final c = context.colors;
    final t = context.type;
    final config = ref.read(configProvider);
    final ok = _isDaily ? _total > 0 && _correct == _total : _passed;
    final (score, total, need) = _isDaily
        ? (_correct, _total, _total)
        : (_correctSteps, _steps.length, config.examPassCorrect);
    final answers = _results.fold<int>(0, (s, r) => s + r.outcome.answerPoints);
    final hints = _results.fold<int>(0, (s, r) => s + r.hintsSpent);
    final bonus = _completion?.total ?? 0;
    final mistakes = [for (final r in _results) ...r.mistakes.map((m) => m.correct)];
    final streak = _daily.streakDays;
    final newPart = _newParts.firstOrNull;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ok ? c.successSoft : c.errorSoft,
            borderRadius: BorderRadius.circular(BShape.rCard),
          ),
          child: Column(
            children: [
              BIconView(ok ? BIcon.cup : BIcon.repeat, size: 64, color: c.ink),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  _isDaily ? l.dailyDoneToday : (ok ? l.examPassedTitle : l.examFailedTitle),
                  style: t.heading,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              Text(l.scoreThreshold(score, total, need), style: t.section, textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(BShape.rGameCard)),
          child: Column(
            children: [
              _PointsRow(label: l.rowAnswers, value: '+$answers'),
              _PointsRow(label: l.rowBonus, value: '+$bonus'),
              _PointsRow(label: l.rowHints, value: '−$hints'),
              _PointsRow(label: l.rowBalance, value: '$_balance', last: true),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_isDaily)
          Text(
            _practice && _completion?.firstToday != true ? l.dailyStreakPractice(streak) : l.dailyStreakSaved(streak),
            style: t.captionTight.copyWith(color: c.muted),
          )
        else if (newPart != null)
          Text(l.newPartLine(l.partTunduk), style: t.section),
        if (_isDaily || newPart != null) const SizedBox(height: 16),
        _InfoCard(
          color: c.white,
          bordered: true,
          title: l.mistakesCard,
          body: mistakes.isEmpty ? l.noMistakesShort : mistakes.take(3).join('\n'),
          lines: [mistakes.isEmpty ? l.noMistakesPraise : l.mistakesReturn],
        ),
      ],
    );
    return (
      body,
      [
        if (newPart != null) BButton(label: l.seeReward, onPressed: () => context.push('/reward/${newPart.id}')),
        BButton.secondary(label: l.playAgain, onPressed: _again),
        BButton.secondary(label: l.toHome, onPressed: () => context.go('/home')),
      ],
    );
  }
}

/// Карточка экрана старта (`P2/Landing`): символ, заголовок, подпись.
class _LandingCard extends StatelessWidget {
  const _LandingCard({required this.icon, required this.title, required this.subtitle});

  final Widget icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return BCard(
      radius: BShape.rCard,
      child: Column(
        children: [
          SizedBox(height: 96, child: Center(child: icon)),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(title, style: t.heading, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 12),
          Text(subtitle, style: t.body, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Цветная карточка (`P2/DayStreak`, условие финала, ошибки): заголовок, текст и подписи.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.color, required this.title, this.body, this.lines = const [], this.bordered = false});

  final Color color;
  final String title;
  final String? body;
  final List<String> lines;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(BShape.rGameCard),
        border: bordered ? Border.all(color: c.border) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: t.section),
          if (body != null) ...[const SizedBox(height: 8), Text(body!, style: t.body)],
          for (final line in lines) ...[
            const SizedBox(height: 8),
            Text(line, style: t.captionTight.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }
}

/// Строка начислений итога: подпись слева, сумма справа.
class _PointsRow extends StatelessWidget {
  const _PointsRow({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 8),
      child: SizedBox(
        height: 24,
        child: Row(
          children: [
            Expanded(child: Text(label, style: t.captionTight)),
            const SizedBox(width: 24),
            Text(value, style: t.button),
          ],
        ),
      ),
    );
  }
}

/// Сообщение без действия (нет заданий).
class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => BCard(
    child: Text(text, style: context.type.body, textAlign: TextAlign.center),
  );
}
