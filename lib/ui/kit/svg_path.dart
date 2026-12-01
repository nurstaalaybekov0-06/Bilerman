import 'dart:math' as math;
import 'dart:ui';

/// Минимальный разбор SVG path-data (M L H V C S Q T A Z, абсолютные и относительные).
/// Нужен, чтобы иконки и орнамент из макета (кадры 09–11) жили как данные, а не картинки.
Path parseSvgPath(String d) {
  final path = Path();
  final tokens = RegExp(
    r'[MmLlHhVvCcSsQqTtAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?',
  ).allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  var cmd = '';
  var cur = Offset.zero;
  var start = Offset.zero;
  Offset? lastCtrl;

  /// Контрольная точка последней Q/T — для отражения в T (сцены макета: луг, холмы).
  Offset? lastQuad;

  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  bool flag() {
    // Флаги дуги могут идти слитно: «0 01» → «0», «0», «1».
    final t = tokens[i];
    if (t.length > 1 && (t.startsWith('0') || t.startsWith('1')) && !t.contains('.')) {
      tokens[i] = t.substring(1);
      return t[0] == '1';
    }
    i++;
    return t == '1';
  }

  while (i < tokens.length) {
    if (isCmd(tokens[i])) {
      cmd = tokens[i++];
    } else if (cmd.isEmpty) {
      i++;
      continue;
    }
    final rel = cmd == cmd.toLowerCase();
    Offset pt(double x, double y) => rel ? cur + Offset(x, y) : Offset(x, y);
    switch (cmd.toUpperCase()) {
      case 'M':
        cur = pt(n(), n());
        start = cur;
        path.moveTo(cur.dx, cur.dy);
        // Последующие пары после M — это L.
        cmd = rel ? 'l' : 'L';
        lastCtrl = null;
      case 'L':
        cur = pt(n(), n());
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'H':
        final x = n();
        cur = Offset(rel ? cur.dx + x : x, cur.dy);
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'V':
        final y = n();
        cur = Offset(cur.dx, rel ? cur.dy + y : y);
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'C':
        final c1 = pt(n(), n());
        final c2 = pt(n(), n());
        final e = pt(n(), n());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
      case 'S':
        final c1 = lastCtrl == null ? cur : cur * 2 - lastCtrl;
        final c2 = pt(n(), n());
        final e = pt(n(), n());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
      case 'Q':
        final c = pt(n(), n());
        final e = pt(n(), n());
        path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        lastCtrl = null;
        lastQuad = c;
        cur = e;
        continue;
      case 'T':
        final c = lastQuad == null ? cur : cur * 2 - lastQuad;
        final e = pt(n(), n());
        path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        lastCtrl = null;
        lastQuad = c;
        cur = e;
        continue;
      case 'A':
        final rx = n();
        final ry = n();
        final rot = n();
        final large = flag();
        final sweep = flag();
        final e = pt(n(), n());
        path.arcToPoint(e, radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: large, clockwise: sweep);
        lastCtrl = null;
        cur = e;
      case 'Z':
        path.close();
        cur = start;
        lastCtrl = null;
      default:
        i++;
    }
    // Любая команда, кроме Q/T (они делают continue), сбрасывает точку отражения для T.
    lastQuad = null;
  }
  return path;
}

/// Пунктир по пути (как stroke-dasharray в макете для ещё не полученных частей юрты).
Path dashPath(Path source, {double dash = 6, double gap = 5}) {
  final out = Path();
  for (final metric in source.computeMetrics()) {
    var d = 0.0;
    while (d < metric.length) {
      out.addPath(metric.extractPath(d, math.min(d + dash, metric.length)), Offset.zero);
      d += dash + gap;
    }
  }
  return out;
}
