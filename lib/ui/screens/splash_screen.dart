import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../kit/game_visuals.dart';
import '../kit/tunduk.dart';
import '../kit/vector_art.dart';
import '../theme/theme.dart';

/// Сплэш (кадр 01): ою, логотип Түндүк, «Билерман», слоган и три точки,
/// пока открываются база и контент (без сети и входа в аккаунт).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.error});

  /// Фатальная ошибка загрузки (повреждён конфиг, нет доступа к БД) — вместо лоадера
  /// понятная фраза на языке интерфейса; техническая причина — только в отладочном логе.
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BShape.gutter),
          child: Column(
            children: [
              const Spacer(flex: 5),
              TundukIntro(size: 128, semanticLabel: l.appTitle),
              const SizedBox(height: 28),
              GameEntrance(
                delay: const Duration(milliseconds: 700),
                child: Column(
                  children: [
                    Text(l.appTitle, style: t.display, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      l.splashTagline,
                      textAlign: TextAlign.center,
                      style: t.body.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 48,
                child: Center(
                  child: error == null
                      ? Semantics(label: l.loading, child: const _Dots())
                      : Text(
                          l.loadFailed,
                          textAlign: TextAlign.center,
                          style: t.button.copyWith(color: c.error),
                        ),
                ),
              ),
              const Spacer(flex: 6),
              // Ою «кочкор мүйүз» — тонкой полосой у края.
              OrnamentBand(height: 22, color: c.brand.withValues(alpha: 0.85)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Три точки brand 8 dp: пульс 900 мс со сдвигом 150 мс (макет `.loader`).
/// Единственная бесконечная анимация; в упрощённой графике и reduce motion — статичны.
class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) _c.repeat();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.brand;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Builder(
              builder: (context) {
                // Фаза точки: середина цикла — opacity .3 и подъём на 3 dp.
                final p = ((_c.value * 900 - i * 150) % 900) / 900;
                final k = 1 - (2 * p - 1).abs();
                return Transform.translate(
                  offset: Offset(0, -3 * k),
                  child: Opacity(
                    opacity: 1 - 0.7 * k,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Отступ для нижнего края с учётом системной панели.
double bottomInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + BShape.gutter;
