import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';
import 'placement_test.dart' show realContent;

void main() {
  final b = realContent();

  test('REQ-4.8-34: «Вырасти животное» — стадии вида подряд, по порядку взросления', () {
    final qs = growRound(species: b.species, level: 1, rng: rng());
    // Все виды со стадиями: 5 + 3 + 2 + 4 + 3.
    expect(qs.length, b.species.values.fold<int>(0, (n, s) => n + s.stages.length));
    expect(qs.length, 17);
    // Каждая цепочка начинается с детёныша (стадия 0) и идёт без пропусков.
    String? sp;
    var expected = 0;
    for (final q in qs) {
      if (q.species != sp) {
        sp = q.species;
        expected = 0;
      }
      expect(growStage(q), expected++);
      final stages = b.species[sp]!.stages;
      final ages = {for (final a in b.species[sp]!.ages) a.id: a.name.ky};
      expect(q.correctOption, ages[stages[growStage(q)!]]);
    }
    final horse = qs.where((q) => q.species == 'jylky').map((q) => q.correctOption).toList();
    if (horse.isNotEmpty) expect(horse, ['Кулун', 'Тай', 'Кунан', 'Дөнөн', 'Айгыр']);
  });

  test('REQ-4.8-34: варианты — 4 разных названия, неверные сначала того же вида', () {
    final horse = growQuestions(species: b.species['jylky']!, all: b.species, level: 1, rng: rng());
    final names = {for (final a in b.species['jylky']!.ages) a.name.ky};
    for (final q in horse) {
      expect(q.options.length, 4);
      expect(q.options.toSet().length, 4);
      expect(q.correct, 0);
      // У лошади 8 названий — все неверные варианты тоже про лошадь.
      expect(names.containsAll(q.options), isTrue);
    }
    // У эчки 4 названия — хватает своих; добор из других видов не нужен, но вариантов всё равно 4.
    final goat = growQuestions(species: b.species['echki']!, all: b.species, level: 1, rng: rng());
    expect(goat.every((q) => q.options.toSet().length == 4), isTrue);
  });

  test('REQ-4.8-34: виды без стадий не берутся; уровень — переданный', () {
    final qs = growRound(species: b.species, level: 2, rng: rng());
    expect(qs.every((q) => q.level == 2 && q.game == GameId.malchy), isTrue);
    final none = growRound(
      species: {'x': const Species(id: 'x', name: Bilingual('x', 'x'), ages: [])},
      level: 1,
      rng: rng(),
    );
    expect(none, isEmpty);
    expect(growStage(b.games[GameId.malchy]!.tasks.whereType<OptionQuestion>().first), isNull);
  });
}
