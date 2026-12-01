import 'dart:async';

import 'package:bilerman/app/app.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/ui/screens/splash_screen.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';

const sizes = {'390x844': Size(390, 844), '360x640': Size(360, 640)};

Future<void> seedProgress(GameStore store) async {
  await store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 340);
  for (final (g, lv) in [
    (GameId.tuugandar, 1),
    (GameId.tuugandar, 2),
    (GameId.tuugandar, 3),
    (GameId.malchy, 1),
    (GameId.chechen, 1),
  ]) {
    await store.commitRoundEnd(
      record: LevelRecord(
        game: g,
        level: lv,
        passed: true,
        bonusAwarded: true,
        bestCorrect: 9,
        bestScore: 150,
        plays: 1,
      ),
      levelBonus: 0,
      newParts: g == GameId.tuugandar && lv == 3 ? {YurtPart.kerege} : const {},
    );
  }
}

Future<void> seedLevel1(GameStore store) async {
  await store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 40);
  await store.commitRoundEnd(
    record: const LevelRecord(
      game: GameId.tuugandar,
      level: 1,
      passed: true,
      bonusAwarded: true,
      bestCorrect: 9,
      bestScore: 160,
      plays: 2,
    ),
    levelBonus: 0,
  );
}

Future<void> seedLevel1Dastorkon(GameStore store) => store.commitRoundEnd(
  record: const LevelRecord(game: GameId.dastorkon, level: 1, passed: true, bonusAwarded: true),
  levelBonus: 0,
);

Future<void> shot(WidgetTester tester, String name) async {
  await loadVisibleArt(tester);
  await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('goldens/$name.png'));
}

