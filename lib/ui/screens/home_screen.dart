import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/art.dart';
import '../kit/controls.dart';
import '../kit/home_widgets.dart';
import '../kit/icons.dart';
import '../kit/game_visuals.dart';
import '../theme/theme.dart';
import 'progress_tab.dart';
import 'profile_tab.dart';
import 'settings_tab.dart';

/// Вкладки нижней навигации (кадры 03, 07, 08, 09).
enum HomeTabId { home, progress, profile, settings }

/// Главный экран с вкладками Главная / Прогресс / Профиль / Настройки (макет: TabBar).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = HomeTabId.home});

  final HomeTabId initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late HomeTabId _tab = widget.initialTab;

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (old.initialTab != widget.initialTab) _tab = widget.initialTab;
  }

  void _select(HomeTabId t) => setState(() => _tab = t);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: HomeTabSwitcher(
          onTab: _select,
          child: IndexedStack(
            index: _tab.index,
            children: const [HomeTab(), ProgressTab(), ProfileTab(), SettingsTab()],
          ),
        ),
      ),
      bottomNavigationBar: BottomTabBar(index: _tab.index, onTap: (i) => _select(HomeTabId.values[i])),
    );
  }
}

/// Переход между вкладками из содержимого (карточка юрты → Прогресс, аватар → Профиль).
class HomeTabSwitcher extends InheritedWidget {
  const HomeTabSwitcher({super.key, required this.onTab, required super.child});

  final ValueChanged<HomeTabId> onTab;

  static ValueChanged<HomeTabId>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabSwitcher>()?.onTab;

  @override
  bool updateShouldNotify(HomeTabSwitcher old) => false;
}

/// Подпись под карточкой юрты: что дальше (кадр 03, состояния 0/6 · 2/6 · 5/6 · 6/6).
String yurtNote(L10n l, int parts, int total) => switch (parts) {
  0 => l.yurtNoteEmpty,
  _ when parts >= total => l.yurtNoteComplete,
  _ when parts == total - 1 => l.yurtNoteFinal,
  _ => l.yurtNoteEach,
};

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final profile = ref.watch(profileProvider);
    final balance = ref.watch(balanceProvider);
    final progress = ref.watch(progressProvider);
    final content = ref.watch(contentProvider);
    final config = ref.watch(configProvider);
    final daily = ref.watch(dailyProvider);
    final simple = ref.watch(settingsProvider).simpleGraphics;
    final state = progress.state;
    final total = YurtPart.values.length;
    final parts = progress.yurt.length;
    final gameParts = config.yurtParts.values.where(progress.yurt.contains).length;
    final switchTab = HomeTabSwitcher.of(context);
    final dailyDone = daily.doneOn(dayKey(clock.now()));
    final finalOpen = examUnlocked(config, progress.yurt);
    return GameMotionScope(
      simple: simple,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, 32),
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: l.tabProfile,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => switchTab?.call(HomeTabId.profile),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.white, shape: BoxShape.circle),
                    child: AvatarArt(Avatar.parse(profile?.avatar), size: 28),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l.greeting(profile?.name ?? ''),
                  style: t.button.copyWith(color: c.muted, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              ScoreChip(balance: balance, simple: simple),
            ],
          ),
          const SizedBox(height: 22),
          GameEntrance(child: Text(l.greetingSubtitle, style: t.hero)),
          const SizedBox(height: 22),
          GameEntrance(
            delay: const Duration(milliseconds: 60),
            child: YurtCard(
              parts: progress.yurt,
              total: total,
              note: yurtNote(l, parts, total),
              onTap: () => switchTab?.call(HomeTabId.progress),
            ),
          ),
          if (config.dailyEnabled || config.examEnabled) ...[
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (config.dailyEnabled)
                    Expanded(
                      child: GameEntrance(
                        delay: const Duration(milliseconds: 100),
                        child: HomeFeatureCard(
                          icon: const SunCoin(size: 26),
                          title: l.dailyTitle,
                          subtitle: dailyDone
                              ? l.dailyDoneToday
                              : l.dailyHomeSubtitle(GameId.values.length, config.dailyReward),
                          background: dailyDone ? c.white : c.goldSoft,
                          onTap: () => context.push('/daily'),
                        ),
                      ),
                    ),
                  if (config.dailyEnabled && config.examEnabled) const SizedBox(width: 12),
                  if (config.examEnabled)
                    Expanded(
                      child: GameEntrance(
                        delay: const Duration(milliseconds: 140),
                        child: HomeFeatureCard(
                          icon: BIconView(finalOpen ? BIcon.star : BIcon.lock, size: 24, color: c.ink),
                          title: l.examTitle,
                          subtitle: finalOpen
                              ? l.finalOpenSubtitle(examQuestionCount(config), config.examPassCorrect)
                              : l.finalLockedSubtitle(config.yurtParts.length, gameParts),
                          background: c.white,
                          onTap: () => context.push('/exam'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
          Text(l.gamesHeader(GameId.values.length), style: t.heading),
          const SizedBox(height: 8),
          for (final g in GameId.values)
            GameCard(
              game: g,
              index: g.index,
              passedLevels: state.passedLevels(g, config.levelCount),
              levelCount: config.levelCount,
              available: content.isAvailable(g),
              onTap: () => context.push(content.isAvailable(g) ? '/game/${g.id}' : '/unavailable/${g.id}'),
            ),
        ],
      ),
    );
  }
}
