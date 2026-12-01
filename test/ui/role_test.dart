import 'package:bilerman/app/game_modes.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/tuugandar/tree_view.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import 'drag_games_test.dart' show phone;

Future<AppServices> withRole(WidgetTester tester, Sex role) => loadTestServices(
  tester,
  seed: (store) => store.saveSettings(AppSettings(locale: 'ky', role: role)),
);

TreeView treeView(WidgetTester tester) => tester.widget<TreeView>(find.byType(TreeView));

void main() {
  for (final role in Sex.values) {
    testWidgets('REQ-4.8-33: роль «${role.name}» — «Сен» на дереве этого пола во всём раунде', (tester) async {
      setScreen(tester, phone);
      final s = await withRole(tester, role);
      await pumpApp(tester, s, location: '/game/tuugandar/play/1');
      final seen = <String>{};
      for (var i = 0; i < 10 && find.byType(OptionRoundScreen).evaluate().isNotEmpty; i++) {
        final tree = treeView(tester).tree;
        expect(tree.me.sex, role, reason: 'вопрос ${i + 1}, дерево ${tree.id}');
        seen.add(tree.id);
        final q = visibleQuestion(tester, s, GameId.tuugandar);
        await tapOptionText(tester, q.correct);
        // После ответа дерево то же (путь родства бежит по нему).
        expect(treeView(tester).tree.me.sex, role);
        await tapNext(tester);
      }
      // В раунде встречаются и деревья, где роль совпала с контентом, и зеркальные.
      expect(seen.length, greaterThan(1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('REQ-4.8-33: обратный режим за девушку — чип роли и «Сен» женского пола', (tester) async {
    setScreen(tester, phone);
    final s = await withRole(tester, Sex.female);
    await pumpApp(tester, s, location: '/game/tuugandar/play/1?mode=find');
    expect(treeView(tester).tree.me.sex, Sex.female);
    final l = lookupL10n(const Locale('ky'));
    expect(find.text(l.roleFemale), findsOneWidget);
    expect(find.text(l.roleMale), findsNothing);
  });

  testWidgets('Задание дня: вопрос другой роли (карындаш — у парня) остаётся играбельным', (tester) async {
    setScreen(tester, phone);
    await loadAppFonts();
    final s = await withRole(tester, Sex.female);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(s)],
        child: MaterialApp(
          theme: buildTheme(),
          locale: const Locale('ky'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: L10n.localizationsDelegates,
          home: const OptionRoundScreen(game: GameId.tuugandar, level: 1, spec: RoundSpec.step(['tg-011'])),
        ),
      ),
    );
    await settle(tester);
    expect(find.byType(TreeView), findsOneWidget, reason: 'шаг не превратился в «игра недоступна»');
    expect(treeView(tester).tree.id, 'tree-siblings-m');
    expect(find.text('Карындаш'), findsOneWidget);
  });

  testWidgets('Размеры раундов «Туугандар» для обеих ролей', (tester) async {
    final s = await loadTestServices(tester);
    for (final role in Sex.values) {
      int size(GameMode m, int lv) => modeRoundSize(m, lv, s.content, s.config, role: role);
      expect(
        [
          for (final lv in [1, 2, 3]) size(GameMode.familyTree, lv),
        ],
        [10, 10, 8],
        reason: role.name,
      );
      // Обратный режим: уровни не теряются ни при какой роли (L2 у парня дополнен — 6, как и было).
      for (final lv in [1, 2, 3]) {
        expect(size(GameMode.familyReverse, lv), greaterThanOrEqualTo(6), reason: '${role.name} L$lv');
      }
    }
  });
}
