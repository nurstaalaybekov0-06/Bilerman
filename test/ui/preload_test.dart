import 'package:bilerman/games/dastorkon/dastorkon_screen.dart';
import 'package:bilerman/games/jylkychy/jylkychy_screen.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/ui/perf/preload.dart';
import 'package:bilerman/ui/kit/world_art.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'drag_games_test.dart' show debugOf, dragTo, passLevel, source, target;

void main() {
  testWidgets('REQ-4.9-11: «Жылкычы» — картинки следующего табуна загружаются заранее', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.jylkychy, 1));
    final loaded = <String>[];
    await pumpApp(tester, s, location: '/game/jylkychy/play/2?mode=herd', preload: (_, a) async => loaded.add(a));
    final c = debugOf<JylkychyScreen>(tester).debugController! as JylkychyRoundController;
    expect(loaded.toSet(), {for (final i in c.herds[1]) c.horses[i].image});
    // Развести текущий табун и перейти к следующему — грузится уже третий.
    loaded.clear();
    for (final slot in c.currentHerd) {
      await dragTo(tester, source(slot), target(c.horses[slot].horseColor));
    }
    await tapNext(tester);
    expect(c.herdIndex, 1);
    expect(loaded.toSet(), {for (final i in c.herds[2]) c.horses[i].image});
  });

  testWidgets('REQ-4.9-11: «Дасторкон» — устуканы и родственники следующего блюда заранее', (tester) async {
    setScreen(tester, const Size(390, 844));
    final s = await loadTestServices(tester, seed: (st) => passLevel(st, GameId.dastorkon, 1));
    final loaded = <String>[];
    await pumpApp(tester, s, location: '/game/dastorkon/play/2?mode=dish', preload: (_, a) async => loaded.add(a));
    final c = debugOf<DastorkonScreen>(tester).debugController! as DastorkonRoundController;
    final next = c.dishes[1].task;
    expect(loaded, containsAll([for (final u in next.ustukans) s.content.ustukans[u]!.image]));
    expect(loaded, containsAll([for (final r in next.seats) s.content.relatives[r]!.avatar]));
  });

  testWidgets('REQ-4.9-11: настоящая предзагрузка кладёт картинку в кэш', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );
    const asset = 'assets/images/horses/ker.webp';
    await tester.runAsync(() => engineImagePreload(ctx, asset));
    final key = await tester.runAsync(
      () => AssetImage(WorldArt.replacement(asset)!.asset).obtainKey(createLocalImageConfiguration(ctx)),
    );
    expect(PaintingBinding.instance.imageCache.containsKey(key!), isTrue);
  });
}
