import 'dart:ui' as ui;

import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget scene(int balance, {bool simple = false, bool reduced = false, double scale = 1}) => MaterialApp(
  theme: buildTheme(),
  locale: const Locale('ru'),
  supportedLocales: L10n.supportedLocales,
  localizationsDelegates: L10n.localizationsDelegates,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced, textScaler: TextScaler.linear(scale)),
    child: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: const ValueKey('snapshot'),
          child: RoundTopBar(
            title: 'Туугандар',
            subtitle: 'Уровень 1',
            balance: balance,
            simple: simple,
            onExit: () {},
          ),
        ),
      ),
    ),
  ),
);

double turns(WidgetTester tester) => tester.widget<ChukoIcon>(find.byType(ChukoIcon)).turns;

Future<List<int>> pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.descendant(of: find.byType(ChukoIcon), matching: find.byType(RepaintBoundary)),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
    image.dispose();
    return bytes;
  }))!;
}

void main() {
  testWidgets('credit is announced at once, the number runs up, chuko spins for 1.4s back to reference pixels', (
    tester,
  ) async {
    await tester.pumpWidget(scene(90));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(ChukoIcon));
      await precacheImage(const AssetImage(ChukoIcon.restAsset), context);
      if (!context.mounted) return;
      await precacheImage(const AssetImage(ChukoIcon.turntableAsset), context);
    });
    await tester.pumpAndSettle();
    final before = await pixels(tester);
    expect(before.any((channel) => channel != 0), isTrue, reason: 'the reference asset must actually render');
    final rect = tester.getRect(find.byType(ScoreChip));
    await tester.pumpWidget(scene(100));
    // Экранным читалкам — сразу настоящий баланс; на экране число «бежит» (docs/MOTION.md).
    expect(tester.getSemantics(find.byType(ScoreChip)).label, contains('100'));
    expect(find.text('Чүкө'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    final running = int.parse(tester.widget<Text>(find.byKey(const ValueKey('balance-text'))).data!);
    expect(running, inExclusiveRange(90, 100), reason: 'счётчик бежит, а не скачет');
    await tester.pump(const Duration(milliseconds: 550));
    expect(find.text('100'), findsOneWidget);
    expect(turns(tester), greaterThan(2));
    expect(turns(tester), lessThan(3));
    expect(await pixels(tester), isNot(equals(before)), reason: 'the turntable must show a different side');
    expect(tester.getRect(find.byType(ScoreChip)), rect);
    await tester.pump(const Duration(milliseconds: 701));
    expect(turns(tester), 3);
    expect(await pixels(tester), before);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('a burst updates every balance and queues only one additional spin', (tester) async {
    await tester.pumpWidget(scene(0));
    await tester.pumpWidget(scene(10));
    await tester.pump(const Duration(milliseconds: 400));
    final current = turns(tester);
    await tester.pumpWidget(scene(20));
    await tester.pumpWidget(scene(30));
    expect(turns(tester), current);
    expect(tester.getSemantics(find.byType(ScoreChip)).label, contains('30'));
    await tester.pump(const Duration(milliseconds: 1001));
    expect(find.text('30'), findsOneWidget);
    // The queued spin starts at the same front pose as the completed spin.
    expect(turns(tester) % 1, 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(turns(tester), greaterThan(0));
    await tester.pump(const Duration(milliseconds: 701));
    expect(turns(tester), 3);
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('spending and identical values never trigger a reward animation', (tester) async {
    await tester.pumpWidget(scene(100));
    await tester.pumpWidget(scene(80));
    await tester.pumpWidget(scene(80));
    expect(turns(tester), 0);
    expect(find.text('80'), findsOneWidget);
  });

  for (final system in [false, true]) {
    testWidgets('reducing motion stops an active spin and clears queued events (system=$system)', (tester) async {
      await tester.pumpWidget(scene(10));
      await tester.pumpWidget(scene(20));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(scene(30));
      await tester.pumpWidget(scene(40, simple: !system, reduced: system));
      expect(turns(tester), 0);
      expect(find.text('40'), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(scene(40));
      await tester.pump(const Duration(seconds: 3));
      expect(turns(tester), 0);
    });
  }

  testWidgets('large balance fits a 320px phone with large text and can be disposed while spinning', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(scene(99999999, scale: 2));
    await tester.pumpWidget(scene(100000000, scale: 2));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('100000000'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
