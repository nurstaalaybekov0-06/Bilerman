@Tags(['review'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilerman/app/app.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/ui/perf/perf_watch.dart';
import 'package:bilerman/ui/perf/preload.dart';
import 'package:bilerman/audio/sfx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../ui/drag_games_test.dart' show debugOf, passLevel, source, target;

void main() {
  testWidgets('Export actual pasture, family tree and feast scenes', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    await loadAppFonts();
    final output = Directory('build/immersive_review')..createSync(recursive: true);
    final captureKey = GlobalKey();
    Future<void> open(AppServices services, String location) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: captureKey,
          child: ProviderScope(
            key: UniqueKey(),
            overrides: [
              servicesProvider.overrideWithValue(services),
              sfxProvider.overrideWithValue(const SilentSfx()),
              roundRngProvider.overrideWithValue(() => SplitMix64(1)),
              frameCostsProvider.overrideWithValue((_) => () {}),
              imagePreloadProvider.overrideWithValue((_, _) async {}),
            ],
            child: BilermanApp(initialLocation: location),
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> capture(String name) async {
      await loadVisibleArt(tester);
      final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final picture = await boundary.toImage(pixelRatio: 2);
        final data = await picture.toByteData(format: ui.ImageByteFormat.png);
        await File('${output.path}/$name.png').writeAsBytes(data!.buffer.asUint8List());
        picture.dispose();
      });
    }

    for (final game in ['jylkychy', 'tuugandar', 'dastorkon']) {
      final services = await loadTestServices(tester, locale: 'ru');
      await open(services, '/game/$game/play/1');
      await capture(game);
      expect(tester.takeException(), isNull);
    }
    final feast = debugOf<DastorkonScreen>(tester).debugController! as DastorkonRoundController;
    final slot = feast.currentDish.slots.first;
    final recipient = feast.currentDish.task.correctRecipients[feast.pieceIndex(slot)].first;
    await tester.tap(source(slot));
    await tester.pump();
    await tester.tap(target(recipient));
    await tester.pump();
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 45));
      await capture('serve-${i.toString().padLeft(2, '0')}');
      if (i == 3) await capture('serving');
    }
    await settle(tester);
    expect(feast.statusOf(slot), PieceStatus.given);

    final services = await loadTestServices(
      tester,
      locale: 'ru',
      seed: (store) async {
        await passLevel(store, GameId.jylkychy, 1);
        await passLevel(store, GameId.jylkychy, 2);
      },
    );
    await open(services, '/game/jylkychy/play/3?mode=catch');
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 90));
      await capture('walk-${i.toString().padLeft(2, '0')}');
    }
    final horses = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
    await tester.tap(source(horses.currentHerd.first));
    await tester.pump();
    expect(horses.isCaught(horses.currentHerd.first), isTrue);
    expect(find.byType(DragSource), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
