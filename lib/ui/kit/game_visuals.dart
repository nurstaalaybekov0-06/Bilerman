import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/theme.dart';
import 'world_art.dart';

/// One motion preference for the whole round, including small decorative widgets.
class GameMotionScope extends InheritedWidget {
  const GameMotionScope({super.key, required this.simple, required super.child});

  final bool simple;

  static bool reduced(BuildContext context) =>
      (context.dependOnInheritedWidgetOfExactType<GameMotionScope>()?.simple ?? false) ||
      (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  @override
  bool updateShouldNotify(GameMotionScope oldWidget) => simple != oldWidget.simple;
}

/// Мир игры за полем: кадр её места на весь экран. Касаний не принимает.
class GameBackdrop extends StatelessWidget {
  const GameBackdrop({super.key, required this.game, required this.child, this.simple = false, this.trigger});

  final GameId game;
  final Widget child;
  final bool simple;

  /// Смена значения — новый наезд камеры (новое задание).
  final Object? trigger;

  @override
  Widget build(BuildContext context) => GameMotionScope(
    simple: simple,
    child: Stack(
      children: [
        Positioned.fill(
          child: GameWorld(game: game, trigger: trigger),
        ),
        child,
      ],
    ),
  );
}

/// Живой кадр места игры: фото с глубиной резкости (фон чуть мягче героя),
/// медленный наезд камеры и своя жизнь у каждого места — ветер в траве луга,
/// листья ореха во дворе, луч из түндүка и огонь в юрте, пар над дасторконом.
/// Наезд камеры конечен (~22 с после смены [trigger]); жизнь места идёт всё время, пока
/// экран открыт (ADR-007: «живые игры»), и останавливается вместе с кадрами приложения
/// при сворачивании. В упрощённой графике и при reduce motion — неподвижный кадр.
class GameWorld extends StatefulWidget {
  const GameWorld({super.key, required this.game, this.trigger, this.blur = 2});

  final GameId game;
  final Object? trigger;
  final double blur;

  /// Фоновое движение. Тесты выключают его, чтобы кадры «оседали» сразу.
  static bool ambient = true;

  static const duration = Duration(seconds: 22);

  @override
  State<GameWorld> createState() => _GameWorldState();
}

class _GameWorldState extends State<GameWorld> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: GameWorld.duration);

  /// Часы жизни места, секунды: идут без остановки, пока фон «живой».
  final ValueNotifier<double> _lifeT = ValueNotifier(0);
  late final Ticker _lifeTicker = createTicker((elapsed) => _lifeT.value = _lifeBase + elapsed.inMicroseconds / 1e6);
  double _lifeBase = 0;
  bool _started = false;

  bool get _still => !GameWorld.ambient || GameMotionScope.reduced(context);

  void _play() {
    if (_still) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
    _syncLife();
  }

  void _syncLife() {
    final run = !_still;
    if (run && !_lifeTicker.isActive) {
      _lifeTicker.start().ignore();
    } else if (!run && _lifeTicker.isActive) {
      _lifeBase = _lifeT.value;
      _lifeTicker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    } else if (_still) {
      _c.value = 1;
      _syncLife();
    }
  }

  @override
  void didUpdateWidget(GameWorld old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger || old.game != widget.game) _play();
  }

  @override
  void dispose() {
    _c.dispose();
    _lifeTicker.dispose();
    _lifeT.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _still;
    Widget photo = AtlasArt(WorldArt.scene(widget.game));
    if (widget.blur > 0) {
      photo = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: widget.blur, sigmaY: widget.blur, tileMode: TileMode.clamp),
        child: photo,
      );
    }
    return IgnorePointer(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF1B1A17)),
            AnimatedBuilder(
              animation: _c,
              child: RepaintBoundary(child: photo),
              builder: (context, child) {
                final t = still ? 0.0 : Curves.easeOutSine.transform(_c.value);
                return Transform.scale(scale: 1.1 + 0.06 * t, child: child);
              },
            ),
            // Тень сверху — под HUD.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Color(0x00000000)],
                  stops: [0, 0.22],
                ),
              ),
            ),
            if (!still) RepaintBoundary(child: CustomPaint(painter: _lifeFor(widget.game, _lifeT))),
          ],
        ),
      ),
    );
  }
}

