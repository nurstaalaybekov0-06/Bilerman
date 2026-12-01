import 'dart:convert';
import 'dart:io';

import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

const phone = Size(390, 844);

Finder target(String id) => find.byWidgetPredicate((w) => w is DropTarget && w.id == id);
Finder source(int slot) => find.byWidgetPredicate((w) => w is DragSource && w.id == '$slot');

/// Отвечает верно на текущий шаг смешанного раунда (любая игра) и закрывает его («Кийинки»).
Future<void> playStep(WidgetTester tester, AppServices s) async {
  if (find.byType(OptionRoundScreen).evaluate().isNotEmpty) {
    final game = tester.widget<OptionRoundScreen>(find.byType(OptionRoundScreen)).game;
    await tapOptionText(tester, visibleQuestion(tester, s, game).correct);
  } else if (find.byType(JylkychyScreen).evaluate().isNotEmpty) {
    final c = (tester.state(find.byType(JylkychyScreen)) as RoundDebug).debugController! as JylkychyRoundController;
    await tester.tap(source(0));
    await tester.pump();
    await tester.tap(target(c.horses[0].horseColor));
    await settle(tester);
  } else {
    final c = (tester.state(find.byType(DastorkonScreen)) as RoundDebug).debugController! as DastorkonRoundController;
    for (final slot in [...c.currentDish.slots]) {
      await tester.tap(source(slot));
      await tester.pump();
      await tester.tap(target(c.currentDish.task.correctRecipients[c.pieceIndex(slot)].first));
      await settle(tester);
    }
  }
  await tapNext(tester);
}

/// Пять частей юрты — финал открыт (ТЗ 4.8).
Future<void> seedParts(dynamic st) async {
  await st.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 100);
  for (final p in [YurtPart.kerege, YurtPart.uuk, YurtPart.eshik, YurtPart.tuurduk, YurtPart.chiy]) {
    await st.commitRoundEnd(
      record: LevelRecord(game: GameId.values[p.index], level: 1, passed: true, bonusAwarded: true),
      levelBonus: 0,
      newParts: {p},
    );
  }
}

void main() {
  for (final locale in ['ru', 'ky']) {
    testWidgets('Финал на главной: собрана 1 из 5 частей ($locale)', (tester) async {
      setScreen(tester, phone);
      final services = await loadTestServices(
        tester,
        locale: locale,
        seed: (store) async {
          await store.commitRoundEnd(
            record: const LevelRecord(game: GameId.tuugandar, level: 3, passed: true, bonusAwarded: true),
            levelBonus: 0,
            newParts: {YurtPart.kerege},
          );
        },
      );
      await pumpApp(tester, services, location: '/home');
      expect(find.text(locale == 'ru' ? 'Собери 5 частей · 1/5' : '5 бөлүк чогулт · 1/5'), findsOneWidget);
    });
  }

  testWidgets('REQ-4.8-22 / REQ-4.8-24 / REQ-4.8-25: задание дня — 5 игр, +25 за 5/5, повтор — тренировка', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await withClock(Clock.fixed(DateTime(2026, 10, 1, 12)), () async {
      await pumpApp(tester, s, location: '/home');
      await tester.tap(find.text('Күн тапшырмасы'));
      await settle(tester);
      // Кадр 12 «start».
      expect(find.text('5 оюн · ар биринен 1 суроо'), findsOneWidget);
      expect(find.text('Жергиликтүү дата: 2026-10-01'), findsOneWidget);
      await tester.tap(find.text('Баштоо'));
      await settle(tester);
      // Шаг: «Бүгүн», игра и уровень, прогресс серии.
      expect(find.text('Бүгүн'), findsOneWidget);
      expect(find.text('1/5'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await playStep(tester, s);
      }
      // Кадр 12 «passed»: 5/5, бонус +25, серия дней.
      expect(find.text('5/5 · Чек 5/5'), findsOneWidget);
      expect(find.text('+25'), findsOneWidget);
      expect(find.text('1 күн катары · упай сакталды'), findsOneWidget);
      final daily = (await tester.runAsync(s.store.loadDaily))!;
      expect((daily.lastDay, daily.rewardDay), ('2026-10-01', '2026-10-01'));
      // Уровни заданием дня не засчитываются.
      expect(await tester.runAsync(s.store.loadLevels), isEmpty);
      final balance = (await tester.runAsync(s.store.balance))!;
      await tester.tap(find.text('Башкы бетке'));
      await settle(tester);
      // Второй раз за день — кадр 12 «reward»: повтор как тренировка без очков (D24).
      await tester.tap(find.text('Күн тапшырмасы'));
      await settle(tester);
      expect(find.text('Бүгүн аткарылды'), findsWidgets);
      expect(find.text('Кайталоо: упайсыз машыгуу'), findsOneWidget);
      expect(find.text('Сыйлык алынды'), findsOneWidget);
      await tester.tap(find.text('Кайталоо'));
      await settle(tester);
      expect(find.textContaining('Машыгуу · '), findsOneWidget);
      await playStep(tester, s);
      expect(await tester.runAsync(s.store.balance), balance, reason: 'на повторе очков за ответы нет');
    });
  });

  testWidgets('REQ-4.8-26: финал при нехватке заданий уровня 3 — честное сообщение', (tester) async {
    setScreen(tester, phone);
    final chechen = jsonDecode(File('assets/content/chechen.json').readAsStringSync()) as Map<String, dynamic>;
    chechen['items'] = [
      for (final i in chechen['items'] as List)
        if ((i as Map)['level'] != 3) i,
    ];
    final s = await loadTestServices(
      tester,
      overrides: {'assets/content/chechen.json': jsonEncode(chechen)},
      seed: seedParts,
    );
    await pumpApp(tester, s, location: '/exam');
    expect(find.text('Сынакка 3-деңгээлдин тапшырмалары жетишсиз'), findsOneWidget);
  });

  testWidgets('REQ-4.8-29: финал закрыт, пока не собраны 5 частей (кадр 13 «locked»)', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/exam');
    expect(find.text('5 бөлүк чогулт'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REQ-4.8-26 / REQ-4.8-27 / REQ-4.8-28 / REQ-4.8-30: финал — 15 заданий без подсказок, сдача → түндүк', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, seed: seedParts);
    await pumpApp(tester, s, location: '/home');
    await tester.tap(find.text('Финал'));
    await settle(tester);
    expect(find.text('Түндүккө жол ачык'), findsOneWidget);
    await tester.tap(find.text('Финалды баштоо'));
    await settle(tester);
    // Подсказки в испытании недоступны, хотя очки есть: замок «Жардам жок».
    expect(tester.widget<HintChip>(find.byType(HintChip)).state, HintChipState.forbidden);
    expect(find.text('1/15'), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await playStep(tester, s);
    }
    expect(find.text('Сынактан өттүңүз!'), findsOneWidget);
    expect(find.text('15/15 · Чек 12/15'), findsOneWidget);
    expect(find.text('Жаңы бөлүк: Түндүк'), findsOneWidget);
    expect(await tester.runAsync(s.store.loadYurt), contains(YurtPart.tunduk));
    expect(await tester.runAsync(s.store.examEverPassed), isTrue);
    await tester.tap(find.text('Сыйлыкты көр'));
    await settle(tester);
    expect(find.text('Түндүк'), findsWidgets);
  });
}
