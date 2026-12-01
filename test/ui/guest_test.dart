import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, dragTo, passLevel, source, target;

DastorkonRoundController ctl(WidgetTester t) =>
    debugOf<DastorkonScreen>(t).debugController! as DastorkonRoundController;

/// «Неожиданный гость» из банка макета (кадр 37): уровни ниже [level] пройдены.
Future<AppServices> guestServices(WidgetTester tester, {int level = 2}) => loadTestServices(
  tester,
  seed: (st) async {
    for (var l = 1; l < level; l++) {
      await passLevel(st, GameId.dastorkon, l);
    }
  },
);

/// Первый ещё не разложенный кусок блюда (лоток под столом).
int nextPiece(DastorkonRoundController c) => c.currentDish.slots.firstWhere((s) => c.statusOf(s) == PieceStatus.plate);

/// Верный получатель куска.
String rightFor(DastorkonRoundController c, int slot) => c.currentDish.task.correctRecipients[c.pieceIndex(slot)].first;

/// Кнопка «Ырастоо» (подтвердить раздачу).
Finder confirmButton() => find.widgetWithText(BButton, 'Ырастоо');

void main() {
  testWidgets('REQ-4.8-39: гость садится после двух кусков, кусок перекладывается, подтверждение — оценка', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844));
    final s = await guestServices(tester);
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
    final c = ctl(tester);
    final t = c.currentDish.task;
    final guest = t.guest!;
    expect(c.isGuestDish, isTrue);
    expect(target(guest), findsNothing);
    // Подтвердить можно, только когда разложены все куски.
    expect(tester.widget<BButton>(confirmButton()).onPressed, isNull);
    final first = nextPiece(c);
    final wrong = t.seats.firstWhere((x) => x != rightFor(c, first));
    await dragTo(tester, source(first), target(wrong));
    expect(c.heldAt(first), wrong);
    final second = nextPiece(c);
    await dragTo(tester, source(second), target(rightFor(c, second)));
    // Гость пришёл после двух назначенных кусков (D43): место и надпись в полосе уважения.
    expect(target(guest), findsOneWidget);
    expect(find.text('Жаңы: ${c.relativeNames[guest]}'), findsOneWidget);
    // Переложить первый кусок — перетаскиванием из лотка.
    await dragTo(tester, source(first), target(rightFor(c, first)));
    expect(c.heldAt(first), rightFor(c, first));
    while (c.currentDish.slots.any((x) => c.statusOf(x) == PieceStatus.plate)) {
      final slot = nextPiece(c);
      await dragTo(tester, source(slot), target(rightFor(c, slot)));
    }
    expect(await tester.runAsync(s.store.balance), 0, reason: 'до подтверждения очков нет');
    await tester.tap(confirmButton());
    await settle(tester);
    expect(c.phase, DishPhase.explained);
    expect(c.dishBonusAwarded, isTrue);
    expect(await tester.runAsync(s.store.balance), greaterThanOrEqualTo(4 * 10 + 20));
  });

  testWidgets('REQ-4.8-39 / REQ-4.3-26: переложить тапом — кусок в лотке, затем другое место', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await guestServices(tester);
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
    final c = ctl(tester);
    final first = nextPiece(c);
    await tester.tap(source(first));
    await tester.pump();
    await tester.tap(target('ene'));
    await settle(tester);
    expect(c.heldAt(first), 'ene');
    await tester.tap(source(first));
    await tester.pump();
    await tester.tap(target('ata'));
    await settle(tester);
    expect(c.heldAt(first), 'ata');
  });

  testWidgets('REQ-4.8-39 / REQ-4.7-09: 360×640 — 6 мест с гостем без перекрытий, кнопка подтверждения видна', (
    tester,
  ) async {
    setScreen(tester, const Size(360, 640));
    final s = await guestServices(tester);
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
    final c = ctl(tester);
    for (var i = 0; i < 2; i++) {
      await dragTo(tester, source(nextPiece(c)), target('ene'));
    }
    await tester.pump(const Duration(milliseconds: 500));
    final rects = [for (final r in c.seats) tester.getRect(target(r))];
    expect(rects, hasLength(6));
    for (var i = 0; i < rects.length; i++) {
      // Место для отпускания ≥ 72×72 (ТЗ 4.7).
      expect(rects[i].width, greaterThanOrEqualTo(72));
      expect(rects[i].height, greaterThanOrEqualTo(72));
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '${c.seats[i]} / ${c.seats[j]}');
      }
    }
    while (c.currentDish.slots.any((x) => c.statusOf(x) == PieceStatus.plate)) {
      await dragTo(tester, source(nextPiece(c)), target('ene'));
    }
    final button = tester.getRect(confirmButton());
    expect(button.bottom, lessThanOrEqualTo(640));
    expect(button.height, greaterThanOrEqualTo(48));
    expect(tester.widget<BButton>(confirmButton()).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REQ-4.8-39 / REQ-4.7-06 (ревью Фазы 7): у родственника два куска — переложить любой; захват ≥ 64', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844));
    final s = await guestServices(tester);
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
    final c = ctl(tester);
    final guest = c.currentDish.task.guest!;
    final a = nextPiece(c);
    await dragTo(tester, source(a), target('ene'));
    final b = nextPiece(c);
    await dragTo(tester, source(b), target('ene'));
    expect((c.heldAt(a), c.heldAt(b)), ('ene', 'ene'));
    final grab = tester.getSize(source(b));
    expect(grab.width, greaterThanOrEqualTo(64));
    expect(grab.height, greaterThanOrEqualTo(64));
    // Тап по второму куску в лотке, затем по гостю — переложен только он.
    await tester.tap(source(b));
    await tester.pump();
    await tester.tap(target(guest));
    await settle(tester);
    expect((c.heldAt(a), c.heldAt(b)), ('ene', guest));
  });

  testWidgets('REQ-4.8-39 / REQ-4.7-14 (ревью Фазы 7): L3 — 8 мест с гостем на 360×640 без перекрытий', (tester) async {
    setScreen(tester, const Size(360, 640));
    final s = await guestServices(tester, level: 3);
    await pumpApp(tester, s, location: '/game/dastorkon/play/3?mode=guest');
    final c = ctl(tester);
    for (var i = 0; i < 2; i++) {
      await dragTo(tester, source(nextPiece(c)), target('ene'));
    }
    expect(c.seats, hasLength(8));
    final rects = [for (final r in c.seats) tester.getRect(target(r))];
    for (var i = 0; i < rects.length; i++) {
      expect(rects[i].width, greaterThanOrEqualTo(72));
      expect(rects[i].height, greaterThanOrEqualTo(72));
      expect(rects[i].left, greaterThanOrEqualTo(0));
      expect(rects[i].right, lessThanOrEqualTo(360));
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '${c.seats[i]} / ${c.seats[j]}');
      }
    }
    expect(tester.takeException(), isNull);
  });
}
