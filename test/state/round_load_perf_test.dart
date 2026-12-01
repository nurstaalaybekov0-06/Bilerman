import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/state/dastorkon_round.dart';
import 'package:bilerman/state/jylkychy_round.dart';
import 'package:bilerman/state/option_round.dart';
import 'package:bilerman/state/placement_round.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/content_loader_test.dart' show FakeBundle;

/// ТЗ 4.9: «Открытие игры и загрузка раунда — не более 1 с». На хосте это только ориентир
/// (компьютер быстрее телефона); на устройстве — TP-03 протокола.
void main() {
  sqfliteFfiInit();

  test('REQ-4.9-04: сборка раунда каждой игры (хранилище + контент) — < 1 с на хосте', () async {
    final sw = Stopwatch()..start();
    final config = await loadConfig(FakeBundle());
    final content = await loadContent(FakeBundle(), config);
    final loadMs = sw.elapsedMilliseconds;
    final dir = Directory.systemTemp.createTempSync('bilerman_perf');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = GameStore(await openBilermanDatabase(factory: databaseFactoryFfi, path: '${dir.path}/p.db'));
    final timings = <String, int>{};
    Future<void> measure(String name, Future<Object> Function() build) async {
      final w = Stopwatch()..start();
      final c = await build();
      timings[name] = w.elapsedMilliseconds;
      if (c is ChangeNotifier) c.dispose();
    }

    for (final g in [GameId.tuugandar, GameId.malchy, GameId.chechen]) {
      await measure(
        g.id,
        () => OptionRoundController.create(
          game: g,
          level: 1,
          config: config,
          content: content,
          store: store,
          levels: const [],
          balance: 0,
          onBalance: (_) {},
        ),
      );
    }
    await measure(
      'jylkychy-L3',
      () => JylkychyRoundController.create(
        level: 3,
        config: config,
        content: content,
        store: store,
        levels: const [],
        balance: 0,
        onBalance: (_) {},
      ),
    );
    await measure(
      'dastorkon-L2',
      () => DastorkonRoundController.create(
        level: 2,
        config: config,
        content: content,
        store: store,
        levels: const [],
        balance: 0,
        onBalance: (_) {},
      ),
    );
    await measure(
      'tuugandar-build',
      () => PlacementRoundController.create(
        kind: PlacementKind.buildTree,
        game: GameId.tuugandar,
        level: 3,
        config: config,
        content: content,
        store: store,
        levels: const [],
        balance: 0,
        onBalance: (_) {},
      ),
    );
    debugPrint('Загрузка контента и конфига: $loadMs мс; сборка раунда: $timings');
    expect(loadMs, lessThan(1000));
    for (final e in timings.entries) {
      expect(e.value, lessThan(1000), reason: e.key);
    }
  });
}
