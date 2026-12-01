import 'dart:io';

import 'package:bilerman/app/app.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/screens/game_menu_screen.dart';
import 'package:bilerman/ui/screens/home_screen.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Сквозной путь на настоящем устройстве / симуляторе (ПМИ, А1 + Р8/Р9 в части, доступной
/// без ручных действий): настоящая БД sqflite, настоящие ассеты, настоящий запуск BootApp.
/// Попутно снимки экранов — в Documents/sim_shots приложения (сверка с макетом, docs/REDESIGN.md).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Кадры до появления [finder] (не pumpAndSettle: на экранах есть бесконечные анимации).
  Future<void> waitFor(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
    final sw = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (sw.elapsed > timeout) fail('не дождались: $finder');
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> frames(WidgetTester tester, [int n = 8]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  /// Снимок экрана устройства в Documents/sim_shots/<name>.png (снимок не обязателен для проверки).
  Future<void> shot(WidgetTester tester, String name) async {
    await frames(tester, 10);
    try {
      final bytes = await binding.takeScreenshot(name);
      final dir = Directory(p.join(p.dirname(await getDatabasesPath()), 'sim_shots'))..createSync(recursive: true);
      File(p.join(dir.path, '$name.png')).writeAsBytesSync(bytes);
    } on Object catch (e) {
      debugPrint('снимок $name не сохранён: $e');
    }
  }

  ContentBundle content(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first)).read(contentProvider);

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    await waitFor(tester, f);
    await tester.ensureVisible(f.first);
    await frames(tester, 2);
    await tester.tap(f.first);
    await frames(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) => tapFinder(tester, find.text(text));

  Future<void> dragTo(WidgetTester tester, Finder from, Finder to) async {
    final g = await tester.startGesture(tester.getCenter(from));
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveBy(const Offset(0, -30));
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveTo(tester.getCenter(to));
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await frames(tester);
  }

  Finder source(String id) => find.byWidgetPredicate((w) => w is DragSource && w.id == id);
  Finder target(String id) => find.byWidgetPredicate((w) => w is DropTarget && w.id == id);
  final next = find.byWidgetPredicate((w) => w is Text && (w.data == 'Кийинки' || w.data == 'Дальше'));

  testWidgets('А1 / Р9: первый запуск → профиль → раунд → перетаскивание → перезапуск с сохранением', (tester) async {
    await deleteDatabase(p.join(await getDatabasesPath(), 'bilerman.db'));

    // Запуск до экрана профиля (debug-сборка на симуляторе — только ориентир, не замер п. 4.9).
    final start = Stopwatch()..start();
    await tester.pumpWidget(const BootApp());
    await waitFor(tester, find.text('Кош келиңиз!'));
    binding.reportData = {'first_launch_to_welcome_ms': start.elapsedMilliseconds};
    await shot(tester, '02_welcome');

    await tester.enterText(find.byType(TextField), 'Сынак');
    await tapText(tester, 'Баштоо');
    await waitFor(tester, find.text('Салам, Сынак!'));
    await shot(tester, '03_home');

    // «Туугандар», уровень 1: весь раунд верными ответами (кадры 04, 15, 05).
    await tapText(tester, 'Туугандар');
    await waitFor(tester, find.byType(GameMenuScreen));
    await shot(tester, '04_menu_tuugandar');
    await tapText(tester, 'L1');
    await waitFor(tester, find.byType(AnswerTile));
    await shot(tester, '15_family');
    final questions = {
      for (final t in content(tester).games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>()) t.id: t,
    };
    for (var i = 0; i < 20 && find.byType(OptionRoundScreen).evaluate().isNotEmpty; i++) {
      final key = tester.allWidgets
          .map((w) => w.key)
          .whereType<ValueKey<String>>()
          .firstWhere((k) => k.value.startsWith('question-'));
      final q = questions[key.value.substring('question-'.length)]!;
      await tapFinder(tester, find.widgetWithText(AnswerTile, q.correctOption));
      await waitFor(tester, next);
      if (i == 0) await shot(tester, '15_family_correct');
      await tapFinder(tester, next);
    }
    await waitFor(tester, find.text('Деңгээлден өттүңүз!'));
    await shot(tester, '05_results');
    await tapText(tester, 'Башкы бетке');
    await waitFor(tester, find.byType(HomeShell));

    // «Жылкычы», уровень 1: лошадь — в загон её масти перетаскиванием (кадр 19).
    await tapText(tester, 'Жылкычы');
    await tapText(tester, 'L1');
    await waitFor(tester, find.byType(JylkychyScreen));
    await shot(tester, '19_horse_l1');
    final jc = (tester.state(find.byType(JylkychyScreen)) as RoundDebug).debugController! as JylkychyRoundController;
    final horse = jc.currentHerd.first;
    await dragTo(tester, source('$horse'), target(jc.horses[horse].horseColor));
    expect(jc.statusOf(horse), HorseStatus.placed);
    await shot(tester, '19_horse_l1_correct');
    // Системное «назад» → диалог выхода (ответ уже есть) → «Чыгуу».
    await tester.binding.handlePopRoute();
    await frames(tester);
    await shot(tester, '14_exit_dialog');
    await tapText(tester, 'Чыгуу');
    // Из раунда — в меню режимов, оттуда ещё «назад» — на главный.
    await waitFor(tester, find.byType(GameMenuScreen));
    await tester.binding.handlePopRoute();
    await frames(tester);
    await waitFor(tester, find.byType(HomeShell));

    // «Дасторкон», уровень 1: устукан — верному родственнику (кадр 24).
    await tapText(tester, 'Дасторкон');
    await tapText(tester, 'L1');
    await waitFor(tester, find.byType(DastorkonScreen));
    await shot(tester, '24_table_l1');
    final dc = (tester.state(find.byType(DastorkonScreen)) as RoundDebug).debugController! as DastorkonRoundController;
    final piece = dc.currentDish.slots.first;
    await dragTo(tester, source('$piece'), target(dc.currentDish.task.correctRecipients.first.first));
    expect(dc.statusOf(piece), PieceStatus.given);
    await shot(tester, '24_table_l1_correct');

    final balance = ProviderScope.containerOf(tester.element(find.byType(DastorkonScreen))).read(balanceProvider);
    expect(balance, greaterThan(0));

    // «Перезапуск»: новое дерево виджетов и новая загрузка сервисов из той же БД.
    await tester.pumpWidget(const SizedBox());
    await frames(tester, 4);
    await tester.pumpWidget(const BootApp());
    await waitFor(tester, find.text('Салам, Сынак!'));
    final after = ProviderScope.containerOf(tester.element(find.byType(HomeShell))).read(balanceProvider);
    expect(after, balance, reason: 'баланс сохранён после перезапуска');
    expect(find.textContaining('$balance'), findsWidgets);
  });
}
