import 'package:flutter/material.dart';

import 'svg_path.dart';

/// Линейные иконки макета (`D.icons`, сетка 24×24, линия 1,8, скруглённые концы).
/// Многоцветные (звезда, пиала, логотип) — в `vector_art.dart`; цветные иллюстрации
/// (лошадь, овца, юрта) — растр из макета (`art.dart`).
enum BIcon {
  // ── набор макета ─────────────────────────────────────────────────────────
  home(['M3 11 12 3l9 8v10h-6v-7H9v7H3Z']),
  family(['M2 21v-3a6 6 0 0 1 12 0v3m2-7a5 5 0 0 1 6 5v2'], circles: [(8, 8, 3), (17, 9, 2.5)]),
  cup(['M7 3h10v7a5 5 0 0 1-10 0Zm10 2h4v3a4 4 0 0 1-4 4M7 5H3v3a4 4 0 0 0 4 4m5 3v5m-5 1h10']),
  bulb(['M8 16v-2a6 6 0 1 1 8 0v2Zm1 3h6m-5 3h4M12 1v1M2 7l2 1m18-1-2 1']),
  timer(['M9 2h6m-3 0v4m0 8 3-4m4-5 2-2'], circles: [(12, 14, 8)]),
  bolt(['m14 2-9 12h6l-1 8 9-12h-6Z']),
  check(['m5 12 4 4L19 6']),
  cross(['m6 6 12 12M18 6 6 18']),
  lock(['M8 10V6a4 4 0 0 1 8 0v4m-4 4v3'], rects: [(5, 10, 14, 11, 3)]),
  settings(
    [
      'm10 2 4 0 .7 3 2.3 1 2.6-1.5 2 3.5-2 2v4l2 2-2 3.5-2.6-1.5-2.3 1-.7 3h-4l-.7-3-2.3-1-2.6 1.5-2-3.5 2-2v-4l-2-2 2-3.5L7 6l2.3-1Z',
    ],
    circles: [(12, 12, 3)],
  ),
  profile(['M4 22v-3a8 8 0 0 1 16 0v3'], circles: [(12, 7, 4)]),
  chart(['M4 3v18h17M8 17v-6m5 6V7m5 10v-4']),
  sound(['M3 9h4l5-5v16l-5-5H3Zm13-2a7 7 0 0 1 0 10m3-13a11 11 0 0 1 0 16']),
  back(['m15 4-8 8 8 8']),
  heart(['M12 21 3 12C-3 5 7-1 12 6 17-1 27 5 21 12Z']),
  quote(['M10 5H4v7h5c0 4-2 5-5 6m16-13h-6v7h5c0 4-2 5-5 6']),

  /// Шеврон карточки игры (Icon/back, отражённый).
  forward(['m9 4 8 8-8 8']),
  repeat(['M20 9a8 8 0 0 0-14-3L3 9m0-6v6h6m-5 6a8 8 0 0 0 14 3l3-3m0 6v-6h-6']),
  star(['m12 2 3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1Z']),

  // ── части юрты (`D.parts`) ───────────────────────────────────────────────
  kerege(['M3 4 20 21M3 12l9 9M11 3l10 10M21 4 4 21m17-9-9 9M13 3 3 13']),
  uuk(['M3 21 6 8l6-5 6 5 3 13M8 20l2-13m6 13L14 7']),
  eshik(['M5 22V3h14v19M12 3v19m-3-9h1m4 0h1']),
  tuurduk(['M3 5h18v16H3ZM3 9h18M7 5v16m10-16v16']),
  chiy(['M4 3v18m4-18v18m4-18v18m4-18v18m4-18v18M2 8h20M2 16h20']);

  const BIcon(this.paths, {this.circles = const [], this.rects = const []});

  final List<String> paths;
  final List<(double, double, double)> circles;
  final List<(double, double, double, double, double)> rects;
}

final Map<BIcon, Path> _cache = {};

Path _pathFor(BIcon icon) => _cache.putIfAbsent(icon, () {
  final p = Path();
  for (final d in icon.paths) {
    p.addPath(parseSvgPath(d), Offset.zero);
  }
  for (final (cx, cy, r) in icon.circles) {
    p.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
  }
  for (final (x, y, w, h, r) in icon.rects) {
    p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));
  }
  return p;
});

/// Иконка набора. Цвет по умолчанию — цвет текста (`IconTheme`), линия 1,8 как в макете.
class BIconView extends StatelessWidget {
  const BIconView(this.icon, {super.key, this.size = 24, this.color, this.strokeWidth = 1.8, this.semanticLabel});

  final BIcon icon;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.black;
    final view = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _IconPainter(icon, c, strokeWidth)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: view);
    return Semantics(label: semanticLabel, image: true, child: view);
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color, this.strokeWidth);

  final BIcon icon;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawPath(_pathFor(icon), paint);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