CustomPainter _lifeFor(GameId game, ValueListenable<double> a) => switch (game) {
  GameId.jylkychy || GameId.malchy => MeadowLife(a),
  GameId.tuugandar => CourtyardLife(a),
  GameId.chechen => HearthLife(a),
  GameId.dastorkon => FeastLife(a),
};

/// Общая основа: время в секундах и «громкость» жизни (нарастает за 1,2 с после
/// открытия экрана и дальше не затухает).
abstract class _Life extends CustomPainter {
  _Life(this.clock) : super(repaint: clock);

  /// Секунды с открытия экрана.
  final ValueListenable<double> clock;

  double get seconds => clock.value;

  double get volume => math.min(1.0, seconds / 1.2);

  bool get live => clock.value > 0;

  @override
  bool shouldRepaint(covariant _Life old) => old.clock != clock;
}

List<(double, double, double, double)> _seeds(int n, int salt) {
  final r = math.Random(salt);
  return List.generate(n, (_) => (r.nextDouble(), r.nextDouble(), r.nextDouble(), r.nextDouble()));
}

/// Луг: ветер волной проходит по траве переднего плана, летит пух.
class MeadowLife extends _Life {
  MeadowLife(super.clock);

  static final _blades = _seeds(70, 3);
  static final _fluff = _seeds(14, 5);

  @override
  void paint(Canvas canvas, Size size) {
    if (!live) return;
    final s = seconds;
    final v = volume;
    // Порыв ветра бежит слева направо раз в ~6 с.
    double gust(double x) => math.max(0, math.sin((x * 2.2 - s * 0.9) * math.pi)) * 0.8 + 0.25;
    final base = size.height * 0.62;
    final blade = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (x0, h0, ph, tone) in _blades) {
      final x = x0 * size.width;
      final h = 26 + h0 * 46;
      final sway = (math.sin(s * (1.4 + ph) + ph * 9) * 0.35 + gust(x0)) * 14 * v;
      final y = base + h0 * 12;
      final path = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + sway * 0.3, y - h * 0.6, x + sway, y - h);
      blade
        ..strokeWidth = 1.6 + tone * 1.6
        ..color = Color.lerp(const Color(0xFF3E5B26), const Color(0xFF8DA44A), tone)!.withValues(alpha: 0.7 * v);
      canvas.drawPath(path, blade);
    }
    final fluff = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1);
    for (final (x0, y0, ph, sp) in _fluff) {
      final x = (x0 * size.width + s * (14 + sp * 18)) % (size.width + 20) - 10;
      final y = y0 * base * 0.9 + math.sin(s * 0.8 + ph * 6) * 10;
      fluff.color = Color.fromRGBO(255, 251, 238, 0.75 * v);
      canvas.drawCircle(Offset(x, y), 1.4 + sp * 1.4, fluff);
    }
  }
}

/// Двор: с ореха кружась падают листья.
class CourtyardLife extends _Life {
  CourtyardLife(super.clock);

  static final _leaves = _seeds(9, 17);

  @override
  void paint(Canvas canvas, Size size) {
    if (!live) return;
    final s = seconds;
    final v = volume;
    for (final (x0, delay, ph, sp) in _leaves) {
      final period = 7 + sp * 5;
      final t = ((s + delay * period) % period) / period;
      final fall = size.height * 0.65;
      final x = x0 * size.width + math.sin(t * math.pi * 3 + ph * 6) * 26 + t * 30;
      final y = -20 + t * fall;
      final fade = math.min(1.0, t * 6) * (1 - ((t - 0.8) / 0.2).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(t * math.pi * 4 + ph * 3) * 1.2);
      canvas.scale(1, 0.55 + 0.45 * math.cos(t * math.pi * 5 + ph).abs());
      final leaf = Path()
        ..moveTo(-8, 0)
        ..quadraticBezierTo(0, -6, 8, 0)
        ..quadraticBezierTo(0, 6, -8, 0)
        ..close();
      final color = Color.lerp(const Color(0xFF6E8A2E), const Color(0xFFD7A73F), sp)!;
      canvas.drawPath(leaf, Paint()..color = color.withValues(alpha: 0.9 * v * fade));
      canvas.drawLine(
        const Offset(-7, 0),
        const Offset(7, 0),
        Paint()
          ..color = const Color(0xFF3F4A1A).withValues(alpha: 0.6 * v * fade)
          ..strokeWidth = 0.8,
      );
      canvas.restore();
    }
  }
}

