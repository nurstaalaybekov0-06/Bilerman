@Tags(['review'])
library;

import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/placement/placement_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/state/placement_round.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/seeds.dart';
import '../helpers/app_harness.dart';

/// Снимки экранов для сверки с кадрами макета (docs/REDESIGN.md, R6).
/// Не проверка, а «фотосессия»: `flutter test --update-goldens --tags review test/design_review`.
Future<void> snap(WidgetTester tester, String name) async {
  await precacheImages(tester);
  await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('shots/$name.png'));
}

/// Дождаться декодирования всех картинок на экране (иначе снимок без арта).
Future<void> precacheImages(WidgetTester tester) => loadVisibleArt(tester);

void main() {
  const size = Size(390, 844);

  testWidgets('02 профиль — пусто', (tester) async {
    setScreen(tester, size);
    await pumpApp(tester, await loadTestServices(tester, profile: null, locale: 'ru'), location: '/welcome');
    await snap(tester, '02_create_empty');
  });

  for (final lang in ['ru', 'ky']) {
    testWidgets('03 главная — $lang', (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedProgress, locale: lang),
        location: '/home',
      );
      await snap(tester, '03_home_$lang');
    });
  }

  testWidgets('03 главная — 0/6', (tester) async {
    setScreen(tester, size);
    await pumpApp(tester, await loadTestServices(tester, locale: 'ru'), location: '/home');
    await snap(tester, '03_home_0');
  });

  for (final tab in ['progress', 'profile', 'settings']) {
    testWidgets('вкладка $tab', (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedProgress, locale: 'ru'),
        location: '/home?tab=$tab',
      );
      await snap(tester, 'tab_$tab');
    });
  }

  for (final g in GameId.values) {
    testWidgets('04 меню ${g.id}', (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedProgress, locale: 'ru'),
        location: '/game/${g.id}',
      );
      await snap(tester, '04_menu_${g.id}');
    });
  }

  for (final (name, passed, bonus) in [('passed', true, 100), ('failed', false, 0), ('repeat', true, 0)]) {
    testWidgets('05 итоги $name', (tester) async {
      setScreen(tester, size);
      final s = await loadTestServices(tester, seed: seedProgress, locale: 'ru');
      final summary = RoundSummary(
        game: GameId.tuugandar,
        level: 2,
        outcome: RoundOutcome(
          evaluations: 10,
          correct: passed ? 8 : 6,
          requiredCorrect: 7,
          answerPoints: passed ? 100 : 60,
          bonusPoints: 0,
          answers: const [],
        ),
        levelBonus: bonus,
        balanceAfter: 440,
        newParts: const {},
        mistakes: const [
          RoundMistake(explanation: Bilingual('', ''), given: 'Абысын', correct: 'Жеңе'),
          RoundMistake(explanation: Bilingual('', ''), given: null, correct: 'Кайын ага'),
        ],
        newlyPassed: passed && bonus > 0,
      );
      await pumpApp(tester, s, location: '/results', extra: summary);
      await snap(tester, '05_results_$name');
    });
  }

  for (final (name, route) in [
    ('06_reward', '/reward/uuk'),
    ('06_reward_tunduk', '/reward/tunduk'),
    ('10_graphics', '/graphics'),
    ('11_content_error', '/unavailable/tuugandar'),
    ('14_mistakes_empty', '/mistakes'),
  ]) {
    testWidgets(name, (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedProgress, locale: 'ru'),
        location: route,
      );
      await snap(tester, name);
    });
  }

  testWidgets('14 ошибки — список', (tester) async {
    setScreen(tester, size);
    final s = await loadTestServices(
      tester,
      seed: (GameStore store) async {
        await seedProgress(store);
        final now = DateTime(2026, 10, 8);
        for (final (id, g, streak) in [
          ('tg-001', GameId.tuugandar, 1),
          ('ml-003', GameId.malchy, 0),
          ('ch-001', GameId.chechen, 0),
        ]) {
          await store.applyMistake(
            MistakeUpsert(
              MistakeEntry(
                questionId: id,
                game: g,
                level: 1,
                mistakesCount: 1,
                correctStreak: streak,
                lastAnswerAt: now,
              ),
            ),
          );
        }
      },
      locale: 'ru',
    );
    await pumpApp(tester, s, location: '/mistakes');
    await snap(tester, '14_mistakes_list');
  });

  for (final (name, route) in [
    ('15_family', '/game/tuugandar/play/1'),
    ('16_herd', '/game/malchy/play/1'),
    ('17_makal', '/game/chechen/play/1'),
    ('18_riddle', '/game/chechen/play/1?mode=tabyshmak'),
    ('19_horse_l1', '/game/jylkychy/play/1'),
    ('20_horse_l2', '/game/jylkychy/play/2'),
    ('21_horse_l3', '/game/jylkychy/play/3'),
    ('22_horse_herd', '/game/jylkychy/play/2?mode=herd'),
    ('36_catch', '/game/jylkychy/play/3?mode=catch'),
    ('30_reverse', '/game/tuugandar/play/1?mode=find'),
    ('32_grow', '/game/malchy/play/1?mode=grow'),
  ]) {
    testWidgets(name, (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedAll, locale: 'ru'),
        location: route,
      );
      await snap(tester, name);
    });
  }

  // Сборки (кадры 31, 33, 34): ожидание, всё расставлено, верно; у пословицы — и «время вышло».
  for (final (name, route) in [
    ('31_tree', '/game/tuugandar/play/3?mode=build'),
    ('33_scale', '/game/malchy/play/3?mode=scale'),
    ('34_proverb', '/game/chechen/play/3?mode=assemble'),
  ]) {
    testWidgets(name, (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seedAll, locale: 'ru'),
        location: route,
      );
      await snap(tester, '${name}_wait');
      final c = (tester.state(find.byType(PlacementScreen)) as RoundDebug).debugController! as PlacementRoundController;
      final t = c.current;
      final used = <int>{};
      for (final slot in t.slots) {
        final tile = [
          for (var i = 0; i < t.tiles.length; i++) i,
        ].firstWhere((i) => t.tiles[i] == t.answer[slot] && !used.contains(i));
        used.add(tile);
        c.place(slot, tile);
      }
      // Два кадра: первый запускает анимацию цвета мест, второй — её конец.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await snap(tester, '${name}_check');
      await tester.tap(find.text('Проверить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await snap(tester, '${name}_correct');
    });
  }

  // Задание дня и финал (кадры 12, 13): экраны старта.
  for (final (name, route, seed) in [
    ('12_daily_start', '/daily', seedAll),
    ('13_final_locked', '/exam', seedAll),
    ('13_final_open', '/exam', seedParts),
  ]) {
    testWidgets(name, (tester) async {
      setScreen(tester, size);
      await pumpApp(
        tester,
        await loadTestServices(tester, seed: seed, locale: 'ru'),
        location: route,
      );
      await snap(tester, name);
    });
  }

  testWidgets('37_guest_new', (tester) async {
    setScreen(tester, size);
    await pumpApp(
      tester,
      await loadTestServices(tester, seed: seedAll, locale: 'ru'),
      location: '/game/dastorkon/play/3?mode=guest',
    );
    final c = (tester.state(find.byType(DastorkonScreen)) as RoundDebug).debugController! as DastorkonRoundController;
    for (final slot in c.currentDish.slots.take(2)) {
      await tester.tap(find.byWidgetPredicate((w) => w is DragSource && w.id == '$slot'));
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is DropTarget && w.id == c.currentDish.task.correctRecipients[c.pieceIndex(slot)].first,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tester.pump(const Duration(seconds: 3));
    await snap(tester, '37_guest_new');
  });

  testWidgets('34_proverb_timeout', (tester) async {
    setScreen(tester, size);
    await pumpApp(
      tester,
      await loadTestServices(tester, seed: seedAll, locale: 'ru'),
      location: '/game/chechen/play/3?mode=assemble',
    );
    final c = (tester.state(find.byType(PlacementScreen)) as RoundDebug).debugController! as PlacementRoundController;
    c.timeout(const Duration(seconds: 30));
    await tester.pump();
    await snap(tester, '34_proverb_timeout');
  });
}

/// Пять частей юрты — финал открыт (кадр 13 «open»).
Future<void> seedParts(GameStore store) async {
  await seedAll(store);
  for (final p in [YurtPart.kerege, YurtPart.uuk, YurtPart.eshik, YurtPart.tuurduk, YurtPart.chiy]) {
    await store.commitRoundEnd(
      record: LevelRecord(game: GameId.values[p.index], level: 3, passed: true, bonusAwarded: true),
      levelBonus: 0,
      newParts: {p},
    );
  }
}

/// Все уровни открыты — раунды любого уровня доступны для снимка.
Future<void> seedAll(GameStore store) async {
  await store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 240);
  for (final g in GameId.values) {
    for (final lv in [1, 2]) {
      await store.commitRoundEnd(
        record: LevelRecord(
          game: g,
          level: lv,
          passed: true,
          bonusAwarded: true,
          bestCorrect: 8,
          bestTotal: 10,
          plays: 1,
        ),
        levelBonus: 0,
      );
    }
  }
}
