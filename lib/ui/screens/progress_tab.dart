import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/home_widgets.dart';
import '../kit/yurt_line.dart';
import '../theme/theme.dart';

/// Прогресс (кадр 07): баланс, юрта и шесть частей, лучшие результаты уровней каждой игры.
class ProgressTab extends ConsumerWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.type;
    final l = L10n.of(context);
    final progress = ref.watch(progressProvider);
    final config = ref.watch(configProvider);
    final balance = ref.watch(balanceProvider);
    final simple = ref.watch(settingsProvider).simpleGraphics;
    final state = progress.state;
    final total = YurtPart.values.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
      children: [
        Semantics(header: true, child: Text(l.progressTitle, style: t.heading)),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: ScoreChip(balance: balance, simple: simple, width: 140),
        ),
        const SizedBox(height: 16),
        BCard(
          radius: BShape.rCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.yurtCardTitle, style: t.section),
              const SizedBox(height: 12),
              Center(child: YurtLine(parts: progress.yurt, height: 150)),
              const SizedBox(height: 12),
              Text(l.partsCollected(progress.yurt.length, total), style: t.button, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              for (final row in [YurtPart.values.sublist(0, 3), YurtPart.values.sublist(3)]) ...[
                if (row.first != YurtPart.values.first) const SizedBox(height: 12),
                Row(
                  children: [
                    for (final p in row) ...[
                      if (p != row.first) const SizedBox(width: 8),
                      Expanded(
                        child: _PartTile(part: p, earned: progress.yurt.contains(p)),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(l.gamesResultsTitle, style: t.section),
        for (final g in GameId.values) ...[
          const SizedBox(height: 16),
          _GameProgressCard(
            game: g,
            passed: state.passedLevels(g, config.levelCount),
            levels: [for (var lv = 1; lv <= config.levelCount; lv++) state.record(g, lv)],
            roundSize: config.roundSize,
            onTap: () => context.push('/game/${g.id}'),
          ),
        ],
        const SizedBox(height: 16),
        BButton.secondary(label: l.reviewMistakes, onPressed: () => context.push('/mistakes')),
      ],
    );
  }
}

class _PartTile extends StatelessWidget {
  const _PartTile({required this.part, required this.earned});

  final YurtPart part;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final finalPart = part == YurtPart.tunduk;
    final status = earned ? l.partStatusEarned : (finalPart ? l.partStatusFinal : l.partStatusWaiting);
    return Semantics(
      label: '${part.title(l)}: $status',
      excludeSemantics: true,
      child: Container(
        height: 84,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.felt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: earned ? c.ink : c.border, width: earned ? 1.5 : 1),
        ),
        child: Column(
          children: [
            YurtPartIcon(part, color: earned ? c.ink : c.muted),
            const SizedBox(height: 4),
            Text(part.title(l), style: t.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(status, style: t.caption.copyWith(color: earned ? c.success : c.muted), maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// Карточка игры на экране прогресса (`ProgressCard`): уровни N/3, сегменты, лучшие «8/10 / 7/10 / —».
class _GameProgressCard extends StatelessWidget {
  const _GameProgressCard({
    required this.game,
    required this.passed,
    required this.levels,
    required this.roundSize,
    required this.onTap,
  });

  final GameId game;
  final int passed;
  final List<LevelRecord> levels;
  final int roundSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    // Лучший результат с его знаменателем (D41: «6/8» у блюда, «7/10» у вопросов).
    final best = [
      for (final r in levels) r.plays == 0 ? '—' : '${r.bestCorrect}/${r.bestTotal == 0 ? roundSize : r.bestTotal}',
    ].join(' / ');
    return BCard(
      onTap: onTap,
      semanticLabel: '${game.title(l)}. ${l.levelsProgress(passed, levels.length)}. $best',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GameThumb(game: game, size: 36),
                const SizedBox(width: 12),
                Expanded(child: Text(game.title(l), style: t.section)),
                Text('$passed/${levels.length}', style: t.button),
              ],
            ),
            const SizedBox(height: 8),
            SegmentBar(total: levels.length, done: passed),
            const SizedBox(height: 8),
            Text(best, style: t.secondary.copyWith(color: c.muted)),
          ],
        ),
      ),
    );
  }
}
