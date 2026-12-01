@Tags(['review'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/games/placement/placement_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/state/placement_round.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/game_visuals.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/ui/screens/results_screen.dart';
import 'package:bilerman/ui/screens/reward_screen.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../helpers/fonts.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../ui/drag_games_test.dart' show debugOf, source, target;

/// Кадры «живых» анимаций для просмотра глазами (docs/MOTION.md): вход лошади, захват,
/// путь в загон, прилёт с искрами и «+N», отказ, табун. Запуск:
/// `flutter test --no-pub --tags review test/design_review/juice_review_test.dart`.
/// Кадры — в build/design_preview/juice (папка не хранится в репозитории).
void main() {
  final out = Directory('build/design_preview/juice');

  Future<void> shot(WidgetTester tester, String name) async {
    // Корневой слой приложения: кадр целиком, вместе со слоем эффектов.
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${out.path}/$name.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> frames(WidgetTester tester, int n, {int ms = 50}) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(Duration(milliseconds: ms));
    }
  }

  Future<JylkychyRoundController> open(WidgetTester tester, String location) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    final s = await loadTestServices(tester, locale: 'ru');
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, s, location: location);
    await loadVisibleArt(tester);
    return debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
  }

  setUp(() {
    out.createSync(recursive: true);
    GameWorld.ambient = true;
  });
  tearDown(() => GameWorld.ambient = false);

  testWidgets('Жылкычы L1: вход, захват, путь в загон, прилёт, пояснение; затем отказ', (tester) async {
    final c = await open(tester, '/game/jylkychy/play/1');
    expect(tester.takeException(), isNull);
    await shot(tester, 'l1_00_idle');
    await frames(tester, 30);
    await shot(tester, 'l1_01_idle_later');

    final from = tester.getCenter(source(0));
    final pen = tester.getCenter(target(c.horses[0].horseColor));
    final g = await tester.startGesture(from);
    await tester.pump();
    await g.moveTo(from + const Offset(0, -40));
    await frames(tester, 4, ms: 40);
    await shot(tester, 'l1_02_lifted');
    // Отпустили мимо — лошадь возвращается; затем тап → тап: путь через весь луг.
    await g.up();
    await frames(tester, 8);
    await tester.tapAt(from);
    await tester.pump();
    await tester.tapAt(pen);
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await frames(tester, 2, ms: 45);
      await shot(tester, 'l1_03_walk_$i');
    }
    for (var i = 0; i < 6; i++) {
      await frames(tester, 2, ms: 50);
      await shot(tester, 'l1_04_arrive_$i');
    }
    await frames(tester, 12);
    await shot(tester, 'l1_05_reveal');
    expect(c.statusOf(0), HorseStatus.placed);

    // Следующая лошадь — в неверный загон.
    await tapNext(tester);
    await frames(tester, 20);
    final slot = c.currentHerd.first;
    final wrong = c.currentPens.firstWhere((p) => p != c.horses[slot].horseColor);
    final g2 = await tester.startGesture(tester.getCenter(source(slot)));
    await tester.pump();
    await g2.moveTo(tester.getCenter(target(wrong)));
    await tester.pump();
    await g2.up();
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await frames(tester, 2, ms: 45);
      await shot(tester, 'l1_06_refuse_$i');
    }
    await frames(tester, 16);
    await shot(tester, 'l1_07_wrong_reveal');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Жылкычы L2, табун: лошади живут каждая в своём ритме', (tester) async {
    final c = await open(tester, '/game/jylkychy/play/2?mode=herd');
    expect(c.currentHerd.length, greaterThan(1));
    for (var i = 0; i < 4; i++) {
      await shot(tester, 'herd_$i');
      await frames(tester, 28);
    }
    final slot = c.currentHerd.first;
    final g = await tester.startGesture(tester.getCenter(source(slot)));
    await tester.pump();
    await g.moveTo(tester.getCenter(target(c.horses[slot].horseColor)));
    await tester.pump();
    await g.up();
    await frames(tester, 9, ms: 45);
    await shot(tester, 'herd_5_walking_in');
    await frames(tester, 9, ms: 50);
    await shot(tester, 'herd_6_arrived');
    await frames(tester, 20);
    await shot(tester, 'herd_7_after');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Дасторкон L1: кусок летит к гостю, гость кивает; затем отказ', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    final s = await loadTestServices(tester, locale: 'ru');
    await pumpApp(tester, s, location: '/game/dastorkon/play/1');
    await loadVisibleArt(tester);
    final c = debugOf<DastorkonScreen>(tester).debugController! as DastorkonRoundController;
    await frames(tester, 20);
    await shot(tester, 'table_00_idle');
    final right = c.currentDish.task.correctRecipients.first.first;
    final g = await tester.startGesture(tester.getCenter(source(0)));
    await tester.pump();
    await g.moveTo(tester.getCenter(source(0)) + const Offset(30, -60));
    await frames(tester, 4, ms: 40);
    await shot(tester, 'table_01_lifted');
    await g.moveTo(tester.getCenter(target(right)));
    await tester.pump();
    await g.up();
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await frames(tester, 3, ms: 45);
      await shot(tester, 'table_02_serve_$i');
    }
    await frames(tester, 14);
    await shot(tester, 'table_03_reveal');
    await tapNext(tester);
    await frames(tester, 16);
    final t = c.currentDish.task;
    final slot = c.currentDish.slots.first;
    final wrong = t.seats.firstWhere((x) => !t.correctRecipients.first.contains(x));
    final g2 = await tester.startGesture(tester.getCenter(source(slot)));
    await tester.pump();
    await g2.moveTo(tester.getCenter(target(wrong)));
    await tester.pump();
    await g2.up();
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await frames(tester, 3, ms: 45);
      await shot(tester, 'table_04_refuse_$i');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Викторина: верный ответ — искры и «+N» из плитки; итоги с конфетти', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    final s = await loadTestServices(tester, locale: 'ru');
    await pumpApp(tester, s, location: '/game/malchy/play/1');
    await loadVisibleArt(tester);
    await frames(tester, 30);
    await shot(tester, 'quiz_00_question');
    final q = visibleQuestion(tester, s, GameId.malchy);
    await tester.tap(find.widgetWithText(AnswerTile, q.correct));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await frames(tester, 3, ms: 45);
      await shot(tester, 'quiz_01_correct_$i');
    }
    await frames(tester, 12);
    await shot(tester, 'quiz_02_reveal');
    // До конца раунда — и экран итогов с празднованием.
    await tapNext(tester);
    await playRound(tester, s, GameId.malchy);
    for (var i = 0; i < 10; i++) {
      await frames(tester, 3, ms: 50);
      await shot(tester, 'results_$i');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Сборка пословицы: плашка встаёт на место, итог проверки виден на поле', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    final s = await loadTestServices(
      tester,
      locale: 'ru',
      seed: (st) async {
        for (final lv in [1, 2]) {
          await st.commitRoundEnd(
            record: LevelRecord(game: GameId.chechen, level: lv, passed: true, bonusAwarded: true),
            levelBonus: 0,
          );
        }
      },
    );
    await pumpApp(tester, s, location: '/game/chechen/play/3?mode=assemble');
    await loadVisibleArt(tester);
    final c = debugOf<PlacementScreen>(tester).debugController! as PlacementRoundController;
    final t = c.current;
    int tileFor(String slot) => [
      for (var i = 0; i < t.tiles.length; i++) i,
    ].firstWhere((i) => t.tiles[i] == t.answer[slot] && !c.isTileUsed(i));
    // Первые два места — местами наоборот: итог покажет и верные, и неверные.
    final swap = {t.slots[0]: tileFor(t.slots[1]), t.slots[1]: tileFor(t.slots[0])};
    for (final (k, slot) in t.slots.indexed) {
      await tester.tap(source(swap[slot] ?? tileFor(slot)));
      await tester.pump();
      await tester.tap(target(slot));
      await tester.pump();
      if (k == 0) {
        for (var i = 0; i < 6; i++) {
          await frames(tester, 2, ms: 45);
          await shot(tester, 'build_01_snap_$i');
        }
      }
      await frames(tester, 12);
    }
    await shot(tester, 'build_02_filled');
    await tester.tap(find.text('Проверить'));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await frames(tester, 3, ms: 45);
      await shot(tester, 'build_03_verdict_$i');
    }
    await frames(tester, 20);
    await shot(tester, 'build_04_feedback');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Итоги и награда: конфетти с первого кадра', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    await loadAppFonts();
    final s = await loadTestServices(tester, locale: 'ru');
    Widget host(Widget screen) => ProviderScope(
      key: UniqueKey(),
      overrides: [servicesProvider.overrideWithValue(s)],
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ru'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: L10n.localizationsDelegates,
        home: screen,
      ),
    );
    const summary = RoundSummary(
      game: GameId.malchy,
      level: 1,
      outcome: RoundOutcome(
        evaluations: 10,
        correct: 9,
        requiredCorrect: 7,
        answerPoints: 120,
        bonusPoints: 0,
        answers: [],
      ),
      levelBonus: 50,
      balanceAfter: 170,
      mistakes: [],
      newParts: {},
      newlyPassed: true,
    );
    await tester.pumpWidget(host(const ResultsScreen(summary: summary)));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await frames(tester, 3, ms: 50);
      await shot(tester, 'final_results_$i');
    }
    await tester.pumpWidget(host(const RewardScreen(part: YurtPart.kerege)));
    await tester.pump();
    for (var i = 0; i < 14; i++) {
      await frames(tester, 3, ms: 50);
      await shot(tester, 'final_reward_$i');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('Поймай лошадь: шаг, остановка с головой к траве, снова шаг', (tester) async {
    setScreen(tester, const Size(390, 844), dpr: 1);
    final s = await loadTestServices(
      tester,
      locale: 'ru',
      seed: (st) async {
        for (final lv in [1, 2]) {
          await st.commitRoundEnd(
            record: LevelRecord(game: GameId.jylkychy, level: lv, passed: true, bonusAwarded: true),
            levelBonus: 0,
          );
        }
      },
    );
    await pumpApp(tester, s, location: '/game/jylkychy/play/3?mode=catch');
    await loadVisibleArt(tester);
    for (final (ms, name) in [(1000, 'walk'), (1300, 'stop_graze'), (300, 'graze_low'), (700, 'walk_again')]) {
      await frames(tester, ms ~/ 50);
      await shot(tester, 'catch_$name');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
