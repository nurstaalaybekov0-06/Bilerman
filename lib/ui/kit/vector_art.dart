import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'svg_path.dart';

/// Слой простого векторного рисунка макета: путь с заливкой и/или обводкой.
@immutable
class VectorLayer {
  const VectorLayer(this.d, {this.fill, this.stroke, this.width = 0, this.circle});

  /// Окружность (cx, cy, r) вместо пути.
  const VectorLayer.circle(double cx, double cy, double r, {this.fill, this.stroke, this.width = 0})
    : d = '',
      circle = (cx, cy, r);

  final String d;
  final (double, double, double)? circle;
  final Color? fill;
  final Color? stroke;
  final double width;
}

final Map<String, Path> _paths = {};

Path _path(VectorLayer l) {
  final c = l.circle;
  if (c != null) return Path()..addOval(Rect.fromCircle(center: Offset(c.$1, c.$2), radius: c.$3));
  return _paths.putIfAbsent(l.d, () => parseSvgPath(l.d));
}

/// Многоцветный значок из нескольких слоёв в своём viewBox (логотип, звезда, пиала).
class VectorArt extends StatelessWidget {
  const VectorArt({super.key, required this.layers, required this.viewBox, required this.size, this.semanticLabel});

  final List<VectorLayer> layers;
  final Size viewBox;
  final Size size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final view = SizedBox.fromSize(
      size: size,
      child: CustomPaint(painter: _VectorPainter(layers, viewBox)),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: view)
        : Semantics(label: semanticLabel, image: true, child: view);
  }
}

class _VectorPainter extends CustomPainter {
  _VectorPainter(this.layers, this.viewBox);

  final List<VectorLayer> layers;
  final Size viewBox;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / viewBox.width, size.height / viewBox.height);
    final paint = Paint()
      ..isAntiAlias = true
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final l in layers) {
      final p = _path(l);
      if (l.fill != null) {
        canvas.drawPath(
          p,
          paint
            ..style = PaintingStyle.fill
            ..color = l.fill!,
        );
      }
      if (l.stroke != null) {
        canvas.drawPath(
          p,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = l.width
            ..color = l.stroke!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_VectorPainter old) => old.layers != layers || old.viewBox != viewBox;
}

const _c = BColors();

/// Логотип Түндүк одной линией: красное кольцо и переплёт.
class LogoTunduk extends StatelessWidget {
  const LogoTunduk({super.key, this.size = 72, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  static final layers = [
    VectorLayer.circle(48, 48, 34, stroke: _c.brand, width: 5),
    VectorLayer('M20 36q28 10 56 0M16 48q32 10 64 0M20 60q28 10 56 0', stroke: _c.brand, width: 3.5),
    VectorLayer('M36 20q10 28 0 56M48 16q10 32 0 64M60 20q10 28 0 56', stroke: _c.brand, width: 3.5),
  ];

  @override
  Widget build(BuildContext context) =>
      VectorArt(layers: layers, viewBox: const Size(96, 96), size: Size.square(size), semanticLabel: semanticLabel);
}

/// Звезда баланса (Icon/star): золото с тёмной обводкой.
class StarMark extends StatelessWidget {
  const StarMark({super.key, this.size = 24});

  final double size;

  static final layers = [
    VectorLayer('m12 2 3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1Z', fill: _c.gold, stroke: _c.ink, width: 1.2),
  ];

  @override
  Widget build(BuildContext context) => VectorArt(layers: layers, viewBox: const Size(24, 24), size: Size.square(size));
}

/// Пиала (Icon/tea): иконка «Чечен», «Дасторкон» и аватар «пиала».
class TeaMark extends StatelessWidget {
  const TeaMark({super.key, this.size = 24});

  final double size;

  static final layers = [
    VectorLayer('M3 9h18l-3 9H6Z', fill: _c.sky),
    VectorLayer('M5 12h14m-9-7Q8 3 10 1m4 4q-2-2 0-4', stroke: _c.ink, width: 1.5),
  ];

  @override
  Widget build(BuildContext context) => VectorArt(layers: layers, viewBox: const Size(24, 24), size: Size.square(size));
}

/// Полоса ою (Ою/Полоса): мотив «кочкор мүйүз» шагом 64 по ширине.
/// Текст поверх ою не кладём (ТЗ 4.7) — полоса только декоративная.
class OrnamentBand extends StatelessWidget {
  const OrnamentBand({super.key, this.height = 38, this.color});

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BandPainter(color ?? _c.sky)),
    ),
  );
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.color);

  final Color color;
  static final _motif = parseSvgPath(
    'M32 30V12C32 0 12 1 12 14c0 10 14 12 14 1M32 30V12C32 0 52 1 52 14c0 10-14 12-14 1M9 32h46',
  );

  @override
  void paint(Canvas canvas, Size size) {
    // viewBox 384×40 — шесть мотивов шагом 64; вписываем как preserveAspectRatio="meet".
    final s = (size.width / 384) < (size.height / 40) ? size.width / 384 : size.height / 40;
    canvas.translate((size.width - 384 * s) / 2, (size.height - 40 * s) / 2);
    canvas.scale(s);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(i * 64.0, 0);
      canvas.drawPath(_motif, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.color != color;
}
