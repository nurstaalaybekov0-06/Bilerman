import 'dart:convert';
import 'dart:io';

import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/option_scenes.dart';
import 'package:bilerman/games/placement/placement_screen.dart';
import 'package:bilerman/state/placement_round.dart';
import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

const phone = Size(390, 844);
Finder target(String id) => find.byWidgetPredicate((w) => w is DropTarget && w.id == id);
Finder source(int i) => find.byWidgetPredicate((w) => w is DragSource && w.id == '$i');
Finder checkButton() => find.widgetWithText(BButton, 'Текшерүү');

PlacementRoundController ctl(WidgetTester t) =>
    (t.state(find.byType(PlacementScreen)) as RoundDebug).debugController! as PlacementRoundController;

Future<void> passTo(GameStore st, GameId g, int upTo) async {
  for (var lv = 1; lv < upTo; lv++) {
    await st.commitRoundEnd(
      record: LevelRecord(game: g, level: lv, passed: true, bonusAwarded: true),
      levelBonus: 0,
    );
  }
}

int tileFor(PlacementRoundController c, String slot) {
  final t = c.current;
  return [
    for (var i = 0; i < t.tiles.length; i++) i,
  ].firstWhere((i) => t.tiles[i] == t.answer[slot] && !c.isTileUsed(i));
}

void main() {
  testWidgets('REQ-4.8-32: «Собери дерево» L3 (кадр 31) — тап → тап и перетаскивание, «Текшерүү», сборка целиком', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, seed: (st) => passTo(st, GameId.tuugandar, 3));
    await pumpApp(tester, s, location: '/game/tuugandar/play/3?mode=build');
    final c = ctl(tester);
    final slots = c.current.slots;
    // Задание из банка макета: подписи мест и портреты.
    expect(c.current.slotLabels, hasLength(slots.length));
    expect(tester.widget<BButton>(checkButton()).onPressed, isNull, reason: 'проверка — только когда всё расставлено');
    // Первое место — перетаскиванием, остальные — тап по плашке, затем по месту.
    final g = await tester.startGesture(tester.getCenter(source(tileFor(c, slots.first))));
    await g.moveBy(const Offset(0, -20));
    await tester.pump();
    await g.moveTo(tester.getCenter(target(slots.first)));
    await tester.pump();
    await g.up();
    await settle(tester);
    for (final slot in slots.skip(1)) {
      await tester.tap(source(tileFor(c, slot)));
      await tester.pump();
      await tester.tap(target(slot));
      await settle(tester);
    }
    expect(c.allFilled, isTrue);
    for (final slot in slots) {
      expect(find.descendant(of: target(slot), matching: find.text(c.current.answer[slot]!)), findsOneWidget);
    }
    await tester.tap(checkButton());
    await settle(tester);
    expect(c.lastCorrect, isTrue);
    // Сборка оценивается целиком: одно верное задание (D34).
    expect(c.lastAnswers, hasLength(1));
    expect(await tester.runAsync(s.store.balance), 10);
    expect(find.text('Туура!'), findsOneWidget);
  });

  testWidgets('REQ-4.8-35 / REQ-4.7-02: возрастная шкала — плашки и места ≥ 48 dp, проверка до заполнения недоступна', (
    tester,
  ) async {
    setScreen(tester, const Size(360, 640));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/malchy/play/1?mode=scale');
    final c = ctl(tester);
    for (final slot in c.current.slots) {
      expect(tester.getSize(target(slot)).height, greaterThanOrEqualTo(48));
    }
    expect(tester.getSize(source(0)).height, greaterThanOrEqualTo(48));
    expect(tester.widget<BButton>(checkButton()).onPressed, isNull);
    await tester.tap(checkButton(), warnIfMissed: false);
    await settle(tester);
    expect(c.phase, PlacementPhase.placing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REQ-4.8-36: сборка пословицы L3 (кадр 34) — банк макета, таймер 30 с', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, seed: (st) => passTo(st, GameId.chechen, 3));
    await pumpApp(tester, s, location: '/game/chechen/play/3?mode=assemble');
    final c = ctl(tester);
    expect(c.current.id, startsWith('asm-proverb-'));
    expect(find.byType(QuizTimer), findsOneWidget);
    expect(find.text('30 с'), findsOneWidget);
  });

  testWidgets('REQ-4.8-36: пословицы L3 нет — уровень с причиной «Мазмун жетишсиз»', (tester) async {
    setScreen(tester, phone);
    final chechen = jsonDecode(File('assets/content/chechen.json').readAsStringSync()) as Map<String, dynamic>;
    chechen['items'] = [
      for (final i in chechen['items'] as List)
        if ((i as Map)['level'] != 3) i,
    ];
    final s = await loadTestServices(
      tester,
      overrides: {
        'assets/content/chechen.json': jsonEncode(chechen),
        'assets/content/assemble.json': jsonEncode({'items': <Object>[]}),
      },
      seed: (st) => passTo(st, GameId.chechen, 3),
    );
    await pumpApp(tester, s, location: '/game/chechen');
    expect(find.text('Мазмун жетишсиз'), findsWidgets);
  });
}
