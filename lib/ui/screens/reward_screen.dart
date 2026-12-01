import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../juice/juice_layer.dart';
import '../../juice/juice_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/game_visuals.dart';
import '../kit/home_widgets.dart';
import '../kit/vector_art.dart';
import '../kit/yurt_line.dart';
import '../theme/theme.dart';

/// Награда (кадр 06): новая часть юрты или собранная юрта (түндүк за финал).
/// Деталь «встаёт» в силуэт за 600 мс; в упрощённой графике — сразу. Когда перо дорисовало
/// новую часть — конфетти цветов флага и вибрация (docs/MOTION.md).
class RewardScreen extends ConsumerWidget {
  const RewardScreen({super.key, required this.part});

  final YurtPart part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final config = ref.watch(configProvider);
    final yurt = ref.watch(progressProvider).yurt;
    final parts = yurt.length;
    final simple = ref.watch(settingsProvider).simpleGraphics || MediaQuery.disableAnimationsOf(context);
    final complete = part == YurtPart.tunduk || parts >= YurtPart.values.length;
    final note = part == YurtPart.tunduk
        ? l.rewardFinalNote(config.examPassCorrect, examQuestionCount(config))
        : l.rewardAllLevels;
    return Scaffold(
      body: JuiceLayer(
        reduced: ref.watch(settingsProvider).simpleGraphics,
        haptics: ref.watch(settingsProvider).haptics,
        // Новая часть юрты дорисована — короткая фраза комуза.
        onCue: juiceSounds(ref),
        child: SafeArea(
          child: Column(
            children: [
              // Празднуем, когда новая часть дорисована (перо идёт ~1,4 с).
              const JuiceCelebration(delay: Duration(milliseconds: 1500)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l.rewardTitle, style: t.button.copyWith(color: c.muted)),
                    ),
                    const SizedBox(height: 6),
                    GameEntrance(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(complete ? l.yurtNoteComplete : part.title(l), style: t.hero),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      complete ? part.title(l) : l.newPartTitle,
                      style: t.body.copyWith(color: c.brand, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 36),
                    // Юрта дорисовывается: собранные части — чернилами, новая — красным пером.
                    Center(
                      child: YurtLine(
                        parts: {...yurt, part},
                        fresh: part,
                        height: 210,
                        animate: !simple,
                        semanticLabel: l.partsOf(parts, YurtPart.values.length),
                      ),
                    ),
                    const SizedBox(height: 14),
                    OrnamentBand(height: 20, color: c.brand),
                    const SizedBox(height: 18),
                    Center(child: Text(l.partsOf(parts, YurtPart.values.length), style: t.section)),
                    const SizedBox(height: 8),
                    Text(
                      part.description(l),
                      style: t.body.copyWith(color: c.muted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      note,
                      style: t.secondary.copyWith(color: c.muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BButton(label: l.tabProgress, dense: true, onPressed: () => context.go('/home?tab=progress')),
                    const SizedBox(height: 8),
                    BButton.secondary(label: l.toHome, dense: true, onPressed: () => context.go('/home')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
