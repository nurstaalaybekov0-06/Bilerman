import 'package:bilerman/games/drag/fx.dart';
import 'package:bilerman/ui/kit/game_visuals.dart';
import 'package:bilerman/ui/kit/horse_art.dart';
import 'package:bilerman/ui/kit/portrait_art.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _motionTheme = buildTheme();

Widget scene({bool simple = false, bool systemReduced = false}) => MaterialApp(
  theme: _motionTheme,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: systemReduced),
    child: GameMotionScope(
      simple: simple,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameEntrance(child: HorseArt(coat: 'chabdar', width: 180, height: 150, selected: true)),
            FamilyPortrait(relative: 'chong_ata', mood: PortraitMood.welcoming),
            Fx(kind: FxKind.pop, trigger: 1, child: SizedBox(width: 40, height: 40)),
            SuccessSparkles(active: true, child: SizedBox(width: 200, height: 60)),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('Decorative game motion finishes and leaves no idle frame callbacks', (tester) async {
    await tester.pumpWidget(scene());
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  for (final system in [false, true]) {
    testWidgets('Reducing motion mid-animation stops every decorative ticker (system=$system)', (tester) async {
      await tester.pumpWidget(scene());
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(scene(simple: !system, systemReduced: system));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
