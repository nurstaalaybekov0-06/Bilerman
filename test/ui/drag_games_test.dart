import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/option_scenes.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

const phone = Size(390, 844);
const small = Size(360, 640);

RoundDebug debugOf<T extends StatefulWidget>(WidgetTester tester) => tester.state(find.byType(T)) as RoundDebug;

Finder target(String id) => find.byWidgetPredicate((w) => w is DropTarget && w.id == id);
Finder source(int slot) => find.byWidgetPredicate((w) => w is DragSource && w.id == '$slot');

Future<void> dragTo(WidgetTester tester, Finder from, Finder to) async {
  final g = await tester.startGesture(tester.getCenter(from));
  await tester.pump();
  await g.moveTo(tester.getCenter(from) + const Offset(0, -30));
  await tester.pump();
  await g.moveTo(tester.getCenter(to));
  await tester.pump();
  await g.up();
  await settle(tester);
}

Future<void> passLevel(GameStore s, GameId g, int level) => s.commitRoundEnd(
  record: LevelRecord(game: g, level: level, passed: true, bonusAwarded: true),
  levelBonus: 0,
);

void main() {
  group('Жылкычы', () {
    JylkychyRoundController ctl(WidgetTester t) =>
        debugOf<JylkychyScreen>(t).debugController! as JylkychyRoundController;

    testWidgets(
      'REQ-4.3-04 / REQ-4.3-05 / REQ-4.3-06 / REQ-8-08 / REQ-4.2-19: перетаскивание в верный загон — +10, звук, пояснение',
      (tester) async {
        setScreen(tester, phone);
        final s = await loadTestServices(tester);
        final sfx = RecordingSfx();
        await pumpApp(tester, s, location: '/game/jylkychy/play/1', sfx: sfx);
        final c = ctl(tester);
        expect(c.currentPens, hasLength(3));
        // Одна лошадь; на самой лошади названия масти нет (только номер).
        expect(c.currentHerd, hasLength(1));
        final coat = s.content.horseColors[c.horses[0].horseColor]!.name.ky;
        expect(find.descendant(of: source(0), matching: find.text(coat)), findsNothing);
        await dragTo(tester, source(0), target(c.horses[0].horseColor));
        expect(c.statusOf(0), HorseStatus.placed);
        // Взял лошадь — щелчок, ответ — «верно», лошадь вошла в загон — «тук» (docs/MOTION.md).
        expect(sfx.played, [Sfx.pick, Sfx.correct, Sfx.drop]);
        expect(find.text('Туура!'), findsOneWidget);
        expect(await tester.runAsync(s.store.balance), 10);
      },
    );

    testWidgets('REQ-4.3-10: неверный загон — лошадь не заходит, верный подсвечен, ошибка засчитана', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      final wrong = c.currentPens.firstWhere((p) => p != c.horses[0].horseColor);
      await dragTo(tester, source(0), target(wrong));
      expect(c.statusOf(0), HorseStatus.failed);
      expect(find.text('Туура эмес'), findsOneWidget);
    });

    testWidgets('REQ-4.3-07: отпускание мимо загонов — лошадь вернулась, ничего не засчитано', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      final g = await tester.startGesture(tester.getCenter(source(0)));
      await g.moveBy(const Offset(0, -20));
      await tester.pump();
      await g.up();
      await settle(tester);
      expect(c.statusOf(0), HorseStatus.meadow);
      expect(c.session.answeredCount, 0);
    });

    testWidgets('REQ-4.4-04: жест прерван (отмена, сворачивание) — лошадь возвращается, ошибки нет', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      var g = await tester.startGesture(tester.getCenter(source(0)));
      await g.moveTo(tester.getCenter(target(c.currentPens.first)));
      await tester.pump();
      await g.cancel();
      await settle(tester);
      expect(c.session.answeredCount, 0);
      g = await tester.startGesture(tester.getCenter(source(0)));
      await g.moveTo(tester.getCenter(target(c.currentPens.first)));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await g.up();
      await settle(tester);
      expect(c.session.answeredCount, 0);
      expect(c.statusOf(0), HorseStatus.meadow);
    });

    testWidgets('REQ-4.3-08: тап по лошади, затем по загону', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      await tester.tap(source(0));
      await tester.pump();
      await tester.tap(target(c.horses[0].horseColor));
      await settle(tester);
      expect(c.statusOf(0), HorseStatus.placed);
    });

    testWidgets('REQ-4.9-10 / REQ-4.9-02: во время перетаскивания экран не перестраивается; цель подсвечена сразу', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      final dbg = debugOf<JylkychyScreen>(tester);
      final g = await tester.startGesture(tester.getCenter(source(0)));
      await tester.pump();
      // Начало жеста («взяли» лошадь) — одна перестройка допустима; дальше — ни одной.
      await g.moveBy(const Offset(0, -20));
      await tester.pump();
      final before = dbg.debugBuilds;
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(0, -15));
        await tester.pump();
      }
      await g.moveTo(tester.getCenter(target(c.currentPens.last)));
      await tester.pump();
      expect(dbg.debugBuilds, before, reason: 'жест не должен перестраивать экран');
      final pen = tester.widget<DropTarget>(target(c.currentPens.last));
      expect(pen.controller.hover, c.currentPens.last);
      await g.cancel();
      await settle(tester);
    });

    testWidgets('REQ-4.9-10: за кадр движения пальца перерисовывается только слой предмета (ревью гейта C)', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = ctl(tester);
      final g = await tester.startGesture(tester.getCenter(source(0)));
      await g.moveBy(const Offset(0, -40));
      await tester.pump();
      await g.moveBy(const Offset(0, -10));
      await tester.pump();
      var total = 0;
      void countAll(RenderObject r) {
        total++;
        r.visitChildren(countAll);
      }

      countAll(tester.binding.rootElement!.renderObject!);
      var painted = 0;
      debugProfilePaintsEnabled = true;
      debugOnProfilePaint = (_) => painted++;
      await g.moveBy(const Offset(0, -10));
      await tester.pump();
      debugOnProfilePaint = null;
      debugProfilePaintsEnabled = false;
      debugPrint('PAINTED $painted of $total');
      expect(painted, lessThanOrEqualTo(5));
      await g.cancel();
      await settle(tester);
      expect(c.session.answeredCount, 0);
    });

    for (final size in [small, phone]) {
      testWidgets(
        'REQ-4.7-09: L3, 6 загонов на ${size.width.toInt()}×${size.height.toInt()} — размеры и без перекрытий',
        (tester) async {
          setScreen(tester, size);
          final s = await loadTestServices(
            tester,
            seed: (st) async {
              await passLevel(st, GameId.jylkychy, 1);
              await passLevel(st, GameId.jylkychy, 2);
            },
          );
          await pumpApp(tester, s, location: '/game/jylkychy/play/3');
          final c = ctl(tester);
          expect(c.currentPens, hasLength(6));
          final pens = [for (final p in c.currentPens) tester.getRect(target(p))];
          for (final r in pens) {
            expect(r.width, greaterThanOrEqualTo(96));
            expect(r.height, greaterThanOrEqualTo(96));
          }
          for (final slot in c.currentHerd) {
            final h = tester.getRect(source(slot));
            expect(h.width, greaterThanOrEqualTo(64));
            expect(h.height, greaterThanOrEqualTo(64));
            for (final r in pens) {
              expect(h.overlaps(r), isFalse, reason: 'лошадь не перекрывает таблички');
            }
          }
          final sign = tester
              .widgetList<Text>(find.descendant(of: target(c.currentPens.first), matching: find.byType(Text)))
              .first;
          expect(sign.style!.fontSize, greaterThanOrEqualTo(16));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('REQ-4.8-12 / REQ-4.8-13 / REQ-4.7-12 / REQ-8-11: табун из 3 лошадей и таймер 30 с на L2', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.jylkychy, 1));
      await pumpApp(tester, s, location: '/game/jylkychy/play/2?mode=herd');
      final c = ctl(tester);
      expect(c.currentHerd, hasLength(3));
      expect(find.byType(QuizTimer), findsOneWidget);
      expect(find.text('30 с'), findsOneWidget);
      // Развести одну, остальные — истечение времени.
      await dragTo(tester, source(c.currentHerd.first), target(c.horses[c.currentHerd.first].horseColor));
      await tester.pump(const Duration(seconds: 31));
      await settle(tester);
      expect(c.phase, HerdPhase.explained);
      expect(find.textContaining('Табун 1/'), findsOneWidget);
      expect(find.text('Үлгүрбөдүң'), findsNWidgets(2));
    });
  });

  group('Дасторкон', () {
    DastorkonRoundController ctl(WidgetTester t) =>
        debugOf<DastorkonScreen>(t).debugController! as DastorkonRoundController;

    testWidgets('REQ-4.3-22 / REQ-4.3-24 / REQ-4.3-25 / REQ-8-07: устукан к верному родственнику — принят, +10', (
      tester,
    ) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      final t = c.currentDish.task;
      expect(t.seats, hasLength(4));
      // Один устукан, его название — заголовком над блюдом (кадр 24); на L1 виден текст-ориентир.
      expect(c.currentDish.slots, hasLength(1));
      expect(find.text(c.ustukanNames[t.ustukans.single]!), findsWidgets);
      expect(find.text(t.situation!.ky), findsOneWidget);
      await dragTo(tester, source(0), target(t.correctRecipients.first.first));
      expect(c.statusOf(0), PieceStatus.given);
      expect(await tester.runAsync(s.store.balance), 10);
    });

    testWidgets('REQ-4.3-29: неверный родственник — отказ, кусок не принят, ошибка', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      final t = c.currentDish.task;
      await dragTo(tester, source(0), target(t.seats.firstWhere((x) => !t.correctRecipients.first.contains(x))));
      expect(c.statusOf(0), PieceStatus.failed);
      expect(find.text('Туура эмес'), findsOneWidget);
    });

    testWidgets('REQ-4.3-26: тап по устукану, затем по родственнику', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = ctl(tester);
      await tester.tap(source(0));
      await tester.pump();
      await tester.tap(target(c.currentDish.task.correctRecipients.first.first));
      await settle(tester);
      expect(c.statusOf(0), PieceStatus.given);
    });

    for (final size in [small, phone]) {
      testWidgets(
        'REQ-4.7-06 / REQ-4.7-14: L3, 8 мест на ${size.width.toInt()}×${size.height.toInt()} — зоны ≥ 72, кусок ≥ 64, без перекрытий',
        (tester) async {
          setScreen(tester, size);
          final s = await loadTestServices(
            tester,
            seed: (st) async {
              await passLevel(st, GameId.dastorkon, 1);
              await passLevel(st, GameId.dastorkon, 2);
            },
          );
          await pumpApp(tester, s, location: '/game/dastorkon/play/3');
          final c = ctl(tester);
          final seats = [for (final r in c.currentDish.task.seats) tester.getRect(target(r))];
          expect(seats, hasLength(8));
          final screen = Offset.zero & size;
          for (var i = 0; i < seats.length; i++) {
            expect(seats[i].width, greaterThanOrEqualTo(72));
            expect(seats[i].height, greaterThanOrEqualTo(72));
            expect(screen.contains(seats[i].topLeft) && screen.contains(seats[i].bottomRight), isTrue);
            for (var j = i + 1; j < seats.length; j++) {
              expect(seats[i].overlaps(seats[j]), isFalse, reason: 'места $i и $j');
            }
          }
          final piece = tester.getRect(source(c.currentDish.slots.first));
          expect(piece.width, greaterThanOrEqualTo(64));
          expect(piece.height, greaterThanOrEqualTo(64));
          for (final seat in seats) {
            expect(piece.overlaps(seat), isFalse, reason: 'кусок на блюде под местом');
          }
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('REQ-4.7-13 / REQ-8-12: «Всё блюдо» L2 — шкала уважения видна, бонус за верное блюдо', (tester) async {
      setScreen(tester, phone);
      final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.dastorkon, 1));
      final sfx = RecordingSfx();
      await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=dish', sfx: sfx);
      final c = ctl(tester);
      expect(find.text('Урмат 100'), findsOneWidget);
      for (final slot in [...c.currentDish.slots]) {
        await dragTo(tester, source(slot), target(c.currentDish.task.correctRecipients[c.pieceIndex(slot)].first));
      }
      expect(c.dishBonusAwarded, isTrue);
      expect(find.textContaining('Идеалдуу · +20'), findsOneWidget);
      expect(sfx.played, contains(Sfx.award));
    });
  });
}
