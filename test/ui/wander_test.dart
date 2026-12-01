import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:bilerman/ui/kit/horse_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, dragTo, passLevel, source, target;

JylkychyRoundController ctl(WidgetTester t) => debugOf<JylkychyScreen>(t).debugController! as JylkychyRoundController;

Future<void> openL3(WidgetTester tester, {bool simple = false, Size size = const Size(390, 844)}) async {
  setScreen(tester, size);
  final s = await loadTestServices(
    tester,
    seed: (st) async {
      await passLevel(st, GameId.jylkychy, 1);
      await passLevel(st, GameId.jylkychy, 2);
      if (simple) await st.saveSettings(const AppSettings(simpleGraphics: true));
    },
  );
  await pumpApp(tester, s, location: '/game/jylkychy/play/3?mode=catch');
}

Map<int, Offset> positions(WidgetTester tester) => {
  for (final s in ctl(tester).currentHerd) s: tester.getTopLeft(source(s)),
};

void main() {
  testWidgets('REQ-4.8-38: на L3 лошади табуна медленно бродят', (tester) async {
    await openL3(tester);
    final c = ctl(tester);
    expect(c.wandering, isTrue);
    final before = positions(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();
    final after = positions(tester);
    final moved = [
      for (final s in c.currentHerd)
        if ((after[s]! - before[s]!).distance > 1) s,
    ];
    expect(moved, isNotEmpty, reason: 'хотя бы одна лошадь сдвинулась');
    // «Медленно»: за 16 мс лошадь смещается не больше чем на пару пикселей.
    final a = positions(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final b = positions(tester);
    for (final s in c.currentHerd) {
      expect((b[s]! - a[s]!).distance, lessThan(3));
    }
  });

  testWidgets('REQ-4.8-38: непойманную лошадь не утащить — подсказка; поймал касанием — стоит и перетаскивается', (
    tester,
  ) async {
    await openL3(tester);
    final c = ctl(tester);
    final slot = c.currentHerd.first;
    final pen = c.horses[slot].horseColor;
    // Жест по непойманной лошади: подсказка видна сразу (держится 2 с, пока лошадь бродит).
    final g = await tester.startGesture(tester.getCenter(source(slot)));
    await tester.pump();
    await g.moveTo(tester.getCenter(target(pen)));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(c.statusOf(slot), HorseStatus.meadow);
    expect(find.text('Адегенде басып карма'), findsOneWidget);
    // Поймать касанием: лошадь останавливается точно на месте касания.
    final caughtAt = tester.getTopLeft(source(slot));
    await tester.tap(source(slot));
    await tester.pump();
    expect(tester.getTopLeft(source(slot)), caughtAt);
    expect(c.isCaught(slot), isTrue);
    final at = tester.getTopLeft(source(slot));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(source(slot)), at);
    await dragTo(tester, source(slot), target(pen));
    expect(c.statusOf(slot), HorseStatus.placed);
  });

  testWidgets('REQ-4.8-38 / REQ-4.3-07: поймать касанием, затем тап по загону', (tester) async {
    await openL3(tester, size: const Size(360, 640));
    final c = ctl(tester);
    final slot = c.currentHerd.last;
    await tester.tap(source(slot));
    await tester.pump();
    await tester.tap(target(c.horses[slot].horseColor));
    await settle(tester);
    expect(c.statusOf(slot), HorseStatus.placed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REQ-4.8-38 / REQ-4.9-08: упрощённая графика — лошади стоят, ловить всё равно нужно', (tester) async {
    await openL3(tester, simple: true);
    final c = ctl(tester);
    final before = positions(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(positions(tester), before);
    expect(c.isCaught(c.currentHerd.first), isFalse);
  });

  testWidgets('REQ-4.8-38: на L2 лошади не бродят и тащатся сразу', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.jylkychy, 1));
    await pumpApp(tester, s, location: '/game/jylkychy/play/2');
    final c = ctl(tester);
    expect(c.wandering, isFalse);
    final slot = c.currentHerd.first;
    await dragTo(tester, source(slot), target(c.horses[slot].horseColor));
    expect(c.statusOf(slot), HorseStatus.placed);
  });

  testWidgets('REQ-4.8-38 / REQ-4.9-10: пойманная лошадь стоит, пока её несут и после промаха', (tester) async {
    await openL3(tester);
    final c = ctl(tester);
    final slot = c.currentHerd.first;
    await tester.tap(source(slot));
    await tester.pump();
    final at = tester.getTopLeft(source(slot));
    final g = await tester.startGesture(tester.getCenter(source(slot)));
    await tester.pump();
    await g.moveBy(const Offset(0, -40));
    await tester.pump(const Duration(milliseconds: 800));
    // На месте остаётся «тень» лошади — она не бродит, пока предмет в руке.
    expect(tester.getTopLeft(source(slot)), at);
    await g.up();
    await settle(tester);
    // Отпустили мимо — лошадь вернулась и по-прежнему поймана (не убегает).
    expect((c.statusOf(slot), c.isCaught(slot)), (HorseStatus.meadow, true));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(tester.getTopLeft(source(slot)), at);
  });

  testWidgets('REQ-4.9-07: свёрнутое приложение — табун не бродит, кадры не планируются', (tester) async {
    await openL3(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    final before = positions(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(positions(tester), before);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(positions(tester), isNot(before), reason: 'после возврата снова бродят');
  });

  testWidgets('REQ-4.8-38 / REQ-4.7-09 (ревью Фазы 7): на 360×640 бродящие лошади не перекрывают друг друга', (
    tester,
  ) async {
    await openL3(tester, size: const Size(360, 640));
    final c = ctl(tester);
    for (var step = 0; step < 40; step++) {
      await tester.pump(const Duration(milliseconds: 250));
      final rects = [for (final s in c.currentHerd) tester.getRect(source(s))];
      for (var i = 0; i < rects.length; i++) {
        expect(rects[i].width, greaterThanOrEqualTo(64));
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].intersect(rects[j]).width, lessThanOrEqualTo(0.5), reason: 'шаг $step: $i и $j');
        }
      }
    }
  });

  testWidgets('Бродящая лошадь останавливается пощипать траву: стоит, голова к траве, взгляд — куда шла', (
    tester,
  ) async {
    await openL3(tester);
    final c = ctl(tester);
    final slot = c.currentHerd.first;
    HorseArt art() => tester.widget<HorseArt>(find.descendant(of: source(slot), matching: find.byType(HorseArt)));
    // Период 6 с: первый отрезок — шаг вправо, затем остановка на 2,1…3,0 с.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(art().walkPhase, isNotNull, reason: 'идёт');
    expect(art().facingRight, isTrue);
    await tester.pump(const Duration(milliseconds: 1300));
    final a = tester.getTopLeft(source(slot));
    expect(art().walkPhase, isNull, reason: 'стоит — ноги не перебирают');
    expect(art().graze, greaterThan(0.5), reason: 'щиплет траву');
    expect(art().facingRight, isTrue, reason: 'смотрит туда, куда шла');
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(source(slot)), a, reason: 'на остановке не скользит');
    // После остановки снова идёт и поднимает голову.
    await tester.pump(const Duration(milliseconds: 600));
    expect(art().walkPhase, isNotNull);
    expect(art().graze, 0);
  });
}
