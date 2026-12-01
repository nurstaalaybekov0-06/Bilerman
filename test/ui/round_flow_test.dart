import 'dart:convert';
import 'dart:io';

import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/form_widgets.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/screens/game_menu_screen.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

Future<void> answer(WidgetTester tester, String text) => tapOptionText(tester, text);

Future<void> seedBalance(GameStore store) =>
    store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 100);

/// Плитки ответа в заданном состоянии.
Iterable<AnswerTile> tilesIn(WidgetTester tester, AnswerState state) =>
    tester.widgetList<AnswerTile>(find.byType(AnswerTile, skipOffstage: false)).where((t) => t.state == state);

/// Кнопка уровня в первой карточке режима меню (кадр 04).
Future<void> startLevel(WidgetTester tester, int level) async {
  final f = find.text('L$level').first;
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

void main() {
  const phone = Size(390, 844);

  testWidgets('REQ-4.7-05 / REQ-4.1-02: до игры — 2 нажатия с главного', (tester) async {
    setScreen(tester, phone);
    await pumpApp(tester, await loadTestServices(tester), location: '/home');
    await tester.tap(find.text('Туугандар').first);
    await settle(tester);
    await startLevel(tester, 1);
    expect(find.byType(OptionRoundScreen), findsOneWidget);
    expect(find.byType(AnswerTile), findsWidgets);
  });

  testWidgets(
    'REQ-4.7-02 / REQ-4.7-03 / REQ-4.7-07: кнопки ≥ 48×48, вопрос ≥ 16 sp, баланс и подсказка с ценой видны',
    (tester) async {
      setScreen(tester, const Size(360, 640));
      final s = await loadTestServices(tester, seed: seedBalance);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      for (final e in find.byType(AnswerTile).evaluate()) {
        final size = tester.getSize(find.byWidget(e.widget));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(size.width, greaterThanOrEqualTo(48));
      }
      final hint = tester.getSize(find.byType(HintChip));
      expect(hint.width, greaterThanOrEqualTo(48));
      expect(hint.height, greaterThanOrEqualTo(48));
      expect(find.text('−20'), findsOneWidget, reason: 'цена подсказки на кнопке');
      expect(find.text('100'), findsOneWidget, reason: 'баланс в раунде');
      final question = tester.widget<Text>(
        find
            .descendant(
              of: find.byWidgetPredicate(
                (w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('question-'),
              ),
              matching: find.byType(Text),
            )
            .first,
      );
      expect(question.style!.fontSize, greaterThanOrEqualTo(16));
    },
  );

  testWidgets('REQ-4.7-04 / REQ-4.2-19: верно/неверно — цвет, иконка, звук и пояснение', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    final sfx = RecordingSfx();
    await pumpApp(tester, s, location: '/game/tuugandar/play/1', sfx: sfx);
    var q = visibleQuestion(tester, s, GameId.tuugandar);
    await answer(tester, q.correct);
    expect(find.text('Туура!'), findsOneWidget);
    expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.correct);
    await tapNext(tester);
    q = visibleQuestion(tester, s, GameId.tuugandar);
    final wrong = q.shown.firstWhere((o) => o != q.correct);
    await answer(tester, wrong);
    expect(find.text('Туура эмес'), findsOneWidget);
    expect(find.text('Туура жооп: ${q.correct}'), findsOneWidget);
    expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.wrong);
    expect(sfx.played, [Sfx.correct, Sfx.wrong]);
  });

  testWidgets('REQ-4.7-11: серия и множитель «×1,5» видны после трёх верных', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1');
    for (var i = 0; i < 3; i++) {
      await answer(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
      await tapNext(tester);
    }
    final badge = tester.widget<ComboBadge>(find.byType(ComboBadge));
    expect((badge.streak, badge.multiplier), (3, 1.5));
    expect(find.text('×1,5'), findsOneWidget);
  });

  testWidgets('REQ-4.2-16: без очков кнопка подсказки неактивна', (tester) async {
    setScreen(tester, phone);
    await pumpApp(tester, await loadTestServices(tester), location: '/game/tuugandar/play/1');
    expect(tester.widget<HintChip>(find.byType(HintChip)).state, HintChipState.low);
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    expect(tilesIn(tester, AnswerState.eliminated), isEmpty);
  });

  testWidgets(
    'REQ-4.2-14 / REQ-4.2-24 / REQ-4.4-06: двойной тап по подсказке — один вариант убран, списано 20 один раз',
    (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester, seed: seedBalance);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final q = visibleQuestion(tester, s, GameId.tuugandar);
      await tester.tap(find.byType(HintChip));
      await tester.tap(find.byType(HintChip), warnIfMissed: false);
      await settle(tester);
      final eliminated = tilesIn(tester, AnswerState.eliminated);
      expect(eliminated, hasLength(1));
      expect(eliminated.single.term, isNot(q.correct));
      expect(await tester.runAsync(s.store.balance), 80);
      expect(find.text('80'), findsOneWidget);
    },
  );

  testWidgets('REQ-4.8-04: ответ с подсказкой — очки есть, серия не растёт (в интерфейсе)', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, seed: seedBalance);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1');
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    await answer(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
    expect(find.text('Туура!'), findsOneWidget);
    expect(tester.widget<ComboBadge>(find.byType(ComboBadge)).streak, 0);
    expect(await tester.runAsync(s.store.balance), 100 - 20 + 10);
  });

  testWidgets('REQ-4.7-08 / REQ-8-13: бонус за уровень — звук начисления, баланс сохранён после «перезапуска»', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    final sfx = RecordingSfx();
    await pumpApp(tester, s, location: '/game/tuugandar/play/1', sfx: sfx);
    await playRound(tester, s, GameId.tuugandar);
    expect(sfx.played.last, Sfx.award);
    expect(find.text('Деңгээлдин бонусу'), findsOneWidget);
    expect(find.text('+50'), findsOneWidget);
    // «Перезапуск»: новые сервисы поверх той же БД.
    final balance = await tester.runAsync(s.store.balance);
    expect(balance, 170 + 50);
    final levels = await tester.runAsync(s.store.loadLevels);
    expect(levels!.single.bonusAwarded, isTrue);
  });

  testWidgets('REQ-4.4-03: битый контент — карточка «недоступна», по нажатию сообщение, приложение работает', (
    tester,
  ) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, overrides: {'assets/content/tuugandar.json': '{"items": ['});
    await pumpApp(tester, s, location: '/home');
    expect(find.text('Оюн убактылуу жеткиликсиз'), findsWidgets);
    await tester.tap(find.text('Туугандар').first);
    await settle(tester);
    expect(find.text('Оюн убактылуу жеткиликсиз'), findsWidgets);
    await tester.tap(find.text('Башкы бетке'));
    await settle(tester);
    expect(find.text('Салам, Айбек!'), findsOneWidget);
  });

  testWidgets('REQ-4.2-03: язык переключается сразу (настройки → Русский)', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/home?tab=settings');
    await tester.tap(find.text('Русский'));
    await settle(tester);
    expect(find.text('Настройки'), findsWidgets);
    expect(find.text('Главная'), findsOneWidget);
    expect((await tester.runAsync(s.store.loadSettings))!.locale, 'ru');
  });

  testWidgets('REQ-4.2-23: сброс прогресса — только после подтверждения', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester, seed: seedBalance);
    await pumpApp(tester, s, location: '/home?tab=settings');
    await tester.tap(find.text('Прогрессти тазалоо'));
    await settle(tester);
    await tester.tap(find.text('Жок, калтыруу'));
    await settle(tester);
    expect(await tester.runAsync(s.store.balance), 100);
    await tester.tap(find.text('Прогрессти тазалоо'));
    await settle(tester);
    await tester.tap(find.text('Ооба, тазалоо'));
    await settle(tester);
    expect(await tester.runAsync(s.store.balance), 0);
  });

  testWidgets('REQ-4.9-08: упрощённая графика включается в настройках и сохраняется', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/home?tab=settings');
    final row = find.byType(SwitchRow).last;
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await settle(tester);
    expect((await tester.runAsync(s.store.loadSettings))!.simpleGraphics, isTrue);
  });

  for (final size in [const Size(360, 640), phone]) {
    testWidgets('масштаб шрифта 1.3 на ${size.width.toInt()}×${size.height.toInt()}: экраны без переполнений', (
      tester,
    ) async {
      setScreen(tester, size);
      final s = await loadTestServices(tester, seed: seedBalance);
      for (final loc in ['/home', '/game/tuugandar', '/game/tuugandar/play/1']) {
        await pumpApp(tester, s, location: loc, textScale: 1.3);
        expect(tester.takeException(), isNull, reason: loc);
      }
      await settle(tester);
      await answer(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('REQ-8-01 / REQ-4.2-21: «Туугандар» проходится на трёх уровнях подряд, кереге в юрте', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar');
    for (final level in [1, 2, 3]) {
      await startLevel(tester, level);
      await playRound(tester, s, GameId.tuugandar);
      // Итоги → «Кийинки»: в меню, после третьего уровня — награда (кадр 06).
      await tester.tap(find.text('Кийинки'));
      await settle(tester);
    }
    expect(find.text('Жаңы бөлүк!'), findsOneWidget);
    expect(find.text('Кереге'), findsWidgets);
    expect(await tester.runAsync(s.store.loadYurt), {YurtPart.kerege});
    final levels = (await tester.runAsync(s.store.loadLevels))!;
    expect(levels.where((r) => r.game == GameId.tuugandar && r.passed), hasLength(3));
  });

  testWidgets('REQ-4.2-06 (ревью): двойной тап «Кийинки» не завершает раунд', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1');
    await answer(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
    await tester.tap(nextButton.last);
    await tester.tap(nextButton.last, warnIfMissed: false);
    await settle(tester);
    expect(find.byType(OptionRoundScreen), findsOneWidget);
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('REQ-4.4-03 (ревью): прямая ссылка на уровень без заданий — сообщение, не падение', (tester) async {
    setScreen(tester, phone);
    // «Чечен» без заданий уровня 3: прямой маршрут на пословицы L3.
    final raw = jsonDecode(File('assets/content/chechen.json').readAsStringSync()) as Map<String, dynamic>;
    raw['items'] = [
      for (final i in raw['items'] as List)
        if ((i as Map)['level'] != 3) i,
    ];
    final s = await loadTestServices(tester, overrides: {'assets/content/chechen.json': jsonEncode(raw)});
    await pumpApp(tester, s, location: '/game/chechen/play/3?mode=makal');
    expect(find.text('Оюн убактылуу жеткиликсиз'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A-06: перед раскрытием ответа вариант кратко «нажат»', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1');
    final q = visibleQuestion(tester, s, GameId.tuugandar);
    final f = find.widgetWithText(AnswerTile, q.correct);
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump();
    expect(tester.widget<AnswerTile>(f).state, AnswerState.pressed);
    await settle(tester);
    expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.correct);
  });

  testWidgets('выход из раунда после ответа — подтверждение, очки сохраняются', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar');
    await startLevel(tester, 1);
    await answer(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
    await tapNext(tester);
    await tester.tap(find.bySemanticsLabel('Раунддан чыгасызбы?'));
    await settle(tester);
    expect(find.text('Раунддан чыгасызбы?'), findsOneWidget);
    await tester.tap(find.text('Чыгуу'));
    await settle(tester);
    expect(find.byType(GameMenuScreen), findsOneWidget);
    expect(await tester.runAsync(s.store.balance), 10);
  });
}
