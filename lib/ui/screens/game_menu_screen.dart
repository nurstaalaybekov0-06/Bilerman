import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/game_modes.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/home_widgets.dart';
import '../kit/game_visuals.dart';
import '../kit/world_art.dart';
import '../theme/theme.dart';

/// Меню игры (кадры 04 и 29): режимы с прямым запуском уровня L1–L3 — с главной до игры
/// два нажатия (ТЗ 4.7, D17). У «Туугандар» сверху выбор роли (сохраняется, D17).
/// Уровни общие для режимов игры: проход уровня в любом режиме открывает следующий (D05).
class GameMenuScreen extends ConsumerWidget {
  const GameMenuScreen({super.key, required this.game});

  final GameId game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final config = ref.watch(configProvider);
    final content = ref.watch(contentProvider);
    final progress = ref.watch(progressProvider).state;
    final settings = ref.watch(settingsProvider);
    final bonus = config.firstPassBonus;
    return Scaffold(
      body: GameMotionScope(
        simple: settings.simpleGraphics,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                  children: [
                    ScreenHeader(title: game.title(l), onBack: () => context.pop()),
                    const SizedBox(height: 20),
                    GameEntrance(
                      child: Container(
                        height: 184,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(BShape.rCard)),
                        child: GameCover(game: game),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(game.subtitle(l), style: t.section),
                    const SizedBox(height: 4),
                    Text(
                      l.firstPassBonus(bonus[1] ?? 0, bonus[2] ?? 0, bonus[3] ?? 0),
                      style: t.secondary.copyWith(color: c.muted),
                    ),
                    if (game == GameId.tuugandar) ...[
                      const SizedBox(height: 28),
                      Text(l.roleTitle, style: t.button.copyWith(color: c.muted)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final (sex, portrait, label) in [
                            (Sex.female, 'kelin', l.roleGirl),
                            (Sex.male, 'bala', l.roleBoy),
                          ]) ...[
                            if (sex == Sex.male) const SizedBox(width: 8),
                            Expanded(
                              child: RoleCard(
                                portrait: portrait,
                                label: label,
                                selected: settings.role == sex,
                                onTap: () => ref.read(settingsProvider.notifier).update(settings.copyWith(role: sex)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    for (final (i, m) in GameMode.forGame(game).indexed) ...[
                      const SizedBox(height: 12),
                      GameEntrance(
                        delay: Duration(milliseconds: 60 * (i + 1)),
                        child: _modeCard(context, m, l, config, content, progress, settings.role),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
                child: SizedBox(
                  width: double.infinity,
                  child: BButton.ghost(label: l.toHome, dense: true, onPressed: () => context.go('/home')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeCard(
    BuildContext context,
    GameMode m,
    L10n l,
    GameConfig config,
    ContentBundle content,
    ProgressState progress,
    Sex role,
  ) {
    final levels = m.levels.toList()..sort();
    final sizes = {for (final lv in levels) lv: modeRoundSize(m, lv, content, config, role: role)};
    final anyLocked = levels.any((lv) => !progress.isUnlocked(game, lv));
    final noContent = levels.any((lv) => progress.isUnlocked(game, lv) && sizes[lv] == 0);
    final buttons = <Widget>[
      for (final lv in levels)
        Builder(
          builder: (context) {
            final unlocked = progress.isUnlocked(game, lv);
            final empty = sizes[lv] == 0;
            final state = !unlocked || empty
                ? LevelButtonState.locked
                : progress.isPassed(game, lv)
                ? LevelButtonState.passed
                : LevelButtonState.open;
            final stateText = switch (state) {
              LevelButtonState.passed => l.levelStatePassed,
              LevelButtonState.open => l.levelStateOpen,
              LevelButtonState.locked => empty && unlocked ? l.levelNoContent : l.levelStateLocked,
            };
            return LevelButton(
              level: lv,
              state: state,
              semanticLabel: '${m.title(l)}. ${l.levelButtonSemantics(lv, stateText)}',
              onTap: () => context.push(m.route(lv)),
            );
          },
        ),
    ];
    // Подпись под кнопками: пока есть закрытые уровни — как их открыть, иначе — условие прохода.
    final n = config.roundSize;
    final caption = anyLocked
        ? l.passPreviousLevel
        : noContent
        ? l.levelNoContent
        : l.modeRoundInfo(n, config.requiredCorrect(n));
    return ModeCard(title: m.title(l), buttons: buttons, caption: caption);
  }
}
