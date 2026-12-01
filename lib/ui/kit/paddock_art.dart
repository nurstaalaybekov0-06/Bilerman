import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A small stage built in perspective. The front gate is a separate layer so
/// horses stand behind the timber, rather than floating on a picture of a fence.
class PaddockArt extends StatefulWidget {
  const PaddockArt({super.key, required this.gate, required this.highlight, this.foreground = false});
  final double gate;
  final Color? highlight;
  final bool foreground;

  @override
  State<PaddockArt> createState() => _PaddockArtState();
}

class _PaddockArtState extends State<PaddockArt> {
  ImageStream? _stream;
  ImageInfo? _texture;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    final old = _texture;
    setState(() => _texture = info);
    old?.dispose();
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage(
      'assets/images/worlds/paddock.webp',
    ).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _texture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TimberPainter(
      gate: widget.gate,
      highlight: widget.highlight,
      foreground: widget.foreground,
      texture: _texture?.image,
    ),
    child: const SizedBox.expand(),
  );
}

class _TimberPainter extends CustomPainter {
  const _TimberPainter({required this.gate, required this.highlight, required this.foreground, this.texture});
  final double gate;
  final Color? highlight;
  final bool foreground;
  final ui.Image? texture;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 160, size.height / 160);
    if (foreground) {
      // Left and right fixed railings leave a working gate in the centre.
      _fence(canvas, const Offset(9, 137), const Offset(49, 141));
      _fence(canvas, const Offset(119, 141), const Offset(151, 137));
      final opening = Curves.easeInOutCubic.transform(gate);
      final hinge = const Offset(49, 141);
      final end = Offset(119 - opening * 47, 141 - opening * 29);
      _beam(canvas, hinge + const Offset(0, -29), end + const Offset(0, -29), 5);
      _beam(canvas, hinge + const Offset(0, -10), end + const Offset(0, -10), 5);
      _beam(canvas, hinge + const Offset(2, -12), end + const Offset(-2, -27), 3);
      _post(canvas, hinge);
      _post(canvas, const Offset(119, 141));
      canvas.drawCircle(end + const Offset(-3, -23), 1.7, Paint()..color = const Color(0xFFE6CC8B));
      _grass(canvas, 5, 147, 11);
      _grass(canvas, 145, 146, 7);
    } else {
      final earth = Path()
        ..moveTo(9, 143)
        ..lineTo(27, 74)
        ..lineTo(131, 74)
        ..lineTo(151, 143)
        ..quadraticBezierTo(80, 157, 9, 143)
        ..close();
      canvas.drawShadow(earth, const Color(0xFF182319), 7, false);
      canvas.drawPath(
        earth,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF75834A), Color(0xFFA8A16A), Color(0xFF888449)],
          ).createShader(const Rect.fromLTWH(9, 74, 142, 76)),
      );
      if (texture case final photo?) {
        canvas.save();
        canvas.clipPath(earth);
        canvas.drawImageRect(
          photo,
          Rect.fromLTWH(photo.width * .22, photo.height * .84, photo.width * .56, photo.height * .13),
          const Rect.fromLTWH(9, 74, 142, 76),
          Paint()..filterQuality = FilterQuality.medium,
        );
        canvas.restore();
      }
      // Scattered stones and clumps stay deterministic across frames.
      for (var i = 0; i < 42; i++) {
        final x = 24.0 + (i * 37 % 112);
        final y = 89.0 + (i * 19 % 51);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: i.isEven ? 2.2 : 1.3, height: 1),
          Paint()..color = i % 3 == 0 ? const Color(0x55E4D6A1) : const Color(0x44494E2B),
        );
      }
      if (highlight != null) {
        canvas.drawPath(earth, Paint()..color = highlight!.withValues(alpha: .24));
        canvas.drawPath(
          earth,
          Paint()
            ..color = highlight!
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      _fence(canvas, const Offset(27, 84), const Offset(131, 84));
      _fence(canvas, const Offset(27, 84), const Offset(9, 137));
      _fence(canvas, const Offset(131, 84), const Offset(151, 137));
      _grass(canvas, 27, 93, 8);
      _grass(canvas, 132, 91, 6);
    }
    canvas.restore();
  }

  void _fence(Canvas canvas, Offset a, Offset b) {
    _beam(canvas, a + const Offset(0, -28), b + const Offset(0, -28), 5.5);
    _beam(canvas, a + const Offset(0, -11), b + const Offset(0, -11), 5.5);
    _post(canvas, a);
    _post(canvas, b);
  }

  void _beam(Canvas canvas, Offset a, Offset b, double thickness) {
    final d = b - a;
    final length = d.distance;
    canvas.save();
    canvas.translate(a.dx, a.dy);
    canvas.rotate(math.atan2(d.dy, d.dx));
    final rect = Rect.fromLTWH(-2, -thickness / 2, length + 4, thickness);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.translate(0, 2), const Radius.circular(1)),
      Paint()..color = const Color(0x66332413),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD4AD74), Color(0xFF9C693A), Color(0xFF634024)],
          stops: [0, .35, 1],
        ).createShader(rect),
    );
    if (texture case final photo?) {
      canvas.drawImageRect(
        photo,
        Rect.fromLTWH(photo.width * .18, photo.height * .595, photo.width * .62, photo.height * .045),
        rect,
        Paint()
          ..color = const Color(0xDDFFFFFF)
          ..filterQuality = FilterQuality.medium,
      );
    }
    for (var i = 0; i < 3; i++) {
      final path = Path()
        ..moveTo(1, -thickness / 2 + 1 + i * 1.3)
        ..quadraticBezierTo(length * .4, -2 + i * 1.4, length - 1, -thickness / 2 + 1.2 + i * 1.3);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x553F2517)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .45,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset(length * .36, 0), width: 7, height: 2.3),
      Paint()
        ..color = const Color(0x66704728)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6,
    );
    for (final x in [3.0, length - 3]) {
      canvas.drawCircle(Offset(x, 0), .9, Paint()..color = const Color(0xFF3A3026));
      canvas.drawCircle(Offset(x - .2, -.3), .35, Paint()..color = const Color(0xFFDBCCAC));
    }
    canvas.restore();
  }

  void _post(Canvas canvas, Offset foot) {
    final rect = Rect.fromLTWH(foot.dx - 3.6, foot.dy - 36, 7.2, 39);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.translate(1.5, 1), const Radius.circular(1)),
      Paint()..color = const Color(0x66362417),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC49A5D), Color(0xFF97673C), Color(0xFF5D3D27)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    if (texture case final photo?) {
      canvas.drawImageRect(
        photo,
        Rect.fromLTWH(photo.width * .925, photo.height * .43, photo.width * .055, photo.height * .26),
        rect,
        Paint()
          ..color = const Color(0xDDFFFFFF)
          ..filterQuality = FilterQuality.medium,
      );
    }
    canvas.drawLine(
      rect.topLeft + const Offset(2, 3),
      rect.bottomLeft + const Offset(2.7, -2),
      Paint()
        ..color = const Color(0x887B502D)
        ..strokeWidth = .7,
    );
    final cap = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.center.dx, rect.top - 2)
      ..lineTo(rect.right, rect.top)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFFE1BD84));
  }

  void _grass(Canvas canvas, double x, double y, int count) {
    for (var i = 0; i < count; i++) {
      final dx = x + (i - count / 2) * 1.4;
      final height = 3.0 + i * 7 % 6;
      canvas.drawPath(
        Path()
          ..moveTo(dx, y)
          ..quadraticBezierTo(dx - 2, y - height / 2, dx + (i.isEven ? -2 : 2), y - height),
        Paint()
          ..color = i.isEven ? const Color(0xFF78834A) : const Color(0xFFB4B96B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_TimberPainter oldDelegate) =>
      oldDelegate.gate != gate ||
      oldDelegate.highlight != highlight ||
      oldDelegate.foreground != foreground ||
      oldDelegate.texture != texture;
}

/// Timber nameplates share the material of the paddock, with cream lettering.
class TimberPlaque extends StatelessWidget {
  const TimberPlaque({super.key, required this.child, this.highlighted = false});
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF805B3C), Color(0xFF493121)],
      ),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(
        color: highlighted ? const Color(0xFFFFD58A) : const Color(0xFFBD9360),
        width: highlighted ? 2 : 1,
      ),
      boxShadow: const [BoxShadow(color: Color(0x50322619), blurRadius: 5, offset: Offset(0, 3))],
    ),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5), child: child),
  );
}
