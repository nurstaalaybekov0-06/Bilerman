import 'package:bilerman/games/drag/drag_kit.dart';
import 'package:bilerman/games/option_scenes.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman/ui/screens/results_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

GrowCard card(WidgetTester t) => t.widget<GrowCard>(find.byType(GrowCard));

/// Текущий вопрос раунда (вопросы «Вырасти животное» строятся по справочнику, их нет в контенте).
OptionQuestion current(WidgetTester t) =>
    ((t.state(find.byType(OptionRoundScreen)) as RoundDebug).debugController! as OptionRoundController).current;

/// Пройти раунд «Вырасти животное», отвечая верно (кроме [wrongAt]); вернуть показанные вопросы.
Future<List<OptionQuestion>> playGrow(WidgetTester tester, {Set<int> wrongAt = const {}}) async {
  final seen = <OptionQuestion>[];
  for (var i = 0; ; i++) {
    final q = current(tester);
    seen.add(q);
    await tapOptionText(tester, wrongAt.contains(i) ? q.options[1] : q.correctOption);
    await tapNext(tester);
    if (find.byType(OptionRoundScreen).evaluate().isEmpty) return seen;
  }
}

void main() {
  testWidgets('REQ-4.8-34: «Вырасти животное» — стадии подряд, животное растёт; уровень засчитывается (D05)', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/malchy/play/1?mode=grow');
    expect(card(tester).stage, 0);
    // Вопрос — общий «Как называют животное этого возраста?», возраст — на карточке (кадр 32).
    final first = current(tester);
    expect(find.text('Бул кандай аталат?'), findsOneWidget);
    expect(card(tester).age, first.age!.ky);
    expect(card(tester).stages, s.content.species[first.species]!.stages.length);
    final seen = await playGrow(tester);
    // Каждый вид — цепочка стадий 0..n-1 без пропусков.
    var expected = 0;
    String? cur;
    for (final q in seen) {
      if (q.species != cur) {
        cur = q.species;
        expected = 0;
      }
      expect(growStage(q), expected++);
    }
    expect(seen.length, s.content.species.values.fold<int>(0, (n, x) => n + x.stages.length));
    // Режим засчитывает уровень, как и остальные режимы игры (D05); повтор — в том же режиме.
    final levels = await tester.runAsync(s.store.loadLevels);
    expect(levels!.where((r) => r.game == GameId.malchy && r.level == 1 && r.passed), hasLength(1));
    expect(tester.widget<ResultsScreen>(find.byType(ResultsScreen)).summary.modeId, malchyGrowMode);
  });

  testWidgets('REQ-4.8-34: животное растёт со стадией (видимый размер)', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/malchy/play/1?mode=grow');
    final widths = <String, List<double>>{};
    for (var i = 0; i < 17; i++) {
      final q = current(tester);
      final art = find.byKey(ValueKey('growing-animal-${q.species}'));
      expect(art, findsOneWidget);
      (widths[q.species!] ??= []).add(tester.getRect(art).width);
      await tapOptionText(tester, q.correctOption);
      await tapNext(tester);
      if (find.byType(OptionRoundScreen).evaluate().isEmpty) break;
    }
    final horse = widths['jylky']!;
    expect(horse, hasLength(s.content.species['jylky']!.stages.length));
    for (var i = 1; i < horse.length; i++) {
      expect(horse[i], greaterThan(horse[i - 1]));
    }
  });

  testWidgets('REQ-4.8-34 / REQ-4.7-02: 360×640 и шрифт ×1.3 — карточка роста без переполнения', (tester) async {
    setScreen(tester, const Size(360, 640));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/malchy/play/1?mode=grow', textScale: 1.3);
    // Пройти все стадии первого вида: каждая карточка строится без исключений переполнения.
    final first = current(tester).species;
    while (current(tester).species == first) {
      expect(tester.takeException(), isNull);
      await tapOptionText(tester, current(tester).correctOption);
      await tapNext(tester);
    }
    expect(tester.takeException(), isNull);
  });
}
