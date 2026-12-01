import 'package:bilerman/juice/counting_text.dart';
import 'package:bilerman/juice/juice_layer.dart';
import 'package:bilerman/juice/juice_motion.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget scene({bool reduced = false, bool system = false, bool haptics = true, int value = 0}) => MaterialApp(
  theme: buildTheme(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: system),
    child: JuiceLayer(
      reduced: reduced,
      haptics: haptics,
      child: Scaffold(
        body: Center(
          child: CountingText(value: value, style: const TextStyle(fontSize: 16), reduced: reduced || system),
        ),
      ),
    ),
  ),
);

JuiceController juice(WidgetTester tester) => JuiceLayer.maybeOf(tester.element(find.byType(Scaffold)))!;

/// Перехват вибрации: какие типы отклика ушли на платформу.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add('${call.arguments}');
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

void main() {
  testWidgets('REQ-4.6-10 / REQ-4.9-07: пустой слой эффектов не планирует кадры (движок Flame на паузе)', (
    tester,
  ) async {
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final j = juice(tester);
    expect(find.byType(GameWidget<dynamic>), findsNothing, reason: 'ищем по точному типу ниже');
    expect(j.game.paused, isTrue);
    expect(j.game.idle, isTrue);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Верный ответ: искры, кольцо и «+N» живут конечное время, затем движок снова на паузе', (tester) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final j = juice(tester);
    j.correct(const Offset(200, 300), streak: 3, points: 15);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(j.game.paused, isFalse);
    expect(j.game.liveNodes, 3, reason: 'кольцо + искры + «+15»');
    expect(j.game.liveParticles, greaterThan(0));
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(j.game.idle, isTrue);
    expect(j.game.liveParticles, 0);
    expect(j.game.paused, isTrue);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ошибка и празднование завершаются; празднование не дольше 1,6 с', (tester) async {
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final j = juice(tester);
    j.wrong(const Offset(120, 200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(j.game.liveNodes, 2, reason: 'вспышка + кольцо');
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(j.game.idle, isTrue);
    j.celebrate();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(j.game.liveParticles, 72);
    // Кадрами по 50 мс — как в живом приложении (кадры идут непрерывно).
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(j.game.idle, isTrue);
    expect(j.game.paused, isTrue);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Лимит: серия быстрых ответов не создаёт частиц и узлов сверх предела', (tester) async {
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    final j = juice(tester);
    for (var i = 0; i < 40; i++) {
      j.correct(Offset(40.0 + i * 5, 300), streak: 8, points: 10);
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(j.game.liveParticles, lessThanOrEqualTo(220));
    // Искры считаются по бюджету частиц, кольца и «+N» — по пределу узлов.
    expect(j.game.liveNodes, lessThanOrEqualTo(14 + 40));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(j.game.idle, isTrue);
  });

  for (final system in [false, true]) {
    testWidgets('REQ-4.9-08: уменьшить движение (system=$system) — слоя Flame нет, вибрация остаётся', (tester) async {
      final haptics = recordHaptics(tester);
      await tester.pumpWidget(scene(reduced: !system, system: system));
      await tester.pump();
      expect(find.byWidgetPredicate((w) => w is GameWidget), findsNothing);
      final j = juice(tester);
      j
        ..correct(const Offset(100, 100), points: 10)
        ..wrong(const Offset(100, 100))
        ..celebrate();
      await tester.pump();
      expect(j.game.idle, isTrue);
      expect(haptics, hasLength(3));
      expect(tester.binding.transientCallbackCount, 0);
    });
  }

  testWidgets('Вибрация выключена в настройках — на платформу ничего не уходит', (tester) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(scene(haptics: false));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    juice(tester)
      ..pick()
      ..correct(const Offset(100, 100))
      ..wrong(const Offset(100, 100))
      ..celebrate();
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(haptics, isEmpty);
  });

  testWidgets('Закрытие экрана посреди эффекта не оставляет тикеров', (tester) async {
    await tester.pumpWidget(scene());
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    juice(tester).celebrate();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Счётчик бежит к новому значению, а трата и «без анимаций» — мгновенно', (tester) async {
    await tester.pumpWidget(scene(value: 10));
    await tester.pumpWidget(scene(value: 110));
    await tester.pump(const Duration(milliseconds: 150));
    final mid = int.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(mid, greaterThan(10));
    expect(mid, lessThan(110));
    await tester.pump(JuiceMotion.count);
    expect(find.text('110'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(scene(value: 90));
    expect(find.text('90'), findsOneWidget);
    await tester.pumpWidget(scene(value: 200, reduced: true));
    expect(find.text('200'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });

  test('Кривая «поп»: 1 → 1,15 → 1 с лёгким провалом, без скачков на концах', () {
    expect(JuiceMotion.pop(0), 1);
    expect(JuiceMotion.pop(1), 1);
    expect(JuiceMotion.pop(0.36), closeTo(1.15, 1e-9));
    var low = 1.0;
    for (var i = 0; i <= 100; i++) {
      final v = JuiceMotion.pop(i / 100);
      expect(v, lessThanOrEqualTo(1.15 + 1e-9));
      if (v < low) low = v;
    }
    expect(low, lessThan(1));
    expect(low, greaterThan(0.97));
    expect(JuiceMotion.shake(0), 0);
    expect(JuiceMotion.shake(1), 0);
    expect(JuiceMotion.shake(0.1).abs(), greaterThan(JuiceMotion.shake(0.9).abs()));
    // Прилипание: перелёт только у самой цели, не больше заданного, к концу — ноль.
    expect(JuiceMotion.snap(0), 0);
    expect(JuiceMotion.snap(0.5), 0);
    expect(JuiceMotion.snap(1), 0);
    var peak = 0.0;
    for (var i = 0; i <= 200; i++) {
      final v = JuiceMotion.snap(i / 200);
      expect(v, inInclusiveRange(0, 1.0001));
      if (v > peak) peak = v;
    }
    expect(peak, greaterThan(0.95));
  });
}