void main() {
  for (final e in sizes.entries) {
    group(e.key, () {
      testWidgets('REQ-4.2-01: главный экран (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester, seed: seedProgress), location: '/home');
        await shot(tester, 'home_${e.key}');
      });

      testWidgets('REQ-4.2-02: создание профиля (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester, profile: null), location: '/welcome');
        await tester.enterText(find.byType(TextField), 'Айбек');
        await tester.pumpAndSettle();
        await shot(tester, 'welcome_${e.key}');
      });

      testWidgets('REQ-4.2-04: выбор уровня «Туугандар» (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester, seed: seedLevel1), location: '/game/tuugandar');
        await shot(tester, 'level_select_${e.key}');
      });

      testWidgets('REQ-4.3-01: раунд «Туугандар» — вопрос (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester, seed: seedLevel1), location: '/game/tuugandar/play/1');
        await shot(tester, 'round_${e.key}');
      });

      testWidgets('REQ-4.2-19: раунд — пояснение после неверного ответа (golden)', (tester) async {
        setScreen(tester, e.value);
        final s = await loadTestServices(tester, seed: seedLevel1);
        await pumpApp(tester, s, location: '/game/tuugandar/play/1');
        final q = visibleQuestion(tester, s, GameId.tuugandar);
        final wrong = find.text(q.shown.firstWhere((o) => o != q.correct));
        await tester.ensureVisible(wrong);
        await tester.pumpAndSettle();
        await tester.tap(wrong);
        await settle(tester);
        await shot(tester, 'round_wrong_${e.key}');
      });

      testWidgets('REQ-4.2-20: итоги раунда — бонус, баланс, ошибки, новая часть юрты (golden)', (tester) async {
        setScreen(tester, e.value);
        final s = await loadTestServices(
          tester,
          seed: (store) async {
            await seedLevel1(store);
            await store.commitRoundEnd(
              record: const LevelRecord(game: GameId.tuugandar, level: 2, passed: true, bonusAwarded: true),
              levelBonus: 100,
            );
          },
        );
        await pumpApp(tester, s, location: '/game/tuugandar/play/3');
        await playRound(tester, s, GameId.tuugandar, wrongAt: {3});
        await shot(tester, 'results_${e.key}');
      });

      testWidgets('REQ-4.3-15: раунд «Малчы» (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester), location: '/game/malchy/play/1');
        await shot(tester, 'malchy_${e.key}');
      });

      testWidgets('REQ-4.3-17 / REQ-4.3-18: раунд «Чечен» — пословица и таймер (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester), location: '/game/chechen/play/1?mode=makal');
        await tester.pump(const Duration(seconds: 6));
        await shot(tester, 'chechen_${e.key}');
      });

      testWidgets('выбор уровня «Чечен» — подрежим и «мало заданий» (golden)', (tester) async {
        setScreen(tester, e.value);
        final s = await loadTestServices(
          tester,
          seed: (st) async {
            for (final lv in [1, 2]) {
              await st.commitRoundEnd(
                record: LevelRecord(game: GameId.chechen, level: lv, passed: true, bonusAwarded: true),
                levelBonus: 0,
              );
            }
          },
        );
        await pumpApp(tester, s, location: '/game/chechen');
        await shot(tester, 'level_select_chechen_${e.key}');
      });

      Future<void> passTo(GameStore st, GameId g, int upTo) async {
        for (var lv = 1; lv < upTo; lv++) {
          await st.commitRoundEnd(
            record: LevelRecord(game: g, level: lv, passed: true, bonusAwarded: true),
            levelBonus: 0,
          );
        }
      }

      for (final lv in [1, 3]) {
        testWidgets('REQ-4.3-04 / REQ-4.7-09: «Жылкычы» L$lv (golden)', (tester) async {
          setScreen(tester, e.value);
          final s = await loadTestServices(tester, seed: (st) => passTo(st, GameId.jylkychy, lv));
          await pumpApp(tester, s, location: '/game/jylkychy/play/$lv');
          await shot(tester, 'jylkychy_l${lv}_${e.key}');
        });

        testWidgets('REQ-4.3-22 / REQ-4.7-14: «Дасторкон» L$lv (golden)', (tester) async {
          setScreen(tester, e.value);
          final s = await loadTestServices(tester, seed: (st) => passTo(st, GameId.dastorkon, lv));
          await pumpApp(tester, s, location: '/game/dastorkon/play/$lv');
          await shot(tester, 'dastorkon_l${lv}_${e.key}');
        });
      }

      testWidgets('REQ-4.1-01: Боз үй и профиль (golden)', (tester) async {
        setScreen(tester, e.value);
        await pumpApp(tester, await loadTestServices(tester, seed: seedProgress), location: '/home');
        // Юрта и части — на вкладке «Прогресс» (кадр 07).
        await tester.tap(find.text('Прогресс'));
        await settle(tester);
        await shot(tester, 'yurt_${e.key}');
        await tester.tap(find.text('Профиль'));
        await settle(tester);
        await shot(tester, 'profile_${e.key}');
      });
    });
  }

  testWidgets('REQ-4.2-20: итоги непройденного раунда (golden)', (tester) async {
    setScreen(tester, sizes['390x844']!);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1');
    await playRound(tester, s, GameId.tuugandar, wrongAt: {0, 2, 5, 7});
    await shot(tester, 'results_failed_390x844');
  });

  testWidgets('REQ-4.8-31: «Туугандар» — обратный режим (golden)', (tester) async {
    setScreen(tester, sizes['390x844']!);
    await pumpApp(tester, await loadTestServices(tester), location: '/game/tuugandar/play/1?mode=find');
    await shot(tester, 'tuugandar_find_390x844');
  });

  testWidgets('REQ-4.8-32: «Собери дерево» (golden)', (tester) async {
    setScreen(tester, sizes['390x844']!);
    final s = await loadTestServices(
      tester,
      seed: (st) async {
        for (final lv in [1, 2]) {
          await st.commitRoundEnd(
            record: LevelRecord(game: GameId.tuugandar, level: lv, passed: true, bonusAwarded: true),
            levelBonus: 0,
          );
        }
      },
    );
    await pumpApp(tester, s, location: '/game/tuugandar/play/3?mode=build');
    await shot(tester, 'tuugandar_build_390x844');
  });

  testWidgets('REQ-4.8-34: «Вырасти животное» (golden)', (tester) async {
    for (final size in ['390x844', '360x640']) {
      setScreen(tester, sizes[size]!);
      await pumpApp(tester, await loadTestServices(tester), location: '/game/malchy/play/1?mode=grow');
      await shot(tester, 'malchy_grow_$size');
    }
  });

  testWidgets('REQ-4.8-37: загадка по строчкам, открыты 2 из 3 (golden, кадр 35)', (tester) async {
    setScreen(tester, sizes['360x640']!);
    await pumpApp(tester, await loadTestServices(tester), location: '/game/chechen/play/1?mode=lines');
    // Advance the live timer frame by frame so retained HUD layers are painted
    // just as they are during play, rather than capturing a 10-second frame jump.
    for (var i = 0; i < 208; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await shot(tester, 'chechen_riddle_lines_360x640');
  });

  testWidgets('REQ-4.8-39: неожиданный гость — всё разложено, кнопка подтверждения (golden, кадр 37)', (tester) async {
    setScreen(tester, sizes['360x640']!);
    final s = await loadTestServices(tester, seed: seedLevel1Dastorkon);
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
    final c = (tester.state(find.byType(DastorkonScreen)) as RoundDebug).debugController! as DastorkonRoundController;
    final t = c.currentDish.task;
    for (final slot in c.currentDish.slots) {
      final to = slot == c.currentDish.slots.first ? t.seats.last : t.correctRecipients[c.pieceIndex(slot)].first;
      await tester.tap(find.byWidgetPredicate((w) => w is DragSource && w.id == '$slot'));
      await tester.pump();
      await tester.tap(find.byWidgetPredicate((w) => w is DropTarget && w.id == to));
      // Места расходятся анимацией, когда садится гость: дождаться её конца.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tester.pump(const Duration(seconds: 3));
    await shot(tester, 'dastorkon_guest_360x640');
  });

  testWidgets('REQ-4.8-39: уровень 3 — 8 мест с гостем по сетке (golden, кадр 37)', (tester) async {
    setScreen(tester, sizes['360x640']!);
    final s = await loadTestServices(
      tester,
      seed: (st) async {
        for (final lv in [1, 2]) {
          await st.commitRoundEnd(
            record: LevelRecord(game: GameId.dastorkon, level: lv, passed: true, bonusAwarded: true),
            levelBonus: 0,
          );
        }
      },
    );
    await pumpApp(tester, s, location: '/game/dastorkon/play/3?mode=guest');
    final c = (tester.state(find.byType(DastorkonScreen)) as RoundDebug).debugController! as DastorkonRoundController;
    for (final slot in c.currentDish.slots.take(2)) {
      await tester.tap(find.byWidgetPredicate((w) => w is DragSource && w.id == '$slot'));
      await tester.pump();
      await tester.tap(find.byWidgetPredicate((w) => w is DropTarget && w.id == 'ene'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tester.pump(const Duration(seconds: 3));
    await shot(tester, 'dastorkon_guest8_360x640');
  });

  testWidgets('REQ-4.8-35: возрастная шкала (golden)', (tester) async {
    setScreen(tester, sizes['360x640']!);
    await pumpApp(tester, await loadTestServices(tester), location: '/game/malchy/play/1?mode=scale');
    await shot(tester, 'malchy_scale_360x640');
  });

  testWidgets('REQ-4.2-03: раунд на русском (golden)', (tester) async {
    setScreen(tester, sizes['390x844']!);
    await pumpApp(
      tester,
      await loadTestServices(tester, seed: seedLevel1, locale: 'ru'),
      location: '/game/tuugandar/play/1',
    );
    await shot(tester, 'round_ru_390x844');
  });

  testWidgets('сплэш (golden)', (tester) async {
    setScreen(tester, sizes['390x844']!);
    await loadAppFonts();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ky'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: L10n.localizationsDelegates,
        home: const SplashScreen(),
      ),
    );
    // Знак дорисовывается пером ~1,4 с — снимок после появления.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, 'splash_390x844');
    // Остановить бесконечный лоадер перед завершением теста.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('BootApp показывает сплэш, пока грузится', (tester) async {
    await loadAppFonts();
    await tester.pumpWidget(BootApp(loader: () => Completer<AppServices>().future));
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