/// Юрта: из түндүка падает луч, в нём кружит пыль; снизу дышит огонь очага.
class HearthLife extends _Life {
  HearthLife(super.clock);

  static final _dust = _seeds(26, 23);

  @override
  void paint(Canvas canvas, Size size) {
    if (!live) return;
    final s = seconds;
    final v = volume;
    final w = size.width;
    final h = size.height * 0.62;
    // Луч из түндүка: сверху по центру, расширяется к полу.
    final breathe = 0.85 + 0.15 * math.sin(s * 0.7);
    final beam = Path()
      ..moveTo(w * 0.42, 0)
      ..lineTo(w * 0.58, 0)
      ..lineTo(w * 0.78, h)
      ..lineTo(w * 0.30, h)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = ui.Gradient.linear(Offset(w / 2, 0), Offset(w / 2, h), [
          Color.fromRGBO(255, 236, 196, 0.26 * v * breathe),
          const Color.fromRGBO(255, 236, 196, 0),
        ]),
    );
    final mote = Paint();
    for (final (x0, y0, ph, sp) in _dust) {
      final y = (y0 * h - s * (6 + sp * 8)) % h;
      final across = (y / h);
      final x = w * (0.42 - across * 0.1) + (x0 * (0.16 + across * 0.32)) * w + math.sin(s * 0.6 + ph * 7) * 6;
      final twinkle = 0.5 + 0.5 * math.sin(s * (1.2 + sp) + ph * 8);
      mote.color = Color.fromRGBO(255, 244, 214, 0.8 * v * twinkle * (1 - across * 0.6));
      canvas.drawCircle(Offset(x, y), 0.9 + sp * 1.3, mote);
    }
    // Огонь очага: тёплое пятно у пола, мерцает (сумма неровных волн).
    final flick = 0.55 + 0.2 * math.sin(s * 7.3) + 0.15 * math.sin(s * 11.1 + 1) + 0.1 * math.sin(s * 3.1);
    final hearth = Offset(w * 0.62, h * 0.92);
    canvas.drawCircle(
      hearth,
      w * 0.55,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(hearth, w * 0.55, [
          Color.fromRGBO(255, 150, 60, 0.20 * v * flick),
          const Color.fromRGBO(255, 150, 60, 0),
        ]),
    );
  }
}

/// Дасторкон: над пиалами поднимается пар.
class FeastLife extends _Life {
  FeastLife(super.clock);

  static final _wisps = _seeds(5, 31);

  @override
  void paint(Canvas canvas, Size size) {
    if (!live) return;
    final s = seconds;
    final v = volume;
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final (x0, y0, ph, sp) in _wisps) {
      final origin = Offset((0.1 + x0 * 0.8) * size.width, (0.18 + y0 * 0.32) * size.height);
      for (var k = 0; k < 3; k++) {
        final period = 3.2 + sp;
        final t = ((s + k * period / 3 + ph * period) % period) / period;
        final rise = 46 * t;
        final path = Path()..moveTo(origin.dx, origin.dy - rise);
        for (var i = 1; i <= 6; i++) {
          final yy = origin.dy - rise - i * 5;
          path.lineTo(origin.dx + math.sin(i * 0.9 + s * 2 + ph * 5) * (3 + 4 * t), yy);
        }
        steam
          ..strokeWidth = 3 + 3 * t
          ..color = Color.fromRGBO(255, 255, 255, 0.32 * v * math.sin(math.pi * t));
        canvas.drawPath(path, steam);
      }
    }
  }
}

/// Тихая жизнь героя сцены между откликами: «дышит» (чуть растёт от земли и опадает).
/// Идёт, пока включено фоновое движение ([GameWorld.ambient]) и не выбрано «уменьшить
/// движение»; ~30 пересчётов в секунду, перерисовывается только сам герой.
class IdleBreath extends StatefulWidget {
  const IdleBreath({super.key, required this.child, this.seed = 0, this.depth = 0.012});

  final Widget child;

  /// Сдвиг ритма, чтобы герои не дышали в такт.
  final int seed;

  /// Амплитуда по высоте (доля размера).
  final double depth;

  @override
  State<IdleBreath> createState() => _IdleBreathState();
}

