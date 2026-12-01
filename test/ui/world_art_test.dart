import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilerman/ui/kit/world_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _AtlasBundle extends CachingAssetBundle {
  _AtlasBundle(this.picture);
  final ByteData picture;

  @override
  Future<ByteData> load(String key) async =>
      key == 'AssetManifest.bin' ? const StandardMessageCodec().encodeMessage(<String, Object?>{})! : picture;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Every educational horse, person and food ID has its own atlas cell', () {
    for (final (bank, field) in [('horse_colors', 'sample_image'), ('relatives', 'avatar'), ('ustukans', 'image')]) {
      final data = jsonDecode(File('assets/content/$bank.json').readAsStringSync()) as Map<String, dynamic>;
      final cells = <(String, int)>{};
      for (final item in data['items'] as List) {
        final path = item[field] as String;
        final art = WorldArt.replacement(path);
        expect(art, isNotNull, reason: path);
        expect(File(art!.asset).existsSync(), isTrue, reason: art.asset);
        expect(art.index, inInclusiveRange(0, art.columns * art.rows - 1));
        expect(cells.add((art.asset, art.index)), isTrue, reason: 'Duplicate visual for $path');
      }
    }
  });

  testWidgets('Atlas renders only its cell and switches cells on the same texture', (tester) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 20, 20), Paint()..color = const Color(0xFFFF0000));
    canvas.drawRect(const Rect.fromLTWH(20, 0, 20, 20), Paint()..color = const Color(0xFF0000FF));
    final picture = recorder.endRecording();
    final png = (await tester.runAsync(() async {
      final texture = await picture.toImage(40, 20);
      final bytes = (await texture.toByteData(format: ui.ImageByteFormat.png))!;
      texture.dispose();
      return bytes;
    }))!;
    picture.dispose();
    final bundle = _AtlasBundle(png);
    final boundaryKey = GlobalKey();

    Widget scene(int index) => DefaultAssetBundle(
      bundle: bundle,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox.square(
              dimension: 40,
              child: AtlasArt(ArtRegion('test-atlas.png', columns: 2, index: index)),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(scene(1));
    await tester.runAsync(
      () => precacheImage(AssetImage('test-atlas.png', bundle: bundle), boundaryKey.currentContext!),
    );
    await tester.pump();

    Future<List<int>> centerPixel() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      final offset = (20 * image.width + 20) * 4;
      final pixel = bytes.sublist(offset, offset + 4);
      image.dispose();
      return pixel;
    }

    expect(await tester.runAsync(centerPixel), [0, 0, 255, 255]);
    await tester.pumpWidget(scene(0));
    await tester.pump();
    expect(await tester.runAsync(centerPixel), [255, 0, 0, 255]);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
