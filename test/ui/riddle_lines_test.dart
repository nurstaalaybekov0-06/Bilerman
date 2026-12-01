import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// «Загадка по строчкам» (кадр 35) на банке макета: три строки, новая — каждые 10 с.
const route = '/game/chechen/play/1?mode=lines';

Finder shown(int i) => find.byKey(ValueKey('riddle-line-$i'));
Finder hidden(int i) => find.byKey(ValueKey('riddle-hidden-$i'));

void main() {
  testWidgets('REQ-4.8-37: строки открываются через равные промежутки, очки 20 → 15 → 10', (tester) async {
    setScreen(tester, const Size(390, 844));
    // Очки на подсказку есть — внизу правило строк, а не причина недоступности подсказки.
    final s = await loadTestServices(
      tester,
      seed: (st) => st.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 100),
    );
    await pumpApp(tester, s, location: route);
    expect(shown(0), findsOneWidget);
    expect(hidden(1), findsOneWidget);
    expect(hidden(2), findsOneWidget);
    expect(find.text('20 упай'), findsOneWidget);
    expect(find.text('Ар 10 с сайын жаңы сап'), findsOneWidget);
    // 30 с / 3 строки = 10 с на строку.
    await tester.pump(const Duration(milliseconds: 10100));
    await tester.pump();
    expect(shown(1), findsOneWidget);
    expect(hidden(2), findsOneWidget);
    expect(find.text('15 упай'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(shown(2), findsOneWidget);
    expect(find.text('10 упай'), findsOneWidget);
    // Отгадка по третьей строке — 10 очков, без бонуса за скорость.
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    expect(await tester.runAsync(s.store.balance), 100 + 10);
  });

  testWidgets('REQ-4.8-37: отгадка по первой строке — 20 очков (бонус за скорость не добавляется)', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: route);
    await tester.pump(const Duration(seconds: 2));
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    expect(await tester.runAsync(s.store.balance), 20);
  });

  testWidgets('REQ-4.8-37 / REQ-4.9-07: на паузе (пояснение) тикер строк не крутится', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: route);
    await tapOptionText(tester, visibleQuestion(tester, s, GameId.chechen).correct);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('кадр 35: в русском интерфейсе строки загадки — по-русски', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester, locale: 'ru');
    await pumpApp(tester, s, location: route);
    final key = tester.allWidgets
        .map((w) => w.key)
        .whereType<ValueKey<String>>()
        .firstWhere((k) => k.value.startsWith('question-'));
    final q = s.content.games[GameId.chechen]!.tasks.whereType<OptionQuestion>().firstWhere(
      (q) => 'question-${q.id}' == key.value,
    );
    expect(find.descendant(of: shown(0), matching: find.text(q.linesRu!.first)), findsOneWidget);
  });
}
