import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/home_widgets.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';

/// Открыть экран «игра временно недоступна» (кадр 11); [replace] — вместо раунда, который не собрать (ТЗ 4.4).
Future<void> showUnavailable(BuildContext context, GameId game, {bool replace = false}) async {
  final path = '/unavailable/${game.id}';
  if (replace) {
    context.pushReplacement(path);
  } else {
    await context.push(path);
  }
}

/// Ошибка контента одной игры (кадр 11): остальные игры доступны прямо отсюда.
class ContentErrorScreen extends ConsumerWidget {
  const ContentErrorScreen({super.key, required this.game});

  final GameId game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final content = ref.watch(contentProvider);
    final config = ref.watch(configProvider);
    final progress = ref.watch(progressProvider).state;
    final others = [
      for (final g in GameId.values)
        if (g != game && content.isAvailable(g)) g,
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                children: [
                  ScreenHeader(title: game.title(l), onBack: () => context.pop()),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: BCard(
                      radius: BShape.rCard,
                      color: c.errorSoft,
                      borderColor: c.error,
                      child: Column(
                        children: [
                          BIconView(BIcon.cross, size: 40, color: c.error),
                          const SizedBox(height: 16),
                          Text(l.contentErrorTitle, style: t.heading, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          Text(
                            l.contentErrorBody,
                            style: t.body.copyWith(color: c.muted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (others.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(l.otherGames, style: t.section),
                    for (final g in others) ...[
                      const SizedBox(height: 16),
                      GameCard(
                        game: g,
                        passedLevels: progress.passedLevels(g, config.levelCount),
                        levelCount: config.levelCount,
                        available: true,
                        onTap: () => context.pushReplacement('/game/${g.id}'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
              child: SizedBox(
                width: double.infinity,
                child: BButton(label: l.toHome, onPressed: () => context.go('/home')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
