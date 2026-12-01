import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';

/// Упрощённая графика (кадр 10): предложение после долгой просадки FPS (A-49) и «включено».
/// Задания, цвета, иконки ✓/✕ и звук остаются; отключаются только необязательные анимации.
class GraphicsScreen extends ConsumerWidget {
  const GraphicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final settings = ref.watch(settingsProvider);
    final on = settings.simpleGraphics;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                children: [
                  ScreenHeader(title: l.graphicsTitle, onBack: () => context.pop()),
                  const SizedBox(height: 16),
                  BCard(
                    radius: BShape.rCard,
                    child: Column(
                      children: [
                        BIconView(BIcon.bolt, size: 44, color: c.ink),
                        const SizedBox(height: 20),
                        Text(l.graphicsOfferTitle, style: t.display, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        Text(
                          l.graphicsOfferBody,
                          style: t.body.copyWith(color: c.muted),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        if (on)
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              decoration: BoxDecoration(
                                color: c.successSoft,
                                borderRadius: BorderRadius.circular(BShape.rChip),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  BIconView(BIcon.check, size: 16, color: c.success),
                                  const SizedBox(width: 4),
                                  Text(l.graphicsEnabled, style: t.caption.copyWith(color: c.success)),
                                ],
                              ),
                            ),
                          )
                        else
                          Text(
                            l.graphicsOfferNote,
                            style: t.caption.copyWith(color: c.muted),
                            textAlign: TextAlign.center,
                          ),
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
                children: on
                    ? [BButton(label: l.backToGames, onPressed: () => context.go('/home'))]
                    : [
                        BButton(
                          label: l.graphicsEnable,
                          onPressed: () =>
                              ref.read(settingsProvider.notifier).update(settings.copyWith(simpleGraphics: true)),
                        ),
                        const SizedBox(height: 8),
                        BButton.secondary(label: l.graphicsNotNow, onPressed: () => context.pop()),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
