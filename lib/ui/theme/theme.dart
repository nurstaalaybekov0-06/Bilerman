import 'package:flutter/material.dart';

import 'tokens.dart';

export 'tokens.dart';

/// Светлая тема: белый лист, чёрный текст, красный акцент. Собирается один раз.
ThemeData buildTheme({bool dark = false}) => dark ? _dark : _light;

final ThemeData _light = _build(dark: false);
final ThemeData _dark = _build(dark: true);

ThemeData _build({required bool dark}) {
  final c = BColors(dark: dark);
  final t = BType(ink: c.ink);
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: BType.family,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: c.felt,
    colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: c.brand,
      onPrimary: const Color(0xFFFFFFFF),
      secondary: c.ink,
      onSecondary: c.felt,
      surface: c.felt,
      onSurface: c.ink,
      error: c.error,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SceneTransitionsBuilder(),
        TargetPlatform.iOS: SceneTransitionsBuilder(),
        TargetPlatform.macOS: SceneTransitionsBuilder(),
        TargetPlatform.linux: SceneTransitionsBuilder(),
        TargetPlatform.windows: SceneTransitionsBuilder(),
        TargetPlatform.fuchsia: SceneTransitionsBuilder(),
      },
    ),
    extensions: [c, t],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: BType.family, bodyColor: c.ink, displayColor: c.ink),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Color(0xFFFFFFFF)),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.border),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      thumbIcon: const WidgetStatePropertyAll(null),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.felt,
      surfaceTintColor: Colors.transparent,
      barrierColor: c.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BShape.rCard)),
      titleTextStyle: t.section,
      contentTextStyle: t.body,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.brand,
      selectionColor: c.brand.withValues(alpha: 0.18),
      selectionHandleColor: c.brand,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.brand),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
      contentTextStyle: t.body.copyWith(color: dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF)),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// Переход между экранами: новый экран проявляется с небольшим подъёмом,
/// прежний чуть отступает. Reduce motion — простое появление.
class SceneTransitionsBuilder extends PageTransitionsBuilder {
  const SceneTransitionsBuilder();

  @override
  Duration get transitionDuration => BMotion.page;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    final enter = CurvedAnimation(parent: animation, curve: BMotion.emphasized, reverseCurve: Curves.easeInCubic);
    final leave = CurvedAnimation(parent: secondaryAnimation, curve: BMotion.emphasized);
    // Нижний экран не прозрачнеет (под ним пусто), а только чуть уходит вверх.
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(0, -0.02)).animate(leave),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.6, curve: Curves.easeOut),
        ),
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(enter),
          child: child,
        ),
      ),
    );
  }
}

extension BTheme on BuildContext {
  BColors get colors => Theme.of(this).extension<BColors>()!;
  BType get type => Theme.of(this).extension<BType>()!;
}
