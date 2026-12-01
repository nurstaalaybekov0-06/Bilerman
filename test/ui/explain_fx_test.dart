import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/drag/fx.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, dragTo, source, target;

void main() {
  testWidgets('REQ-4.3-11: «Жылкычы» — после задания пояснение: масть и справка на языке интерфейса', (tester) async {
    setScreen(tester, const Size(390, 844));
    for (final lang in ['ky', 'ru']) {
      final s = await loadTestServices(tester, locale: lang);
      await pumpApp(tester, s, location: '/game/jylkychy/play/1');
      final c = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
      final h = c.horses[0];
      await dragTo(tester, source(0), target(h.horseColor));
      final card = tester.widget<FeedbackCard>(find.byType(FeedbackCard));
      expect(card.answer, contains(s.content.horseColors[h.horseColor]!.name.ky));
      expect(card.explanation, h.explanation.of(lang), reason: 'справка на языке интерфейса ($lang)');
      expect(find.text(h.explanation.of(lang)), findsOneWidget);
    }
  });

  testWidgets('REQ-4.3-30: «Дасторкон» — после задания пояснение, почему устукан этому родственнику', (tester) async {
    setScreen(tester, const Size(390, 844));
    for (final lang in ['ky', 'ru']) {
      final s = await loadTestServices(tester, locale: lang);
      await pumpApp(tester, s, location: '/game/dastorkon/play/1');
      final c = debugOf<DastorkonScreen>(tester).debugController! as DastorkonRoundController;
      final t = c.currentDish.task;
      await dragTo(tester, source(0), target(t.seats.firstWhere((x) => !t.correctRecipients.first.contains(x))));
      final card = tester.widget<FeedbackCard>(find.byType(FeedbackCard));
      expect(card.kind, FeedbackKind.wrong);
      expect(card.explanation, t.explanation.of(lang));
      // На L1 текст-ориентир по ТЗ 4.3 «указывает, кому предназначен устукан» и может совпадать
      // с пояснением — ищем пояснение именно в карточке.
      expect(
        find.descendant(of: find.byType(FeedbackCard), matching: find.text(t.explanation.of(lang))),
        findsOneWidget,
      );
    }
  });

  testWidgets('REQ-4.7-10: «Жылкычы» — верно/неверно не только цветом: анимация загона и лошади', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/jylkychy/play/1');
    final c = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
    final h = c.horses[0];
    final wrong = c.currentPens.firstWhere((p) => p != h.horseColor);
    // Неверно: лошадь качается (shake), верный загон пульсирует (pulse).
    await dragTo(tester, source(0), target(wrong));
    final fx = tester.widgetList<Fx>(find.byType(Fx)).where((f) => f.trigger != null).map((f) => f.kind).toSet();
    expect(fx, containsAll([FxKind.shake, FxKind.pulse]));
    // Верно (следующая лошадь): загон «подпрыгивает» (pop).
    await tapNext(tester);
    final h2 = c.horses[c.currentHerd.first];
    await dragTo(tester, source(c.currentHerd.first), target(h2.horseColor));
    final fx2 = tester.widgetList<Fx>(find.byType(Fx)).where((f) => f.trigger != null).map((f) => f.kind).toSet();
    expect(fx2, contains(FxKind.pop));
  });
}
