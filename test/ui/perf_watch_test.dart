import 'package:bilerman/data/store.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/ui/perf/perf_watch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Подменённый источник кадров: тест сам «присылает» длительности.
class FakeFrames {
  void Function(Iterable<Duration>)? listener;
  int subscriptions = 0;

  VoidCallback subscribe(void Function(Iterable<Duration>) onFrames) {
    subscriptions++;
    listener = onFrames;
    return () => listener = null;
  }

  void send(Duration frame, int count) => listener?.call(List.filled(count, frame));
}

void main() {
  testWidgets('REQ-4.9-09: в раунде долго < 30 кадров/с — предложение упрощённой графики, один раз', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    final frames = FakeFrames();
    await pumpApp(tester, s, location: '/game/tuugandar/play/1', frames: frames.subscribe);
    expect(frames.listener, isNotNull);
    // 4 с по 40 мс — ещё рано.
    frames.send(const Duration(milliseconds: 40), 100);
    await tester.pump();
    expect(find.text('Оюн жай иштеп жатат. Жөнөкөй графиканы күйгүзөсүңбү?'), findsNothing);
    frames.send(const Duration(milliseconds: 40), 30);
    await settle(tester);
    expect(find.text('Оюн жай иштеп жатат. Жөнөкөй графиканы күйгүзөсүңбү?'), findsOneWidget);
    expect(frames.listener, isNull, reason: 'после предложения наблюдение снято');
    final saved = await tester.runAsync(s.store.loadSettings);
    expect(saved!.perfPromptShown, isTrue);
    await tester.tap(find.text('Күйгүзүү'));
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(PerfWatch)));
    expect(container.read(settingsProvider).simpleGraphics, isTrue);
    expect((await tester.runAsync(s.store.loadSettings))!.simpleGraphics, isTrue);
  });

  testWidgets('REQ-4.9-09: плавные кадры — предложения нет', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    final frames = FakeFrames();
    await pumpApp(tester, s, location: '/game/jylkychy/play/1', frames: frames.subscribe);
    frames.send(const Duration(milliseconds: 12), 2000);
    await settle(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('REQ-4.9-09: уже предлагали или уже включено — не следим', (tester) async {
    setScreen(tester, const Size(390, 844));
    for (final settings in const [AppSettings(perfPromptShown: true), AppSettings(simpleGraphics: true)]) {
      final s = await loadTestServices(tester, seed: (st) => st.saveSettings(settings));
      final frames = FakeFrames();
      await pumpApp(tester, s, location: '/game/tuugandar/play/1', frames: frames.subscribe);
      expect(frames.subscriptions, 0);
    }
  });

  testWidgets('REQ-4.9-09: вне раунда (главный экран) не следим', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    final frames = FakeFrames();
    await pumpApp(tester, s, location: '/home', frames: frames.subscribe);
    expect(frames.subscriptions, 0);
  });
}
