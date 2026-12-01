import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/drag/fx.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/juice/juice_layer.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/game_visuals.dart';
import 'package:bilerman/ui/kit/horse_art.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, dragTo, phone, source, target;

JylkychyRoundController ctl(WidgetTester t) => debugOf<JylkychyScreen>(t).debugController! as JylkychyRoundController;

JuiceController juice(WidgetTester t) => JuiceLayer.maybeOf(t.element(find.byType(RoundTopBar)))!;

PenCard pen(WidgetTester t, String id) =>
    t.widget<PenCard>(find.descendant(of: target(id), matching: find.byType(PenCard)));

String balanceText(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('balance-text'))).data!;

Future<void> frames(WidgetTester tester, int n, {int ms = 40}) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

/// Отпустить лошадь над загоном, не дожидаясь конца анимаций.
Future<void> dropOn(WidgetTester tester, int slot, String penId) async {
  final g = await tester.startGesture(tester.getCenter(source(slot)));
  await tester.pump();
  await g.moveTo(tester.getCenter(target(penId)));
  await tester.pump();
  await g.up();
  await tester.pump();
}

void main() {
  testWidgets('REQ-4.3-09 / REQ-4.7-08: верно — лошадь идёт в загон, по приходу эффекты и «+N», счёт бежит', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = ctl(tester);
    final coat = c.horses[0].horseColor;
    final j = juice(tester);
    expect(j.game.idle, isTrue);

    await dropOn(tester, 0, coat);
    // Оценка записана сразу — анимация её не задерживает и повторно не засчитывает.
    expect(c.statusOf(0), HorseStatus.placed);
    expect(pen(tester, coat).gateOpen, isTrue, reason: 'калитка открыта, пока лошадь идёт');
    expect(find.byType(FeedbackCard), findsNothing, reason: 'пояснение ждёт конца захода');
    expect(j.game.idle, isTrue, reason: 'искры — по приходу, а не в момент отпускания');

    await frames(tester, 21); // ≈ 840 мс: лошадь дошла (760 мс)
    expect(pen(tester, coat).gateOpen, isFalse);
    expect(j.game.liveNodes, greaterThanOrEqualTo(3), reason: 'пыль, кольцо, искры, «+N»');
    expect(j.scoreHeld.value, isTrue);
    expect(balanceText(tester), '0', reason: 'число ждёт прилёта «+N»');

    await settle(tester);
    expect(find.byType(FeedbackCard), findsOneWidget);
    expect(j.scoreHeld.value, isFalse);
    expect(balanceText(tester), '10');
    expect(j.game.idle, isTrue);
    expect(j.game.paused, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REQ-4.3-10 / REQ-4.7-10: неверно — загон отказывает, лошадь возвращается, затем пояснение', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = ctl(tester);
    final wrong = c.currentPens.firstWhere((p) => p != c.horses[0].horseColor);

    await dropOn(tester, 0, wrong);
    expect(c.statusOf(0), HorseStatus.failed);
    expect(pen(tester, wrong).state, PenState.rejected);
    expect(find.byType(FeedbackCard), findsNothing);
    expect(find.text('Кайтып келди · айып жок'), findsNothing, reason: 'ошибка — не «вернулась без штрафа»');
    await frames(tester, 3);
    expect(juice(tester).game.liveNodes, 2, reason: 'мягкая вспышка и кольцо');
    // Ошибочная лошадь остаётся на лугу — ей есть куда вернуться.
    expect(find.byType(HorseArt), findsWidgets);

    await settle(tester);
    expect(find.byType(FeedbackCard), findsOneWidget);
    expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.wrong);
    expect(juice(tester).game.idle, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Двойной тап по загону и повторное отпускание не засчитывают ответ дважды', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = ctl(tester);
    final coat = c.horses[0].horseColor;
    await tester.tap(source(0));
    await tester.pump();
    await tester.tap(target(coat));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(target(coat));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(target(coat));
    await settle(tester);
    expect(c.session.answeredCount, 1);
    expect(await tester.runAsync(s.store.balance), 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Назад» посреди захода в загон: без исключений, таймеров и тикеров', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = ctl(tester);
    await dropOn(tester, 0, c.horses[0].horseColor);
    await frames(tester, 6);
    // Экран закрывается посреди полёта и до прилёта «+N».
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Табун: место ушедшей лошади пустует, остальные не «перепрыгивают»', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/2?mode=herd');
    final c = ctl(tester);
    expect(c.currentHerd.length, greaterThan(1));
    final first = c.currentHerd.first;
    final rest = c.currentHerd.skip(1).toList();
    final before = {for (final slot in rest) slot: tester.getTopLeft(source(slot))};
    await dragTo(tester, source(first), target(c.horses[first].horseColor));
    expect(c.statusOf(first), HorseStatus.placed);
    for (final slot in rest) {
      expect(tester.getTopLeft(source(slot)), before[slot], reason: 'лошадь $slot осталась на месте');
    }
    // Лошади табуна — не меньше 64×64 (ТЗ 4.7) и крупнее, если место позволяет.
    expect(tester.getSize(source(rest.first)).width, greaterThanOrEqualTo(68));
  });

  testWidgets('REQ-4.9-08: упрощённая графика — слоя Flame нет, пояснение сразу, обратная связь остаётся', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(
      tester,
      seed: (store) => store.saveSettings(const AppSettings(simpleGraphics: true)),
    );
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = ctl(tester);
    expect(find.byWidgetPredicate((w) => w is GameWidget), findsNothing);
    await dropOn(tester, 0, c.horses[0].horseColor);
    await tester.pump();
    expect(find.byType(FeedbackCard), findsOneWidget, reason: 'без анимаций — сразу результат');
    // Загон всё равно «отмечает» верный выбор (значок и подпись), эффект записан.
    final fx = tester.widgetList<Fx>(find.byType(Fx)).where((f) => f.trigger != null).map((f) => f.kind);
    expect(fx, contains(FxKind.pop));
    await settle(tester);
    expect(balanceText(tester), '10');
    expect(tester.binding.transientCallbackCount, 0);
  });

  group('Живой фон и лошади (GameWorld.ambient)', () {
    setUp(() => GameWorld.ambient = true);
    tearDown(() => GameWorld.ambient = false);

    testWidgets('Лошадь на лугу живёт всё время; закрытие экрана останавливает тикеры', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      await tester.pump(const Duration(seconds: 4));
      expect(tester.binding.transientCallbackCount, greaterThan(0), reason: 'idle-жизнь не затухает');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«Уменьшить движение» выключает idle-жизнь лошади и фона', (tester) async {
      Widget scene({required bool reduced}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const GameMotionScope(
            simple: false,
            child: Center(child: HorseArt(coat: 'boz', width: 120, height: 100, animate: false)),
          ),
        ),
      );
      await tester.pumpWidget(scene(reduced: false));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(scene(reduced: true));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(scene(reduced: false));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 1);
    });
  });

  test('Шаг лошади — вперёд: поднятое копыто несётся к голове (−x), опорное уходит назад', () {
    // Точка у копыта передней ближней ноги (лошадь смотрит влево: голова — малые x).
    const hoof = Offset(0.42, 0.93);
    double x(double phase) => HorsePose(phase: phase).deform(hoof).dx;
    double y(double phase) => HorsePose(phase: phase).deform(hoof).dy;
    // За цикл находим участок, где копыто в воздухе (выше земли).
    var airborne = 0;
    for (var i = 0; i < 100; i++) {
      final p = i / 100;
      final lifted = y(p) < hoof.dy - 0.004;
      if (!lifted) continue;
      airborne++;
      expect(x(p + 0.01), lessThan(x(p)), reason: 'в воздухе копыто идёт вперёд (фаза $p)');
    }
    expect(airborne, greaterThan(20));
    // Стоит — точки не смещаются, если нет приветствия и idle-жизни.
    expect(const HorsePose().deform(hoof), hoof);
    // Idle-жизнь: у двух лошадей свой ритм.
    final a = const HorsePose(idle: 3.2, seed: 1).deform(const Offset(0.1, 0.2));
    final b = const HorsePose(idle: 3.2, seed: 4).deform(const Offset(0.1, 0.2));
    expect(a, isNot(b));
  });

  testWidgets('Fx не пересоздаёт дочерний виджет в начале и в конце эффекта', (tester) async {
    var created = 0;
    Widget scene(int trigger) => MaterialApp(
      home: Center(
        child: Fx(
          kind: FxKind.shake,
          trigger: trigger,
          child: _Probe(onInit: () => created++),
        ),
      ),
    );
    await tester.pumpWidget(scene(1));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tester.pumpWidget(scene(2));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(created, 1);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({required this.onInit});
  final VoidCallback onInit;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 40, height: 40);
}
