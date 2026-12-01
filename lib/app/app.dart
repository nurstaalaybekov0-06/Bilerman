import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../audio/sfx.dart';
import 'game_modes.dart';
import '../games/dastorkon/dastorkon_screen.dart';
import '../games/jylkychy/jylkychy_screen.dart';
import '../games/placement/placement_screen.dart';
import '../state/placement_round.dart';
import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../state/option_round.dart';
import '../ui/perf/perf_watch.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/content_error_screen.dart';
import '../ui/screens/game_menu_screen.dart';
import '../ui/screens/graphics_screen.dart';
import '../ui/screens/mistakes_screen.dart';
import '../ui/screens/profile_tab.dart';
import '../ui/screens/reward_screen.dart';
import '../ui/screens/mixed_run_screen.dart';
import '../ui/screens/option_round_screen.dart';
import '../ui/screens/results_screen.dart';
import '../ui/screens/splash_screen.dart';
import '../ui/screens/welcome_screen.dart';
import '../ui/theme/theme.dart';

GoRouter buildRouter({required bool hasProfile, String? initialLocation, Object? initialExtra}) => GoRouter(
  initialLocation: initialLocation ?? (hasProfile ? '/home' : '/welcome'),
  initialExtra: initialExtra,
  routes: [
    GoRoute(path: '/welcome', builder: (context, state) => const WelcomeScreen()),
    GoRoute(
      path: '/home',
      builder: (context, state) => HomeShell(
        initialTab:
            HomeTabId.values.where((t) => t.name == state.uri.queryParameters['tab']).firstOrNull ?? HomeTabId.home,
      ),
    ),
    GoRoute(path: '/profile/edit', builder: (context, state) => const ProfileEditScreen()),
    GoRoute(path: '/graphics', builder: (context, state) => const GraphicsScreen()),
    GoRoute(
      path: '/mistakes',
      builder: (context, state) => MistakesScreen(removed: (state.extra as List<String>?) ?? const []),
    ),
    GoRoute(
      path: '/reward/:part',
      builder: (context, state) =>
          RewardScreen(part: YurtPart.tryParse(state.pathParameters['part']) ?? YurtPart.kerege),
    ),
    GoRoute(
      path: '/unavailable/:game',
      builder: (context, state) => ContentErrorScreen(game: GameId.tryParse(state.pathParameters['game'])!),
    ),
    GoRoute(
      path: '/daily',
      builder: (context, state) => const PerfWatch(child: MixedRunScreen(kind: MixedKind.daily)),
    ),
    GoRoute(
      path: '/exam',
      builder: (context, state) => const PerfWatch(child: MixedRunScreen(kind: MixedKind.exam)),
    ),
    GoRoute(
      path: '/game/:game',
      builder: (context, state) => GameMenuScreen(game: GameId.tryParse(state.pathParameters['game'])!),
      routes: [
        GoRoute(
          path: 'play/:level',
          // Каждый раунд — под наблюдением за частотой кадров (ТЗ 4.9, упрощённая графика).
          builder: (context, state) => PerfWatch(child: _round(state)),
        ),
      ],
    ),
    GoRoute(
      path: '/results',
      builder: (context, state) => ResultsScreen(summary: state.extra! as RoundSummary),
    ),
  ],
);

/// Экран раунда по маршруту `/game/:game/play/:level?mode=…` (режимы — меню 04, [GameMode]).
Widget _round(GoRouterState state) {
  final game = GameId.tryParse(state.pathParameters['game'])!;
  final level = int.parse(state.pathParameters['level']!);
  final mode = GameMode.parse(game, state.uri.queryParameters['mode']);
  final key = ValueKey('${game.id}-$level-${mode.id}-${state.pageKey}');
  return switch (mode) {
    GameMode.familyBuild => PlacementScreen(key: key, game: game, level: level, kind: PlacementKind.buildTree),
    GameMode.herdScale => PlacementScreen(key: key, game: game, level: level, kind: PlacementKind.ageScale),
    GameMode.speechAssemble => PlacementScreen(key: key, game: game, level: level, kind: PlacementKind.proverb),
    GameMode.horseSingle ||
    GameMode.horseHerd ||
    GameMode.horseCatch => JylkychyScreen(key: key, level: level, mode: mode),
    GameMode.tableSingle ||
    GameMode.tableDish ||
    GameMode.tableGuest => DastorkonScreen(key: key, level: level, mode: mode),
    _ => OptionRoundScreen(key: key, game: game, level: level, mode: mode),
  };
}

/// Приложение после загрузки сервисов.
class BilermanApp extends ConsumerStatefulWidget {
  const BilermanApp({super.key, this.initialLocation, this.initialExtra});

  /// Для тестов: открыть сразу нужный экран (и передать ему `extra`).
  final String? initialLocation;
  final Object? initialExtra;

  @override
  ConsumerState<BilermanApp> createState() => _BilermanAppState();
}

class _BilermanAppState extends ConsumerState<BilermanApp> {
  late final GoRouter _router = buildRouter(
    hasProfile: ref.read(profileProvider) != null,
    initialLocation: widget.initialLocation,
    initialExtra: widget.initialExtra,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(settingsProvider.select((s) => s.locale));
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => L10n.of(context).appTitle,
      theme: buildTheme(),
      locale: Locale(locale),
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: L10n.localizationsDelegates,
      routerConfig: _router,
    );
  }
}

/// Точка входа: сплэш, пока открываются база и контент (ТЗ 4.9: холодный старт ≤ 3–5 с).
class BootApp extends StatefulWidget {
  const BootApp({super.key, this.loader = AppServices.loadDefault, this.sfx});

  final Future<AppServices> Function() loader;
  final SfxService? sfx;

  @override
  State<BootApp> createState() => _BootAppState();
}

class _BootAppState extends State<BootApp> {
  AppServices? _services;
  Object? _error;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    widget.loader().then(
      (s) {
        if (mounted) setState(() => _services = s);
      },
      onError: (Object e, StackTrace st) {
        debugPrint('bootstrap: $e\n$st');
        if (mounted) setState(() => _error = e);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _services;
    if (s == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ky'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: L10n.localizationsDelegates,
        home: SplashScreen(error: _error),
      );
    }
    return ProviderScope(
      overrides: [
        servicesProvider.overrideWithValue(s),
        sfxProvider.overrideWithValue(widget.sfx ?? AudioplayersSfx()),
      ],
      child: const BilermanApp(),
    );
  }
}