class _IdleBreathState extends State<IdleBreath> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _t = ValueNotifier(0);
  late final Ticker _ticker = createTicker((elapsed) {
    final now = _base + elapsed.inMicroseconds / 1e6;
    if (now - _t.value >= 1 / 30) _t.value = now;
  });
  double _base = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = GameWorld.ambient && !GameMotionScope.reduced(context);
    if (run && !_ticker.isActive) {
      _ticker.start().ignore();
    } else if (!run && _ticker.isActive) {
      _base = _t.value;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    // Герой рисуется один раз и кэшируется слоем: «дыхание» меняет только преобразование.
    child: RepaintBoundary(child: widget.child),
    builder: (context, child) {
      if (!_ticker.isActive) return Transform.scale(scaleY: 1, alignment: Alignment.bottomCenter, child: child);
      final breath = math.sin(_t.value * 1.7 + widget.seed * 1.3);
      return Transform.scale(
        scaleX: 1 - breath * widget.depth * .35,
        scaleY: 1 + breath * widget.depth,
        alignment: Alignment.bottomCenter,
        child: child,
      );
    },
  );
}

/// Белый лист внизу экрана игры: вопрос, ответы, пояснение. Лежит поверх кадра,
/// скруглён сверху, с короткой «ручкой».
class GameSheet extends StatelessWidget {
  const GameSheet({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: padding ?? const EdgeInsets.fromLTRB(BShape.gutter, 22, BShape.gutter, 14),
          decoration: BoxDecoration(
            color: c.felt,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -4))],
          ),
          child: child,
        ),
        Positioned(
          top: -12,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: const Color(0xB3FFFFFF), borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ),
      ],
    );
  }
}

/// A finite entrance; targets keep their layout and there are no outgoing hit areas.
class GameEntrance extends StatefulWidget {
  const GameEntrance({super.key, required this.child, this.trigger, this.delay = Duration.zero});

  final Widget child;
  final Object? trigger;
  final Duration delay;

  @override
  State<GameEntrance> createState() => _GameEntranceState();
}

class _GameEntranceState extends State<GameEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _initialized = false;

  void _play() {
    if (GameMotionScope.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.duration = const Duration(milliseconds: 460) + widget.delay;
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _play();
    } else if (GameMotionScope.reduced(context)) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(GameEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final start = widget.delay.inMilliseconds / (460 + widget.delay.inMilliseconds);
      final raw = ((_controller.value - start) / (1 - start)).clamp(0.0, 1.0);
      final t = BMotion.emphasized.transform(raw);
      return Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      );
    },
  );
}

/// Короткий салют в цветах флага — красные и жёлтые лоскутки разлетаются от значка.
class SuccessSparkles extends StatefulWidget {
  const SuccessSparkles({super.key, required this.child, required this.active});
  final Widget child;
  final bool active;

  @override
  State<SuccessSparkles> createState() => _SuccessSparklesState();
}

class _SuccessSparklesState extends State<SuccessSparkles> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GameMotionScope.reduced(context)) {
      _controller.value = 1;
    } else if (!_initialized && widget.active) {
      _controller.forward(from: 0);
    }
    _initialized = true;
  }

  @override
  void didUpdateWidget(SuccessSparkles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active || GameMotionScope.reduced(context)) {
      _controller.value = 1;
    } else if (!oldWidget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _SparklePainter(_controller, context.colors.gold, context.colors.brand),
    child: widget.child,
  );
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.animation, this.gold, this.red) : super(repaint: animation);
  final Animation<double> animation;
  final Color gold;
  final Color red;

  static final _bits = List.generate(22, (i) {
    final r = math.Random(i * 31 + 7);
    return (r.nextDouble(), r.nextDouble(), r.nextDouble());
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t <= 0 || t >= 1) return;
    final origin = const Offset(20, 20);
    final e = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < _bits.length; i++) {
      final (a0, sp, rot) = _bits[i];
      final angle = -math.pi * 0.95 + a0 * math.pi * 1.4;
      final dist = (30 + sp * 90) * e;
      final p = origin + Offset(math.cos(angle) * dist, math.sin(angle) * dist + 70 * t * t);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(rot * 6 + t * (4 + rot * 6));
      final paint = Paint()..color = (i.isEven ? red : gold).withValues(alpha: 1 - t);
      canvas.drawRect(const Rect.fromLTWH(-3, -1.5, 6, 3), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.gold != gold || oldDelegate.red != red;
}
