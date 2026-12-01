import 'dart:math' as math;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'game_visuals.dart';

/// Юрта одной линией: шесть частей — кереге (решётка стен), уук (жерди купола),
/// эшик (дверь), туурдук (войлочное покрытие), чий (циновка) и түндүк (венец).
/// Собранные части — чернилами, недостающие — светлым «чертежом». При появлении
/// собранные части дорисовываются пером по очереди; [fresh] — новая часть, красным.
class YurtLine extends StatefulWidget {
  const YurtLine({
    super.key,
    required this.parts,
    this.fresh,
    this.height = 150,
    this.animate = true,
    this.semanticLabel,
  });

  final Set<YurtPart> parts;
  final YurtPart? fresh;
  final double height;
  final bool animate;
  final String? semanticLabel;

  @override
  State<YurtLine> createState() => _YurtLineState();
}

class _YurtLineState extends State<YurtLine> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  bool _started = false;

  void _play() {
    final drawn = widget.parts.length;
    if (!widget.animate || drawn == 0 || GameMotionScope.reduced(context)) {
      _c.value = 1;
      return;
    }
    _c.duration = Duration(milliseconds: 500 + 380 * drawn);
    _c.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    } else if (GameMotionScope.reduced(context)) {
      _c.value = 1;
    }
  }

  @override
  void didUpdateWidget(YurtLine old) {
    super.didUpdateWidget(old);
    if (old.parts.length != widget.parts.length || old.fresh != widget.fresh) _play();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final art = SizedBox(
      height: widget.height,
      width: widget.height * YurtPainter.aspect,
      child: CustomPaint(
        painter: YurtPainter(
          parts: widget.parts,
          fresh: widget.fresh,
          progress: _c,
          ink: c.ink,
          blueprint: c.border,
          accent: c.brand,
        ),
      ),
    );
    return widget.semanticLabel == null
        ? ExcludeSemantics(child: art)
        : Semantics(label: widget.semanticLabel, image: true, child: art);
  }
}

class YurtPainter extends CustomPainter {
  YurtPainter({
    required this.parts,
    required this.fresh,
    required this.progress,
    required this.ink,
    required this.blueprint,
    required this.accent,
  }) : super(repaint: progress);

  final Set<YurtPart> parts;
  final YurtPart? fresh;
  final Animation<double> progress;
  final Color ink;
  final Color blueprint;
  final Color accent;

  /// Рисунок в поле 220×150.
  static const _w = 220.0;
  static const _h = 150.0;
  static const aspect = _w / _h;

  static final Map<YurtPart, Path> _paths = {for (final p in YurtPart.values) p: _build(p)};

  /// Порядок «строительства»: как ставят юрту.
  static const order = [
    YurtPart.kerege,
    YurtPart.eshik,
    YurtPart.uuk,
    YurtPart.tunduk,
    YurtPart.chiy,
    YurtPart.tuurduk,
  ];

