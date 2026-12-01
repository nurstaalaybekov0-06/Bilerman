import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/option_scenes.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

const phone = Size(390, 844);

Future<void> passLevels(GameStore store, GameId g, List<int> levels) async {
  for (final lv in levels) {
    await store.commitRoundEnd(
      record: LevelRecord(game: g, level: lv, passed: true, bonusAwarded: true),
      levelBonus: 0,
    );
  }
}

void main() {
  testWidgets('REQ-4.3-15 / REQ-8-01: «Малчы» — животное и возраст, 4 варианта, раунд до итогов', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/malchy/play/1');
    final card = tester.widget<AnimalCard>(find.byType(AnimalCard));
    expect(card.age, isNotEmpty);
    expect(find.byType(AnswerTile), findsNWidgets(4));
    await playRound(tester, s, GameId.malchy);
    expect(find.text('Деңгээлден өттүңүз!'), findsOneWidget);
    expect(find.text('+50'), findsOneWidget);
  });

  testWidgets('REQ-4.3-17 / REQ-4.3-18: «Чечен» «Макал» — пословица с пропуском, таймер 30 с', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    expect(find.byType(ProverbCard), findsOneWidget);
    expect(find.byType(QuizTimer), findsOneWidget);
    expect(find.text('30 с'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('24 с'), findsOneWidget);
  });

  testWidgets('REQ-4.3-19: ответ быстрее 10 с — +5 к очкам (без множителя)', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    await tester.pump(const Duration(seconds: 3));
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    expect(find.text('Жооп +10 · тез +5'), findsOneWidget);
    expect(await tester.runAsync(s.store.balance), 15);
  });

  testWidgets('REQ-4.3-19: ответ после 10 с — без бонуса', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    await tester.pump(const Duration(seconds: 12));
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    expect(find.text('Жооп +10'), findsOneWidget);
  });

  testWidgets('REQ-4.3-20 / REQ-4.8-03: время вышло — неверно, звук ошибки, вопрос в списке ошибок', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    final sfx = RecordingSfx();
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal', sfx: sfx);
    final q = visibleQuestion(tester, s, GameId.chechen);
    await tester.pump(const Duration(seconds: 31));
    await settle(tester);
    expect(find.text('Убакыт бүттү'), findsOneWidget);
    expect(sfx.played, [Sfx.wrong]);
    final mistakes = (await tester.runAsync(() => s.store.loadMistakes(game: GameId.chechen)))!;
    expect(mistakes, hasLength(1));
    expect(q.shown, isNotEmpty);
  });

  testWidgets('D13: таймер идёт по часам — после долгого сворачивания время вышло, одна ошибка', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.text('Убакыт бүттү'), findsOneWidget);
    final mistakes = (await tester.runAsync(() => s.store.loadMistakes(game: GameId.chechen)))!;
    expect(mistakes, hasLength(1), reason: 'просрочка фиксируется один раз');
  });

  testWidgets('A-12: пока открыто пояснение, таймер не идёт; следующий вопрос — снова 30 с', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Убакыт бүттү'), findsNothing);
    await tapNext(tester);
    expect(find.text('30 с'), findsOneWidget);
  });

  testWidgets('A-30: уровень без контента закрыт с причиной', (tester) async {
    setScreen(tester, phone);
    // «Чечен» без заданий уровня 3: в меню режимов — причина вместо уровня.
    final raw = jsonDecode(File('assets/content/chechen.json').readAsStringSync()) as Map<String, dynamic>;
    raw['items'] = [
      for (final i in raw['items'] as List)
        if ((i as Map)['level'] != 3) i,
    ];
    final s = await loadTestServices(
      tester,
      overrides: {'assets/content/chechen.json': jsonEncode(raw)},
      seed: (st) => passLevels(st, GameId.chechen, [1, 2]),
    );
    await pumpApp(tester, s, location: '/game/chechen');
    expect(find.text('Мазмун жетишсиз'), findsWidgets);
  });

  testWidgets('REQ-4.2-26: подсказка в «Чечен» убирает один неверный вариант', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(
      tester,
      seed: (st) => st.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 40),
    );
    await pumpApp(tester, s, location: '/game/chechen/play/1?mode=makal');
    final q = visibleQuestion(tester, s, GameId.chechen);
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    final eliminated = tester
        .widgetList<AnswerTile>(find.byType(AnswerTile, skipOffstage: false))
        .where((o) => o.state == AnswerState.eliminated);
    expect(eliminated.single.term, isNot(q.correct));
    expect(find.byType(OptionRoundScreen), findsOneWidget);
  });
}
