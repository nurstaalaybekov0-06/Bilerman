import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/games/placement/placement_screen.dart';
import 'package:bilerman/juice/juice_layer.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/state/placement_round.dart';
import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman/ui/kit/feast_art.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/game_visuals.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/kit/portrait_art.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman/ui/screens/results_screen.dart';
import 'package:bilerman/ui/screens/reward_screen.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, passLevel, phone, source, target;

JuiceController juiceOf(WidgetTester t, Type inside) => JuiceLayer.maybeOf(t.element(find.byType(inside).first))!;

String balanceText(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('balance-text'))).data!;

Future<void> frames(WidgetTester tester, int n, {int ms = 40}) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

/// Отпустить предмет над целью, не дожидаясь конца анимаций.
Future<void> dropOn(WidgetTester tester, Finder from, Finder to) async {
  final g = await tester.startGesture(tester.getCenter(from));
  await tester.pump();
  await g.moveTo(tester.getCenter(to));
  await tester.pump();
  await g.up();
  await tester.pump();
}

final _ky = lookupL10n(const Locale('ky'));

void main() {
  group('Дасторкон', () {
    DastorkonRoundController ctl(WidgetTester t) =>
        debugOf<DastorkonScreen>(t).debugController! as DastorkonRoundController;

    testWidgets('REQ-4.3-28: верно — кусок ложится на тарелку по прилёту, гость кивает, «+N» летит к балансу', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      final right = c.currentDish.task.correctRecipients.first.first;
      final j = juiceOf(tester, RoundTopBar);

      await dropOn(tester, source(0), target(right));
      expect(c.statusOf(0), PieceStatus.given, reason: 'оценка записана сразу');
      expect(find.byType(GuestPlate), findsNothing, reason: 'кусок ещё летит');
      expect(find.byType(FeedbackCard), findsNothing);
      expect(j.game.idle, isTrue, reason: 'искры — по прилёту');

      await frames(tester, 12); // ≈ 480 мс: кусок долетел (420 мс)
      expect(find.byType(GuestPlate), findsOneWidget);
      expect(j.game.liveNodes, greaterThanOrEqualTo(3));
      expect(balanceText(tester), '0', reason: 'число ждёт прилёта «+N»');

      await settle(tester);
      expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.correct);
      expect(balanceText(tester), '10');
      expect(j.game.paused, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REQ-4.3-29: неверно — отказ виден на столе, на тарелку кусок не попадает, затем пояснение', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      final t = c.currentDish.task;
      final wrong = t.seats.firstWhere((x) => !t.correctRecipients.first.contains(x));

      await dropOn(tester, source(0), target(wrong));
      expect(c.statusOf(0), PieceStatus.failed);
      expect(find.byType(FeedbackCard), findsNothing, reason: 'сначала видно отказ');
      expect(find.text(_ky.pieceReturned), findsNothing, reason: 'ошибка — не «вернулся без штрафа»');
      await frames(tester, 4);
      expect(juiceOf(tester, RoundTopBar).game.liveNodes, 2, reason: 'мягкая вспышка и кольцо');
      expect(find.byType(GuestPlate), findsNothing);

      await settle(tester);
      expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.wrong);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Гость: «Подтвердить» дважды — оценка одна, реакции гостей видны до сводного листа', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.dastorkon, 1));
      await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=guest');
      final c = ctl(tester);
      String rightFor(int slot) => c.currentDish.task.correctRecipients[c.pieceIndex(slot)].first;
      while (c.currentDish.slots.any((x) => c.statusOf(x) == PieceStatus.plate)) {
        final slot = c.currentDish.slots.firstWhere((x) => c.statusOf(x) == PieceStatus.plate);
        await tester.tap(source(slot));
        await tester.pump();
        await tester.tap(target(rightFor(slot)));
        await settle(tester);
      }
      final confirm = find.widgetWithText(BButton, _ky.confirmShort);
      await tester.tap(confirm);
      await tester.pump();
      await tester.tap(confirm, warnIfMissed: false);
      await tester.pump();
      expect(c.phase, DishPhase.explained);
      expect(find.byType(SummaryCard), findsNothing, reason: 'сначала — реакции за столом');
      final answered = c.session.answeredCount;
      await settle(tester);
      expect(find.byType(SummaryCard), findsOneWidget);
      expect(c.session.answeredCount, answered);
      expect(await tester.runAsync(s.store.balance), greaterThanOrEqualTo(4 * 10 + 20));
      expect(juiceOf(tester, RoundTopBar).game.idle, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«Назад» посреди полёта куска: без исключений и тикеров', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      await dropOn(tester, source(0), target(c.currentDish.task.correctRecipients.first.first));
      await frames(tester, 4);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Ошибка «нажатием» не глушит подпись «вернулась · без штрафа» у следующего промаха', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/2?mode=herd');
    final c = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
    final herd = c.currentHerd;
    final first = herd.first;
    final wrong = c.currentPens.firstWhere((p) => p != c.horses[first].horseColor);
    // Ошибка нажатием: лошадь не возвращается полётом.
    await tester.tap(source(first));
    await tester.pump();
    await tester.tap(target(wrong));
    await settle(tester);
    expect(c.statusOf(first), HorseStatus.failed);
    // Следующую отпустили мимо загонов — это честное «вернулась без штрафа».
    final second = herd[1];
    final g = await tester.startGesture(tester.getCenter(source(second)));
    await tester.pump();
    await g.moveBy(const Offset(30, 12));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(find.text(_ky.horseReturned), findsOneWidget);
    expect(c.statusOf(second), HorseStatus.meadow);
    await settle(tester);
  });

  group('Сборки', () {
    PlacementRoundController ctl(WidgetTester t) =>
        debugOf<PlacementScreen>(t).debugController! as PlacementRoundController;

    int tileFor(PlacementRoundController c, String slot) {
      final t = c.current;
      return [
        for (var i = 0; i < t.tiles.length; i++) i,
      ].firstWhere((i) => t.tiles[i] == t.answer[slot] && !c.isTileUsed(i));
    }

    Finder checkButton() => find.widgetWithText(BButton, _ky.checkButton);

    Future<AppServices> services(WidgetTester tester) => loadTestServices(
      tester,
      seed: (st) async {
        for (var l = 1; l < 3; l++) {
          await passLevel(st, GameId.tuugandar, l);
        }
      },
    );

    testWidgets('REQ-4.8-32: плашка встаёт с откликом; «Проверить» дважды — одна оценка, итог виден на поле', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await services(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/3?mode=build');
      final c = ctl(tester);
      final j = juiceOf(tester, RoundTopBar);
      final first = c.current.slots.first;

      await tester.tap(source(tileFor(c, first)));
      await tester.pump();
      await tester.tap(target(first));
      await tester.pump();
      expect(c.tileAt(first), c.current.answer[first], reason: 'плашка поставлена сразу');
      expect(j.game.idle, isTrue, reason: 'кольцо — когда плашка долетит');
      await frames(tester, 12);
      expect(j.game.liveNodes, 1, reason: 'кольцо «встала на место»');
      await settle(tester);

      for (final slot in c.current.slots.skip(1)) {
        await tester.tap(source(tileFor(c, slot)));
        await tester.pump();
        await tester.tap(target(slot));
        await settle(tester);
      }
      await tester.tap(checkButton());
      await tester.pump();
      await tester.tap(checkButton(), warnIfMissed: false);
      await tester.pump();
      expect(c.phase, isNot(PlacementPhase.placing));
      expect(c.lastAnswers, hasLength(1));
      expect(find.byType(FeedbackCard), findsNothing, reason: 'сначала итог на самом поле');
      await settle(tester);
      expect(find.byType(FeedbackCard), findsOneWidget);
      expect(await tester.runAsync(s.store.balance), 10);
      expect(balanceText(tester), '10');
      expect(j.game.idle, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Неверная сборка: мягкая вспышка, затем пояснение; повторная проверка невозможна', (tester) async {
      setScreen(tester, phone);
      final s = await services(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/3?mode=build');
      final c = ctl(tester);
      final slots = c.current.slots;
      // Плашки первых двух мест — наоборот.
      final swapped = {slots[0]: tileFor(c, slots[1]), slots[1]: tileFor(c, slots[0])};
      for (final slot in slots) {
        await tester.tap(source(swapped[slot] ?? tileFor(c, slot)));
        await tester.pump();
        await tester.tap(target(slot));
        await settle(tester);
      }
      await tester.tap(checkButton());
      await frames(tester, 3);
      expect(c.lastCorrect, isFalse);
      expect(juiceOf(tester, RoundTopBar).game.liveNodes, 2);
      await settle(tester);
      expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.wrong);
      expect(await tester.runAsync(s.store.balance), 0);
    });
  });

  group('Викторина', () {
    OptionRoundController ctl(WidgetTester t) =>
        debugOf<OptionRoundScreen>(t).debugController! as OptionRoundController;

    testWidgets('REQ-4.7-08: верный ответ — искры и «+N» из плитки, число баланса бежит после прилёта', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final q = visibleQuestion(tester, s, GameId.tuugandar);
      final j = juiceOf(tester, RoundTopBar);
      await tester.tap(find.widgetWithText(AnswerTile, q.correct));
      await tester.pump();
      expect(ctl(tester).session.answeredCount, 1, reason: 'ответ засчитан сразу');
      expect(j.game.idle, isTrue, reason: 'отклик — когда плитка окрасится');
      await frames(tester, 8); // 320 мс: плитка окрашена (260 мс)
      expect(j.game.liveNodes, greaterThanOrEqualTo(3));
      expect(balanceText(tester), '0');
      await settle(tester);
      expect(find.byType(FeedbackCard), findsOneWidget);
      expect(balanceText(tester), '10');
      expect(j.game.paused, isTrue);
    });

    testWidgets('Неверный ответ и двойной тап: одна оценка, мягкая вспышка без искр', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final q = visibleQuestion(tester, s, GameId.tuugandar);
      final wrong = q.shown.firstWhere((o) => o != q.correct);
      final j = juiceOf(tester, RoundTopBar);
      await tester.tap(find.widgetWithText(AnswerTile, wrong));
      await tester.pump();
      await tester.tap(find.widgetWithText(AnswerTile, q.correct), warnIfMissed: false);
      await tester.pump();
      await frames(tester, 8);
      expect(ctl(tester).session.answeredCount, 1);
      expect(j.game.liveNodes, 2);
      expect(j.game.liveParticles, 0);
      await settle(tester);
      expect(tester.widget<FeedbackCard>(find.byType(FeedbackCard)).kind, FeedbackKind.wrong);
      expect(balanceText(tester), '0');
    });

    testWidgets('Обратный режим: искры и «+N» — от выбранного человека на дереве, а не из центра экрана', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
      final key = tester.allWidgets
          .map((w) => w.key)
          .whereType<ValueKey<String>>()
          .firstWhere((k) => k.value.startsWith('question-'));
      final id = key.value.substring('question-'.length);
      final base = s.content.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList();
      final q = reverseQuestions(base: base, trees: s.content.trees).firstWhere((x) => x.id == id);
      final node = find.byKey(ValueKey('node-${q.target}'));
      final nodeCenter = tester.getCenter(node);
      await tester.tap(node);
      await tester.pump();
      await tester.tap(find.text(_ky.checkButton));
      await frames(tester, 8);
      final j = juiceOf(tester, RoundTopBar);
      final spots = [
        for (final c in j.game.children.whereType<PositionComponent>())
          if (c.position != Vector2.zero()) Offset(c.position.x, c.position.y),
      ];
      expect(spots, isNotEmpty);
      // Слой эффектов лежит на весь экран с нуля — его координаты совпадают с экранными.
      expect(spots.any((p) => (p - nodeCenter).distance < 2), isTrue, reason: 'кольцо — на выбранном человеке');
      await settle(tester);
    });

    testWidgets('«Назад» сразу после ответа: таймеры отклика не срабатывают на закрытом экране', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final q = visibleQuestion(tester, s, GameId.tuugandar);
      await tester.tap(find.widgetWithText(AnswerTile, q.correct));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REQ-4.9-08: упрощённая графика — слоя Flame нет, пояснение и баланс сразу', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(
        tester,
        seed: (store) => store.saveSettings(const AppSettings(simpleGraphics: true)),
      );
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final q = visibleQuestion(tester, s, GameId.tuugandar);
      expect(find.byWidgetPredicate((w) => w is GameWidget), findsNothing);
      await tester.tap(find.widgetWithText(AnswerTile, q.correct));
      await tester.pump();
      expect(find.byType(FeedbackCard), findsOneWidget);
      await settle(tester);
      expect(balanceText(tester), '10');
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('Итоги и награда', () {
    RoundSummary summary({required bool passed}) => RoundSummary(
      game: GameId.tuugandar,
      level: 1,
      outcome: RoundOutcome(
        evaluations: 10,
        correct: passed ? 9 : 3,
        requiredCorrect: 7,
        answerPoints: passed ? 90 : 30,
        bonusPoints: 0,
        answers: const [],
      ),
      levelBonus: passed ? 50 : 0,
      balanceAfter: passed ? 140 : 30,
      mistakes: const [],
      newParts: const {},
      newlyPassed: passed,
    );

    testWidgets('Пройденный уровень празднуется конфетти, непройденный — нет', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);

      Future<JuiceController> open({required bool passed}) async {
        await tester.pumpWidget(_host(s, ResultsScreen(summary: summary(passed: passed))));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        return JuiceLayer.maybeOf(tester.element(find.byType(CountUp).first))!;
      }

      final failed = await open(passed: false);
      await frames(tester, 14);
      expect(failed.game.idle, isTrue);
      await tester.pumpWidget(const SizedBox());

      final passed = await open(passed: true);
      expect(passed.game.idle, isTrue, reason: 'празднование — после входа экрана');
      await frames(tester, 12);
      expect(passed.game.liveParticles, 72);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(passed.game.idle, isTrue);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Награда: конфетти — когда новая часть юрты дорисована; закрытие экрана раньше — без таймеров', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await tester.pumpWidget(_host(s, const RewardScreen(part: YurtPart.kerege)));
      await tester.pump();
      final j = JuiceLayer.maybeOf(tester.element(find.byType(BButton).first))!;
      await frames(tester, 25); // 1 с: перо ещё рисует
      expect(j.game.idle, isTrue);
      await frames(tester, 16); // ≈ 1,64 с
      expect(j.game.liveParticles, 72);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(_host(s, const RewardScreen(part: YurtPart.kerege)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull, reason: 'отложенное празднование отменено вместе с экраном');
    });
  });

  group('Живые герои (GameWorld.ambient)', () {
    setUp(() => GameWorld.ambient = true);
    tearDown(() => GameWorld.ambient = false);

    testWidgets('Портрет и животное «дышат», «уменьшить движение» их останавливает', (tester) async {
      Widget scene({required bool reduced}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const GameMotionScope(
            simple: false,
            child: Column(
              children: [
                FamilyPortrait(relative: 'ata'),
                IdleBreath(child: SizedBox(width: 80, height: 60)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(scene(reduced: false));
      await tester.pump(const Duration(milliseconds: 1500));
      // Приветствие портрета закончилось, остались два тикера idle-жизни.
      expect(tester.binding.transientCallbackCount, 2);
      await tester.pumpWidget(scene(reduced: true));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Таймер: в последние 5 секунд число «тикает» и останавливается', (tester) async {
    Widget strip(int seconds) => MaterialApp(
      theme: buildTheme(),
      locale: const Locale('ru'),
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: L10n.localizationsDelegates,
      home: Scaffold(
        body: Center(
          child: TimerStrip(secondsLeft: seconds, fraction: seconds / 30),
        ),
      ),
    );
    await tester.pumpWidget(strip(9));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    // Пока времени много, толчка нет: ключ пульса не привязан к секунде.
    expect(find.byKey(const ValueKey(9)), findsNothing);
    await tester.pumpWidget(strip(4));
    await tester.pump();
    // В последние 5 секунд — новый толчок на каждую секунду (свой ключ у каждой).
    final pulse = tester.widget<TweenAnimationBuilder<double>>(find.byKey(const ValueKey(4)));
    expect(pulse.tween.begin, greaterThan(1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });
}

Widget _host(AppServices s, Widget screen) => ProviderScope(
  key: UniqueKey(),
  overrides: [servicesProvider.overrideWithValue(s)],
  child: MaterialApp(
    theme: buildTheme(),
    locale: const Locale('ky'),
    supportedLocales: L10n.supportedLocales,
    localizationsDelegates: L10n.localizationsDelegates,
    home: screen,
  ),
);
