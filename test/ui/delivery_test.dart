import 'package:bilerman/games/drag/drag_arena.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final simple in [false, true]) {
    testWidgets('Successful tap placement is committed once and its flight finishes (simple=$simple)', (tester) async {
      var placed = 0;
      final arena = DragArenaController(
        onDrop: (item, target) {
          expect((item, target), ('piece', 'guest'));
          placed++;
          return true;
        },
      );
      addTearDown(arena.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DragArena(
              controller: arena,
              simple: simple,
              floatingSize: const Size(64, 64),
              floatingBuilder: (_, _) => const Text('in-flight'),
              child: Column(
                children: [
                  DropTarget(
                    id: 'guest',
                    controller: arena,
                    builder: (_, _, _) => const SizedBox(width: 96, height: 96, child: Text('guest')),
                  ),
                  const SizedBox(height: 120),
                  DragSource(
                    id: 'piece',
                    controller: arena,
                    child: const SizedBox(width: 64, height: 64, child: Text('piece')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('piece'));
      await tester.pump();
      await tester.tap(find.text('guest'));
      await tester.pump();
      expect(placed, 1);
      expect(find.text('in-flight'), simple ? findsNothing : findsOneWidget);
      await tester.pump(const Duration(milliseconds: 440));
      await tester.pump();
      expect(find.text('in-flight'), findsNothing);
      expect(placed, 1);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  /// Арена с двумя предметами и двумя целями; всё, что доставлено, — в [delivered].
  Widget twoItems(DragArenaController arena, {bool simple = false}) => MaterialApp(
    home: Scaffold(
      body: DragArena(
        controller: arena,
        simple: simple,
        floatingSize: const Size(64, 64),
        floatingBuilder: (_, item) => Text('flying-$item'),
        child: Column(
          children: [
            Row(
              children: [
                for (final t in ['t1', 't2'])
                  DropTarget(
                    id: t,
                    controller: arena,
                    builder: (_, _, _) => SizedBox(width: 96, height: 96, child: Text(t)),
                  ),
              ],
            ),
            const SizedBox(height: 160),
            Row(
              children: [
                for (final i in ['a', 'b'])
                  DragSource(
                    id: i,
                    controller: arena,
                    child: SizedBox(width: 64, height: 64, child: Text(i)),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('Второй бросок не обрывает первый: оба предмета долетают и оба доставлены', (tester) async {
    final delivered = <(String, String)>[];
    final arena = DragArenaController(onDrop: (_, _) => true, onDelivered: (i, t) => delivered.add((i, t)));
    addTearDown(arena.dispose);
    await tester.pumpWidget(twoItems(arena));
    await tester.tap(find.text('a'));
    await tester.pump();
    await tester.tap(find.text('t1'));
    // Отсчёт анимации идёт с первого кадра после запуска.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // Первый ещё в воздухе — бросаем второй.
    await tester.tap(find.text('b'));
    await tester.pump();
    await tester.tap(find.text('t2'));
    await tester.pump();
    expect(find.text('flying-a'), findsOneWidget);
    expect(find.text('flying-b'), findsOneWidget);
    expect(arena.flying.value, {'a', 'b'});
    await tester.pump(const Duration(milliseconds: 240));
    expect(delivered, [('a', 't1')]);
    await tester.pump(const Duration(milliseconds: 240));
    expect(delivered, [('a', 't1'), ('b', 't2')]);
    await tester.pump();
    expect(find.textContaining('flying-'), findsNothing);
    expect(arena.flying.value, isEmpty);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Предмет снова взяли в полёте: полёт прекращается без доставки, двойника нет', (tester) async {
    final delivered = <(String, String)>[];
    final arena = DragArenaController(onDrop: (_, _) => true, onDelivered: (i, t) => delivered.add((i, t)));
    addTearDown(arena.dispose);
    await tester.pumpWidget(twoItems(arena));
    await tester.tap(find.text('a'));
    await tester.pump();
    await tester.tap(find.text('t1'));
    await tester.pump(const Duration(milliseconds: 100));
    final g = await tester.startGesture(tester.getCenter(find.text('a')));
    await tester.pump();
    await g.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(find.text('flying-a'), findsOneWidget, reason: 'только под пальцем');
    expect(arena.flying.value, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(delivered, isEmpty);
    await g.up();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Упрощённая графика» посреди полёта: предмет сразу доставлен, полётов не остаётся', (tester) async {
    final delivered = <(String, String)>[];
    final arena = DragArenaController(onDrop: (_, _) => true, onDelivered: (i, t) => delivered.add((i, t)));
    addTearDown(arena.dispose);
    await tester.pumpWidget(twoItems(arena));
    await tester.tap(find.text('a'));
    await tester.pump();
    await tester.tap(find.text('t1'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(twoItems(arena, simple: true));
    await tester.pump();
    expect(delivered, [('a', 't1')]);
    expect(find.textContaining('flying-'), findsNothing);
    expect(arena.flying.value, isEmpty);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
