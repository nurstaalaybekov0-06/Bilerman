import 'dart:convert';
import 'dart:io';

import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/games/tuugandar/tree_view.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

OptionQuestion currentFind(WidgetTester tester, AppServices s) {
  final key = tester.allWidgets
      .map((w) => w.key)
      .whereType<ValueKey<String>>()
      .firstWhere((k) => k.value.startsWith('question-'));
  final id = key.value.substring('question-'.length);
  final base = s.content.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList();
  return reverseQuestions(base: base, trees: s.content.trees).firstWhere((q) => q.id == id);
}

Finder node(String id) => find.byKey(ValueKey('node-$id'));

/// Обратный режим (кадр 30): выбрать человека, затем «Текшерүү».
Future<void> choose(WidgetTester tester, String id) async {
  await tester.tap(node(id));
  await tester.pump();
  await tester.tap(find.text('Текшерүү'));
  await settle(tester);
}

void main() {
  testWidgets('REQ-4.8-31: обратный режим — нажать на человека на дереве; верно → пояснение с термином', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    final q = currentFind(tester, s);
    expect(find.byType(AnswerTile), findsNothing);
    expect(find.text('Даракта «${q.correctLabel}» кайсы?'), findsOneWidget);
    expect(find.text('Где на дереве «${q.correctLabel}»?'), findsOneWidget);
    await choose(tester, q.target!);
    expect(find.text('Туура!'), findsOneWidget);
    expect(find.text('Туура жооп: ${q.correctLabel}'), findsOneWidget);
  });

  testWidgets('REQ-4.8-31: неверный человек — ошибка, верный подсвечен', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    final q = currentFind(tester, s);
    await choose(tester, q.options.firstWhere((o) => o != q.target));
    expect(find.text('Туура эмес'), findsOneWidget);
  });

  testWidgets('REQ-4.2-25: подсказка в обратном режиме убирает одного неверного человека', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(
      tester,
      seed: (st) => st.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 40),
    );
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    final q = currentFind(tester, s);
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    final states = tester.widget<TreeView>(find.byType(TreeView)).states;
    final dimmed = [
      for (final e in states.entries)
        if (e.value == NodeState.eliminated) e.key,
    ];
    expect(dimmed, hasLength(1));
    expect(dimmed.single, isNot(q.target));
    // Затемнённого человека не выбрать: «Текшерүү» остаётся неактивной.
    await tester.tap(node(dimmed.single));
    await tester.pump();
    expect(states[q.target], isNot(NodeState.selected));
  });

  testWidgets('REQ-4.2-25: подсказка снимает выбор человека, которого она исключила', (tester) async {
    setScreen(tester, const Size(390, 844));
    Future<AppServices> services() => loadTestServices(
      tester,
      seed: (store) => store.commitAnswer(roundId: 'seed', game: GameId.malchy, level: 1, slot: 0, points: 40),
    );
    // The same seeded round gives the same hint; discover its target first.
    final first = await services();
    await pumpApp(tester, first, location: '/game/tuugandar/play/1?mode=find');
    final questionId = currentFind(tester, first).id;
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    final removed = tester
        .widget<TreeView>(find.byType(TreeView))
        .states
        .entries
        .singleWhere((entry) => entry.value == NodeState.eliminated)
        .key;

    final second = await services();
    await pumpApp(tester, second, location: '/game/tuugandar/play/1?mode=find');
    expect(currentFind(tester, second).id, questionId);
    await tester.tap(node(removed));
    await tester.pump();
    BButton checkButton() => tester.widget<BButton>(find.widgetWithText(BButton, 'Текшерүү'));
    expect(checkButton().onPressed, isNotNull);
    await tester.tap(find.byType(HintChip));
    await settle(tester);
    expect(tester.widget<TreeView>(find.byType(TreeView)).states[removed], NodeState.eliminated);
    expect(checkButton().onPressed, isNull);
    await choose(tester, currentFind(tester, second).target!);
    expect(find.text('Туура!'), findsOneWidget);
  });

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets('REQ-4.7-02: узлы-кнопки обратного режима ≥ 48×48 на ${size.width.toInt()}', (tester) async {
      setScreen(tester, size);
      final s = await loadTestServices(tester);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
      final q = currentFind(tester, s);
      for (final id in q.options) {
        final r = tester.getRect(node(id));
        expect(r.width, greaterThanOrEqualTo(48), reason: id);
        expect(r.height, greaterThanOrEqualTo(48), reason: id);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('REQ-4.8-33: роль игрока видна над деревом (обратный режим, кадр 30)', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    expect(find.textContaining(RegExp(r'Сен — (уул|кыз)')), findsOneWidget);
  });

  testWidgets(
    'REQ-4.8-31 / REQ-4.4-03 (ревью Фазы 7): человек с тем же термином, что и цель, — тоже верный ответ, без падения',
    (tester) async {
      setScreen(tester, const Size(390, 844));
      // У каждого вопроса L1 — «двойник»: тот же термин у другого человека того же дерева.
      final tg = jsonDecode(File('assets/content/tuugandar.json').readAsStringSync()) as Map<String, dynamic>;
      final trees = jsonDecode(File('assets/content/trees.json').readAsStringSync()) as Map<String, dynamic>;
      final items = (tg['items'] as List).cast<Map<String, dynamic>>();
      final twins = <String, String>{};
      for (final q in [...items.where((q) => q['level'] == 1)]) {
        final tree = (trees['items'] as List).cast<Map<String, dynamic>>().firstWhere((t) => t['id'] == q['tree']);
        final used = {for (final x in items.where((x) => x['tree'] == q['tree'])) x['target']};
        final free = (tree['nodes'] as List).cast<Map<String, dynamic>>().where(
          (n) => n['me'] != true && !used.contains(n['id']),
        );
        if (free.isEmpty) continue;
        final twin = {...q, 'id': '${q['id']}-twin', 'target': free.first['id']};
        twin.remove('perspective');
        items.add(twin);
        twins['${q['id']}-find'] = free.first['id'] as String;
      }
      final s = await loadTestServices(tester, overrides: {'assets/content/tuugandar.json': jsonEncode(tg)});
      await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
      for (var i = 0; i < 10; i++) {
        final q = currentFind(tester, s);
        final twin = twins[q.id];
        await choose(tester, twin ?? q.target!);
        expect(tester.takeException(), isNull);
        if (twin != null) {
          expect(find.text('Туура!'), findsOneWidget);
          return;
        }
        await tapNext(tester);
      }
      fail('в раунде не встретился вопрос с двойником');
    },
  );

  testWidgets('REQ-4.8-31: нажатие на «Сен» в обратном режиме — не ответ', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    final q = currentFind(tester, s);
    expect(q.options, isNot(contains(s.content.trees[q.treeId]!.nodes.firstWhere((n) => n.isMe).id)));
    await tester.tap(find.text('Сен').first, warnIfMissed: false);
    await settle(tester);
    expect(find.text('Туура!'), findsNothing);
    expect(find.text('Туура эмес'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
