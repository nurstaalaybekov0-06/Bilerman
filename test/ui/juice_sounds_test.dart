import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/screens/reward_screen.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import 'drag_games_test.dart' show debugOf, dragTo, phone, source, target;

void main() {
  testWidgets('Звук выключен в настройках — молчат и новые отклики (взял, встал на место)', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(
      tester,
      seed: (store) => store.saveSettings(const AppSettings(locale: 'ky', sound: false)),
    );
    final sfx = RecordingSfx();
    await pumpApp(tester, s, location: '/game/jylkychy/play/1', sfx: sfx);
    final c = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
    await dragTo(tester, source(0), target(c.horses[0].horseColor));
    expect(c.statusOf(0), HorseStatus.placed);
    expect(sfx.played, isEmpty);
  });

  testWidgets('Новый множитель серии звучит восходящим трезвучием — один раз, при переходе на ×1,5', (tester) async {
    setScreen(tester, phone);
    final s = await loadTestServices(tester);
    final sfx = RecordingSfx();
    await pumpApp(tester, s, location: '/game/tuugandar/play/1', sfx: sfx);
    for (var i = 0; i < 4; i++) {
      await tapOptionText(tester, visibleQuestion(tester, s, GameId.tuugandar).correct);
      if (i == 1) expect(sfx.played, isNot(contains(Sfx.streak)), reason: 'две подряд — множитель ещё ×1');
      await tapNext(tester);
    }
    // Третий верный подряд — ×1,5: звучит серия; четвёртый — множитель тот же, повтора нет.
    expect(sfx.played.where((x) => x == Sfx.streak), hasLength(1));
    expect(sfx.played.where((x) => x == Sfx.correct), hasLength(4));
  });

  testWidgets('Награда: когда часть юрты дорисована — фраза комуза', (tester) async {
    setScreen(tester, phone);
    await loadAppFonts();
    final s = await loadTestServices(tester);
    final sfx = RecordingSfx();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(s), sfxProvider.overrideWithValue(sfx)],
        child: MaterialApp(
          theme: buildTheme(),
          locale: const Locale('ky'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: L10n.localizationsDelegates,
          home: const RewardScreen(part: YurtPart.kerege),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(sfx.played, isEmpty, reason: 'перо ещё рисует');
    await tester.pump(const Duration(milliseconds: 600));
    expect(sfx.played, [Sfx.fanfare]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
