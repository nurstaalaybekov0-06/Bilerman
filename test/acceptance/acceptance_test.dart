import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/content_loader_test.dart' show FakeBundle;
import '../helpers/app_harness.dart';

/// Приёмка п. 8, пункт 1: «Все пять мини-игр запускаются и проходятся на трёх уровнях».
/// Прохождение — на настоящем контенте: все ответы верные → уровень пройден.
void main() {
  sqfliteFfiInit();

  testWidgets('REQ-8-01 / REQ-4.7-05: каждая из пяти игр открывается с главного экрана за 2 нажатия', (tester) async {
    setScreen(tester, const Size(390, 844));
    final expected = {
      'Туугандар': OptionRoundScreen,
      'Жылкычы': JylkychyScreen,
      'Малчы': OptionRoundScreen,
      'Чечен': OptionRoundScreen,
      'Дасторкон': DastorkonScreen,
    };
    for (final e in expected.entries) {
      await pumpApp(tester, await loadTestServices(tester), location: '/home');
      // Строка игры может быть ниже экрана или под панелью вкладок — прокрутить до неё.
      if (find.text(e.key).evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text(e.key), 200, scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(find.text(e.key).first);
      await settle(tester);
      await tester.tap(find.text(e.key).first);
      await settle(tester);
      // Меню режимов (кадр 04): уровень 1 первого режима.
      await tester.tap(find.text('L1').first);
      await settle(tester);
      expect(find.byWidgetPredicate((w) => w.runtimeType == e.value), findsOneWidget, reason: e.key);
      expect(tester.takeException(), isNull);
    }
  });

  test('REQ-8-01 / REQ-4.1-02: каждый уровень каждой игры проходится; за три уровня — часть юрты', () async {
    final config = await loadConfig(FakeBundle());
    final content = await loadContent(FakeBundle(), config);
    final dir = Directory.systemTemp.createTempSync('bilerman_accept');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = GameStore(await openBilermanDatabase(factory: databaseFactoryFfi, path: '${dir.path}/a.db'));
    final unavailable = <String>[];
    final parts = <GameId, Set<YurtPart>>{};

    Future<RoundSummary?> play(GameId g, int level) async {
      final levels = await store.loadLevels();
      final yurt = await store.loadYurt();
      try {
        switch (g) {
          case GameId.jylkychy:
            final c = await JylkychyRoundController.create(
              level: level,
              config: config,
              content: content,
              store: store,
              levels: levels,
              balance: await store.balance(),
              onBalance: (_) {},
              afterFrame: () async {},
            );
            while (true) {
              for (final s in c.currentHerd) {
                c.catchHorse(s);
                c.drop(s, c.horses[s].horseColor);
              }
              if (await c.next() == NextStep.roundOver) break;
            }
            return c.finish(yurtBefore: yurt);
          case GameId.dastorkon:
            final c = await DastorkonRoundController.create(
              level: level,
              config: config,
              content: content,
              store: store,
              levels: levels,
              balance: await store.balance(),
              onBalance: (_) {},
              afterFrame: () async {},
            );
            while (true) {
              for (final s in c.currentDish.slots) {
                c.drop(s, c.currentDish.task.correctRecipients[c.pieceIndex(s)].first);
              }
              c.confirm();
              if (await c.next() == NextStep.roundOver) break;
            }
            return c.finish(yurtBefore: yurt);
          default:
            final c = await OptionRoundController.create(
              game: g,
              level: level,
              config: config,
              content: content,
              store: store,
              levels: levels,
              balance: await store.balance(),
              onBalance: (_) {},
              afterFrame: () async {},
            );
            while (true) {
              c.answer(c.current.correct);
              if (await c.next() == NextStep.roundOver) break;
            }
            return c.finish(yurtBefore: yurt);
        }
      } on RoundUnavailable {
        unavailable.add('${g.id}-L$level');
        return null;
      }
    }

    for (final g in GameId.values) {
      for (var level = 1; level <= config.levelCount; level++) {
        final s = await play(g, level);
        if (s == null) continue;
        expect(s.outcome.passed, isTrue, reason: '${g.id} L$level');
        expect(s.newlyPassed, isTrue, reason: '${g.id} L$level');
        (parts[g] ??= {}).addAll(s.newParts);
      }
    }
    // С контентом макета (2026-10-09) доступны все уровни всех игр.
    expect(unavailable, isEmpty);
    for (final g in GameId.values) {
      expect(parts[g], {config.yurtParts[g]}, reason: '${g.id}: часть юрты за три уровня');
    }
  });
}
