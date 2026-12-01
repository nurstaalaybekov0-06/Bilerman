import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../juice/juice_layer.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../state/option_round.dart';
import '../kit/controls.dart';
import '../kit/game_visuals.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';

/// Итоги раунда (кадр 05): пройден / не пройден / пройден повторно (бонус уже был),
/// начисления отдельными строками (бонус уровня и +20 за блюдо не умножаются), ошибки.
/// Пройденный уровень празднуется: конфетти цветов флага, строки начислений появляются
/// по одной, числа досчитывают. Непройденный — спокойно, без «наказания».
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key, required this.summary});

  final RoundSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final o = summary.outcome;
    final config = ref.watch(configProvider);
    final mode = GameMode.parse(summary.game, summary.modeId);
    final passed = o.passed;
    final repeat = passed && summary.levelBonus == 0;
    final dish = mode == GameMode.tableDish || mode == GameMode.tableGuest;
    final status = !passed
        ? (l.needCorrect(o.requiredCorrect), c.error)
        : repeat
        ? (l.bonusAlreadyTaken, c.muted)
        : summary.level < config.levelCount
        ? (l.nextLevelOpened, c.success)
        : (l.rewardAllLevels, c.success);
    final answers = o.answerPoints;
    final mistakes = {for (final m in summary.mistakes) m.correct}.toList();
    final settings = ref.watch(settingsProvider);
    final simple = settings.simpleGraphics;
    // Строки начислений выходят по одной: сначала ответы, в конце — баланс.
    var line = 0;
    Widget row(_Row r) => GameEntrance(
      delay: Duration(milliseconds: 160 + 110 * line++),
      child: r,
    );

    void next() {
      final part = summary.newParts.firstOrNull;
      if (part != null) {
        context.pushReplacement('/reward/${part.id}');
      } else {
        context.pop();
      }
    }

    return Scaffold(
      body: JuiceLayer(
        reduced: simple,
        haptics: settings.haptics,
        child: GameMotionScope(
          simple: simple,
          child: SafeArea(
            child: Column(
              children: [
                if (passed) const JuiceCelebration(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                    children: [
                      ScreenHeader(title: l.resultsTitle, onBack: () => context.pop()),
                      const SizedBox(height: 28),
                      // Главная цифра — сколько верно; досчитывает от нуля.
                      GameEntrance(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            CountUp(
                              value: o.correct,
                              style: t.hero.copyWith(
                                fontSize: 88,
                                height: 1,
                                letterSpacing: -4,
                                color: passed ? c.ink : c.error,
                              ),
                            ),
                            Text('/${o.evaluations}', style: t.hero.copyWith(fontSize: 40, height: 1, color: c.muted)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(passed ? l.levelPassedTitle : l.levelFailedTitle, style: t.heading),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          BIconView(passed ? BIcon.check : BIcon.cross, size: 18, color: passed ? c.success : c.error),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l.correctOfThreshold(o.correct, o.evaluations, o.requiredCorrect),
                              style: t.secondary.copyWith(color: c.muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Column(
                        children: [
                          row(_Row(label: dish ? l.rowPieces : l.rowAnswers, value: answers, prefix: '+')),
                          if (dish) row(_Row(label: l.rowPerfectDishes, value: o.bonusPoints, prefix: '+')),
                          row(
                            _Row(
                              label: l.rowLevelBonus,
                              value: summary.levelBonus,
                              prefix: '+',
                              color: summary.levelBonus > 0 ? c.success : c.muted,
                            ),
                          ),
                          if (summary.hintsSpent > 0)
                            row(_Row(label: l.rowHints, value: summary.hintsSpent, prefix: '−')),
                          row(_Row(label: l.rowBalance, value: summary.balanceAfter, last: true, chuko: true)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(status.$1, style: t.caption.copyWith(color: status.$2)),
                      const SizedBox(height: 16),
                      BCard(
                        color: c.sand,
                        borderColor: Colors.transparent,
                        onTap: mistakes.isEmpty ? null : () => context.push('/mistakes'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.mistakesCard, style: t.section),
                            const SizedBox(height: 8),
                            Text(mistakes.isEmpty ? l.noMistakesShort : mistakes.join(' · '), style: t.body),
                            if (mistakes.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(l.mistakesReturn, style: t.caption.copyWith(color: c.muted)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (passed)
                        BButton(label: l.nextButton, onPressed: next)
                      else
                        BButton.secondary(label: l.nextButton, onPressed: next),
                      const SizedBox(height: 8),
                      if (passed)
                        BButton.secondary(
                          label: l.playAgain,
                          onPressed: () => context.pushReplacement(mode.route(summary.level)),
                        )
                      else
                        BButton(
                          label: l.playAgain,
                          onPressed: () => context.pushReplacement(mode.route(summary.level)),
                        ),
                      const SizedBox(height: 8),
                      BButton.ghost(label: l.toHome, onPressed: () => context.go('/home')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.prefix = '',
    this.color,
    this.last = false,
    this.chuko = false,
  });

  final String label;
  final int value;
  final String prefix;
  final Color? color;
  final bool last;

  /// Итоговый баланс — с солнцем.
  final bool chuko;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: last ? Colors.transparent : c.border, width: 0.8)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: last ? t.button : t.body)),
          const SizedBox(width: 24),
          if (chuko) ...[const ChukoIcon(size: 28), const SizedBox(width: 6)],
          CountUp(
            value: value,
            prefix: prefix,
            style: (last ? t.section : t.button.copyWith(fontSize: 17)).copyWith(color: color ?? c.ink),
          ),
        ],
      ),
    );
  }
}
