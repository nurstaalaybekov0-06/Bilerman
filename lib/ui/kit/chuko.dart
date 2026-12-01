import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A turntable of distinct views, never a transformed flat image. Phase zero
/// always uses the separate reference cutout, including both animation ends.
class ChukoIcon extends StatefulWidget {
  const ChukoIcon({super.key, this.size = 32, this.turns = 0});

  final double size;
  final double turns;
  static const restAsset = 'assets/images/chuko/rest.png';
  static const turntableAsset = 'assets/images/chuko/turntable.png';

  @override
  State<ChukoIcon> createState() => _ChukoIconState();
}

class _ChukoIconState extends State<ChukoIcon> {
  ImageStream? _restStream;
  ImageStream? _atlasStream;
  ImageInfo? _rest;
  ImageInfo? _atlas;
  late final _restListener = ImageStreamListener((info, _) {
    _rest?.dispose();
    setState(() => _rest = info);
  });
  late final _atlasListener = ImageStreamListener((info, _) {
    _atlas?.dispose();
    setState(() => _atlas = info);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restStream != null) return;
    final configuration = createLocalImageConfiguration(context);
    _restStream = const AssetImage(ChukoIcon.restAsset).resolve(configuration)..addListener(_restListener);
    _atlasStream = const AssetImage(ChukoIcon.turntableAsset).resolve(configuration)..addListener(_atlasListener);
  }

  @override
  void dispose() {
    _restStream?.removeListener(_restListener);
    _atlasStream?.removeListener(_atlasListener);
    _rest?.dispose();
    _atlas?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: ChukoPainter(rest: _rest?.image, atlas: _atlas?.image, turns: widget.turns),
        ),
      ),
    ),
  );
}

class ChukoPainter extends CustomPainter {
  const ChukoPainter({required this.rest, required this.atlas, required this.turns});

  final ui.Image? rest;
  final ui.Image? atlas;
  final double turns;

  // Trimmed source rectangles measured in the 1254px atlas. The generated
  // views are not perfectly aligned to its nominal grid; using the real bounds
  // prevents neighbouring fragments and keeps the rotation pivot stationary.
  static const _frames = [
    Rect.fromLTRB(20, 68, 216, 210),
    Rect.fromLTRB(230, 68, 427, 210),
    Rect.fromLTRB(445, 66, 636, 210),
    Rect.fromLTRB(655, 66, 840, 210),
    Rect.fromLTRB(866, 69, 1044, 213),
    Rect.fromLTRB(1074, 68, 1244, 214),
    Rect.fromLTRB(34, 266, 204, 420),
    Rect.fromLTRB(247, 264, 406, 423),
    Rect.fromLTRB(460, 263, 606, 425),
    Rect.fromLTRB(672, 263, 812, 427),
    Rect.fromLTRB(879, 262, 1016, 428),
    Rect.fromLTRB(1089, 261, 1224, 428),
    Rect.fromLTRB(52, 463, 193, 631),
    Rect.fromLTRB(252, 464, 401, 631),
    Rect.fromLTRB(456, 464, 612, 630),
    Rect.fromLTRB(661, 465, 826, 630),
    Rect.fromLTRB(866, 469, 1037, 629),
    Rect.fromLTRB(1071, 469, 1245, 626),
    Rect.fromLTRB(21, 686, 212, 837),
    Rect.fromLTRB(234, 689, 423, 838),
    Rect.fromLTRB(444, 685, 630, 841),
    Rect.fromLTRB(656, 681, 839, 843),
    Rect.fromLTRB(865, 679, 1044, 844),
    Rect.fromLTRB(1076, 676, 1245, 844),
    Rect.fromLTRB(34, 877, 203, 1050),
    Rect.fromLTRB(251, 874, 405, 1050),
    Rect.fromLTRB(465, 874, 609, 1051),
    Rect.fromLTRB(675, 876, 814, 1053),
    Rect.fromLTRB(874, 877, 1012, 1054),
    Rect.fromLTRB(1074, 877, 1213, 1054),
    Rect.fromLTRB(32, 1078, 210, 1241),
    Rect.fromLTRB(241, 1077, 421, 1241),
    Rect.fromLTRB(451, 1078, 631, 1241),
    Rect.fromLTRB(652, 1078, 841, 1230),
    Rect.fromLTRB(855, 1079, 1046, 1228),
    Rect.fromLTRB(1056, 1085, 1247, 1228),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (rest == null) return;
    final phase = (turns % 1) * 36;
    canvas.saveLayer(Offset.zero & size, Paint());
    if (phase == 0 || atlas == null) {
      _frame(canvas, size, 0, 1);
      canvas.restore();
      return;
    }
    final frame = phase.floor();
    final mix = phase - frame;
    // Add premultiplied images in an isolated layer: interpolated edges remain
    // transparent, and frame 35 blends continuously into the reference pose.
    _frame(canvas, size, frame, 1 - mix);
    _frame(canvas, size, (frame + 1) % 36, mix);
    canvas.restore();
  }

  void _frame(Canvas canvas, Size size, int index, double opacity) {
    if (opacity == 0) return;
    final image = index == 0 ? rest! : atlas!;
    final Rect source;
    final Rect target;
    if (index == 0) {
      source = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
      final width = size.width * _frames.first.width / 209;
      target = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: width,
        height: width * image.height / image.width,
      );
    } else {
      source = _frames[index];
      target = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: source.width * size.width / 209,
        height: source.height * size.width / 209,
      );
    }
    canvas.drawImageRect(
      image,
      source,
      target,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..blendMode = BlendMode.plus,
    );
  }

  @override
  bool shouldRepaint(ChukoPainter oldDelegate) =>
      oldDelegate.turns != turns || oldDelegate.rest != rest || oldDelegate.atlas != atlas;
}