  static Path _build(YurtPart part) {
    const wallTop = 90.0;
    const ground = 140.0;
    const left = 30.0;
    const right = 190.0;
    const doorL = 98.0;
    const doorR = 122.0;
    const crown = Offset(110, 32);
    const crownR = 13.0;
    final p = Path();
    void seg(Offset a, Offset b) {
      p
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }

    // Отрезок, обрезанный по стене и без двери.
    void wallSeg(Offset a, Offset b) {
      final pieces = <(double, double)>[];
      double tx(double x) => (x - a.dx) / (b.dx - a.dx);
      final t0 = math.max(0.0, math.min(tx(left), tx(right)));
      final t1 = math.min(1.0, math.max(tx(left), tx(right)));
      if (t1 <= t0) return;
      final d0 = tx(doorL);
      final d1 = tx(doorR);
      final lo = math.min(d0, d1);
      final hi = math.max(d0, d1);
      if (hi <= t0 || lo >= t1) {
        pieces.add((t0, t1));
      } else {
        if (lo > t0) pieces.add((t0, lo));
        if (hi < t1) pieces.add((hi, t1));
      }
      for (final (s, e) in pieces) {
        seg(Offset.lerp(a, b, s)!, Offset.lerp(a, b, e)!);
      }
    }

    switch (part) {
      case YurtPart.kerege:
        // Решётка крест-накрест: шаг 14, наклон 45°.
        const h = ground - wallTop;
        for (var x0 = left - h; x0 < right; x0 += 20) {
          wallSeg(Offset(x0, wallTop), Offset(x0 + h, ground));
          wallSeg(Offset(x0, ground), Offset(x0 + h, wallTop));
        }
        seg(const Offset(left, wallTop), const Offset(doorL, wallTop));
        seg(const Offset(doorR, wallTop), const Offset(right, wallTop));
      case YurtPart.uuk:
        // Жерди от верха стены к венцу, чуть выгнутые.
        const n = 11;
        for (var i = 0; i < n; i++) {
          final x = left + (right - left) * i / (n - 1);
          final a = (165 - 150 * i / (n - 1)) * math.pi / 180;
          final end = crown + Offset(math.cos(a), math.sin(a)) * crownR;
          final start = Offset(x, wallTop);
          final mid = Offset.lerp(start, end, 0.5)! + Offset(0, -6 * (1 - ((i - 5).abs() / 5)));
          p
            ..moveTo(start.dx, start.dy)
            ..quadraticBezierTo(mid.dx, mid.dy - 4, end.dx, end.dy);
        }
      case YurtPart.eshik:
        p.addRRect(RRect.fromLTRBR(doorL, 104, doorR, ground, const Radius.circular(2)));
        seg(const Offset(110, 104), const Offset(110, ground));
        // Ромб-ою над дверью.
        p
          ..moveTo(110, 94)
          ..lineTo(114, 98)
          ..lineTo(110, 102)
          ..lineTo(106, 98)
          ..close();
      case YurtPart.tuurduk:
        // Войлочная оболочка: силуэт купола и стен.
        p
          ..moveTo(24, ground)
          ..lineTo(24, wallTop + 2)
          ..quadraticBezierTo(40, 50, crown.dx - crownR - 2, crown.dy + 4)
          ..moveTo(196, ground)
          ..lineTo(196, wallTop + 2)
          ..quadraticBezierTo(180, 50, crown.dx + crownR + 2, crown.dy + 4);
        // Тесьма по верху стены.
        p
          ..moveTo(24, wallTop + 2)
          ..lineTo(doorL - 4, wallTop + 2)
          ..moveTo(doorR + 4, wallTop + 2)
          ..lineTo(196, wallTop + 2);
      case YurtPart.chiy:
        // Циновка из тростника по низу стен.
        for (var x = left + 2; x < right; x += 5) {
          if (x > doorL - 3 && x < doorR + 3) continue;
          seg(Offset(x, 118), Offset(x, ground));
        }
        seg(const Offset(left, 118), const Offset(doorL - 3, 118));
        seg(const Offset(doorR + 3, 118), const Offset(right, 118));
      case YurtPart.tunduk:
        p.addOval(Rect.fromCircle(center: crown, radius: crownR));
        for (final k in const [-1.0, 1.0]) {
          final d = k * crownR * 0.42;
          final x = math.sqrt(crownR * crownR - d * d);
          p
            ..moveTo(crown.dx - x, crown.dy + d)
            ..quadraticBezierTo(crown.dx, crown.dy + d + crownR * 0.25, crown.dx + x, crown.dy + d)
            ..moveTo(crown.dx + d, crown.dy - x)
            ..quadraticBezierTo(crown.dx + d + crownR * 0.25, crown.dy, crown.dx + d, crown.dy + x);
        }
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / _w, size.height / _h);
    canvas.translate((size.width - _w * s) / 2, (size.height - _h * s) / 2);
    canvas.scale(s);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Земля.
    canvas.drawLine(
      const Offset(8, 140),
      const Offset(212, 140),
      stroke
        ..color = blueprint
        ..strokeWidth = 1.4 / s * 1.2,
    );
    // Чертёж недостающих частей.
    for (final part in order) {
      if (parts.contains(part)) continue;
      canvas.drawPath(
        _paths[part]!,
        stroke
          ..color = blueprint
          ..strokeWidth = 1.0,
      );
    }
    // Собранные части — пером, по очереди.
    final earned = [
      for (final p in order)
        if (parts.contains(p)) p,
    ];
    final t = progress.value;
    final each = earned.isEmpty ? 1.0 : 1.0 / earned.length;
    for (final (i, part) in earned.indexed) {
      final k = ((t - i * each) / each).clamp(0.0, 1.0);
      if (k <= 0) continue;
      stroke
        ..color = part == fresh ? accent : ink
        ..strokeWidth = switch (part) {
          YurtPart.tunduk || YurtPart.tuurduk => 1.8,
          YurtPart.kerege || YurtPart.chiy => 1.0,
          _ => 1.3,
        };
      final path = _paths[part]!;
      if (k >= 1) {
        canvas.drawPath(path, stroke);
        continue;
      }
      final metrics = path.computeMetrics().toList();
      final total = metrics.fold<double>(0, (a, m) => a + m.length);
      var left = total * Curves.easeInOut.transform(k);
      for (final m in metrics) {
        if (left <= 0) break;
        final len = math.min(left, m.length);
        canvas.drawPath(m.extractPath(0, len), stroke);
        left -= len;
      }
    }
  }

  @override
  bool shouldRepaint(YurtPainter old) =>
      old.parts != parts ||
      old.fresh != fresh ||
      old.progress != progress ||
      old.ink != ink ||
      old.blueprint != blueprint ||
      old.accent != accent;
}
