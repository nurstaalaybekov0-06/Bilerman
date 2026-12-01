import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('что убирает подсказка', () {
    test('REQ-4.2-12 / REQ-4.2-24: убирает ровно один неверный из четырёх, верный — никогда', () {
      for (var seed = 0; seed < 200; seed++) {
        final e = pickHintElimination(
          candidates: [0, 1, 2, 3],
          correct: {2},
          alreadyEliminated: const {},
          rng: rng(seed),
        );
        expect(e, isNot(2));
        expect([0, 1, 3], contains(e));
      }
    });

    test('REQ-4.2-26: Чечен — один из четырёх, уже убранный не повторяется', () {
      final e = pickHintElimination(candidates: [0, 1, 2, 3], correct: {0}, alreadyEliminated: {1, 2}, rng: rng());
      expect(e, 3);
    });

    test('REQ-4.2-27: Жылкычы — затемняется неверный загон (L1, 3 загона → остаётся 2)', () {
      final pens = ['ker', 'boz', 'chaar'];
      final e = pickHintElimination(candidates: pens, correct: {'boz'}, alreadyEliminated: const {}, rng: rng());
      expect(e, isIn(['ker', 'chaar']));
      expect(pens.where((p) => p != e), hasLength(2));
    });

    test('REQ-4.2-28: Дасторкон — при нескольких верных получателях затемняется только неверный', () {
      for (var seed = 0; seed < 100; seed++) {
        final e = pickHintElimination(
          candidates: ['chong_ata', 'chong_ene', 'ata', 'ene'],
          correct: {'chong_ata', 'chong_ene', 'ata'},
          alreadyEliminated: const {},
          rng: rng(seed),
        );
        expect(e, 'ene');
      }
    });

    test('убирать нечего — null', () {
      expect(pickHintElimination(candidates: [0], correct: {0}, alreadyEliminated: const {}, rng: rng()), isNull);
    });

    test('REQ-4.2-29: расстановка — закрепляется место, которое пусто или заполнено неверно', () {
      const slots = ['a', 'b', 'c', 'd'];
      const answer = {'a': 'A', 'b': 'B', 'c': 'C', 'd': 'D'};
      // Ревью Фазы 7: верно заполненные места не выбираются ни при каком зерне.
      for (var seed = 0; seed < 50; seed++) {
        final pick = pickPlacementHint(
          slots: slots,
          answer: answer,
          placed: const {'a': 'A', 'b': 'B', 'c': 'D', 'd': null},
          pinned: const {},
          rng: rng(seed),
        );
        expect(pick, isIn(['c', 'd']));
      }
      // Закреплённые не выбираются; всё верно — подсказывать нечего.
      expect(
        pickPlacementHint(
          slots: slots,
          answer: answer,
          placed: const {'d': 'A'},
          pinned: const {'a', 'b', 'c'},
          rng: rng(),
        ),
        'd',
      );
      expect(pickPlacementHint(slots: slots, answer: answer, placed: answer, pinned: const {}, rng: rng()), isNull);
    });
  });

  group('стабильный генератор (ADR-006)', () {
    test('REQ-4.8-23: FNV-1a и SplitMix64 дают зафиксированные значения', () {
      // Векторы зафиксированы при первом прогоне: изменение реализации ломает задание дня.
      expect(fnv1a64(''), 0xCBF29CE484222325);
      final g = SplitMix64(0);
      expect([g.nextRaw(), g.nextRaw()], [0xE220A8397B1DCDAF, 0x6E789E6AA1B965F4]);
    });

    test('одинаковое зерно — одинаковая последовательность', () {
      final a = SplitMix64(fnv1a64('bilerman-daily|2026-10-01'));
      final b = SplitMix64(fnv1a64('bilerman-daily|2026-10-01'));
      expect([for (var i = 0; i < 20; i++) a.nextInt(100)], [for (var i = 0; i < 20; i++) b.nextInt(100)]);
    });

    test('nextInt равномерен в грубом приближении', () {
      final g = SplitMix64(123);
      final counts = List.filled(4, 0);
      for (var i = 0; i < 40000; i++) {
        counts[g.nextInt(4)]++;
      }
      for (final n in counts) {
        expect(n, inInclusiveRange(9500, 10500));
      }
    });
  });
}
