import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'game_visuals.dart';

/// Знак приложения — түндүк флага одной линией: кольцо и две тройки дуг крест-накрест,
/// вокруг — тонкие лучи солнца. [draw] — сколько нарисовано пером (0…1), [rays] —
/// раскрытие лучей (0…1).
class TundukMark extends StatelessWidget {
  const TundukMark({super.key, this.size = 72, this.draw = 1, this.rays = 1, this.color, this.semanticLabel});

  final double size;
  final double draw;
  final double rays;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(size),
      painter: _TundukPainter(draw: draw, rays: rays, color: color ?? context.colors.brand),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: mark);
    return Semantics(label: semanticLabel, image: true, child: mark);
  }
}

class _TundukPainter extends CustomPainter {
  _TundukPainter({required this.draw, required this.rays, required this.color});

  final double draw;
  final double rays;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas.translate(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    // Лучи: 40, через один длиннее, раскрываются по кругу.
    if (rays > 0) {
      stroke.strokeWidth = math.max(1, r * 0.035);
      for (var i = 0; i < 40; i++) {
        final k = ((rays * 1.5) - i / 40 * 0.5).clamp(0.0, 1.0);
        if (k <= 0) continue;
        final a = i / 40 * 2 * math.pi - math.pi / 2;
        final d = Offset(math.cos(a), math.sin(a));
        final inner = r * 0.74;
        final outer = inner + r * (i.isEven ? 0.24 : 0.15) * Curves.easeOutCubic.transform(k);
        canvas.drawLine(d * inner, d * outer, stroke);
      }
    }
    final ringR = r * 0.6;
    stroke.strokeWidth = math.max(1.4, r * 0.075);
    final ring = Path()..addArc(Rect.fromCircle(center: Offset.zero, radius: ringR), -math.pi / 2, 2 * math.pi);
    _trace(canvas, ring, (draw / 0.55).clamp(0.0, 1.0), stroke);
    final bars = Path();
    for (final i in const [-1, 0, 1]) {
      final y = i * ringR * 0.42;
      final x = math.sqrt(ringR * ringR - y * y);
      bars
        ..moveTo(-x, y)
        ..quadraticBezierTo(0, y + ringR * 0.22, x, y)
        ..moveTo(y, -x)
        ..quadraticBezierTo(y + ringR * 0.22, 0, y, x);
    }
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: ringR)));
    stroke.strokeWidth = math.max(1.1, r * 0.05);
    _trace(canvas, bars, ((draw - 0.35) / 0.65).clamp(0.0, 1.0), stroke);
    canvas.restore();
  }

  void _trace(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    if (t >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_TundukPainter old) => old.draw != draw || old.rays != rays || old.color != color;
}

/// Появление знака: перо рисует түндүк, затем раскрываются лучи. Один раз;
/// reduce motion — сразу готовый знак.
class TundukIntro extends StatefulWidget {
  const TundukIntro({super.key, this.size = 120, this.delay = Duration.zero, this.semanticLabel, this.color});

  final double size;
  final Duration delay;
  final String? semanticLabel;
  final Color? color;

  @override
  State<TundukIntro> createState() => _TundukIntroState();
}

class _TundukIntroState extends State<TundukIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: BMotion.draw + widget.delay);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GameMotionScope.reduced(context)) {
      _c.value = 1;
    } else if (!_started) {
      _started = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = (BMotion.draw + widget.delay).inMilliseconds;
    final start = widget.delay.inMilliseconds / total;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = ((_c.value - start) / (1 - start)).clamp(0.0, 1.0);
        return TundukMark(
          size: widget.size,
          draw: Curves.easeInOutCubic.transform((t / 0.7).clamp(0.0, 1.0)),
          rays: ((t - 0.55) / 0.45).clamp(0.0, 1.0),
          color: widget.color,
          semanticLabel: widget.semanticLabel,
        );
      },
    );
  }
}
