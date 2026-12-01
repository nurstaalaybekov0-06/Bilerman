import 'dart:convert';
import 'dart:io';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

ContentBundle realContent() {
  final files = <String, String?>{
    for (final n in ContentFiles.all) n: File('../../assets/content/$n').readAsStringSync(),
  };
  return parseContent(files, config: realConfig());
}

void main() {
  final b = realContent();
  final tuugandar = b.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList();

  test('REQ-4.8-32: «Собери дерево» L3 — места с известными терминами, банк — те же термины', () {
    final tasks = buildTreeTasks(questions: tuugandar, trees: b.trees, level: 3, rng: rng());
    expect(tasks, isNotEmpty);
    for (final t in tasks) {
      expect(t.slots.length, greaterThanOrEqualTo(3));
      expect(t.tiles.toSet(), t.answer.values.toSet());
      // Сборка оценивается целиком (D34).
      expect(t.scoring, PlacementScoring.whole);
      expect(t.evaluations, 1);
    }
  });

  test('REQ-4.8-32: проверка показывает каждое место — верное и неверное', () {
    final t = buildTreeTasks(questions: tuugandar, trees: b.trees, level: 3, rng: rng()).first;
    final placed = {for (final s in t.slots) s: t.answer[s]};
    expect(checkPlacement(t, placed).values.every((v) => v), isTrue);
    placed[t.slots.first] = t.answer[t.slots.last];
    final res = checkPlacement(t, placed);
    expect(res[t.slots.first], isFalse);
    expect(res.values.where((v) => v).length, t.slots.length - 1);
  });

  test('REQ-4.8-35: возрастная шкала — названия по порядку стадий; виды с < 3 стадиями не берутся', () {
    final tasks = ageScaleTasks(species: b.species, rng: rng());
    final horse = tasks.firstWhere((t) => t.id == 'scale-jylky');
    expect([for (final s in horse.slots) horse.answer[s]], ['Кулун', 'Тай', 'Кунан', 'Дөнөн', 'Айгыр']);
    expect(tasks.any((t) => t.id == 'scale-echki'), isFalse);
  });

  test('REQ-4.8-36: сборка пословицы — слова целиком, одна оценка за сборку', () {
    final q = OptionQuestion(
      id: 'p',
      game: GameId.chechen,
      level: 3,
      prompt: const Bilingual('Жети өлчөп, бир ___.', 'x'),
      options: const ['кес', 'ук', 'жат', 'ой'],
      correct: 0,
      explanation: const Bilingual('e', 'e'),
      review: ReviewStatus.needsExpert,
      mode: ChechenMode.makal,
    );
    final t = proverbTasks(questions: [q], level: 3, rng: rng()).single;
    expect([for (final s in t.slots) t.answer[s]], ['Жети', 'өлчөп,', 'бир', 'кес.']);
    expect(t.evaluations, 1);
    expect(t.tiles..sort(), (['Жети', 'өлчөп,', 'бир', 'кес.']..sort()));
  });

  test('stages ссылаются на существующие возрастные названия (валидатор)', () {
    final raw = jsonDecode(File('../../assets/content/livestock.json').readAsStringSync()) as Map<String, dynamic>;
    ((raw['items'] as List).first as Map<String, dynamic>)['stages'] = ['нет-такого'];
    final files = <String, String?>{
      for (final n in ContentFiles.all) n: File('../../assets/content/$n').readAsStringSync(),
      ContentFiles.livestock: jsonEncode(raw),
    };
    expect(parseContent(files, config: realConfig()).isAvailable(GameId.malchy), isFalse);
  });
}
