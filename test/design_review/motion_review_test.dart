@Tags(['review'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilerman/app/app.dart';
import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/perf/perf_watch.dart';
import 'package:bilerman/ui/perf/preload.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';

/// Export actual application frames, including entry, selection and feedback.
/// Run explicitly with --tags review; outputs stay in the ignored build folder.
void main() {
  testWidgets('Export five game animations for visual review', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    await loadAppFonts();
    final output = Directory('build/design_preview/frames')..createSync(recursive: true);
    var frame = 0;
    for (final game in ['jylkychy', 'tuugandar', 'malchy', 'chechen', 'dastorkon']) {
      final services = await loadTestServices(tester, locale: 'ru');
      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: capture,
          child: ProviderScope(
            key: UniqueKey(),
            overrides: [
              servicesProvider.overrideWithValue(services),
              sfxProvider.overrideWithValue(const SilentSfx()),
              roundRngProvider.overrideWithValue(() => SplitMix64(1)),
              frameCostsProvider.overrideWithValue((_) => () {}),
              imagePreloadProvider.overrideWithValue((_, _) async {}),
            ],
            child: BilermanApp(initialLocation: '/game/$game/play/1'),
          ),
        ),
      );
      for (var i = 0; i < 70; i++) {
        if (i == 20 && find.byType(DragSource).evaluate().isNotEmpty) {
          await tester.tap(find.byType(DragSource).first);
        }
        if (i == 42) {
          if (find.byType(DropTarget).evaluate().isNotEmpty) {
            await tester.tap(find.byType(DropTarget).first);
          } else if (find.byType(AnswerTile).evaluate().isNotEmpty) {
            await tester.tap(find.byType(AnswerTile).first);
          }
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
        final boundary = capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final path = '${output.path}/${frame.toString().padLeft(4, '0')}.png';
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(path).writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
        frame++;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
