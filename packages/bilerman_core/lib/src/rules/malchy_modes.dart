import '../content/models.dart';
import '../game_id.dart';
import '../util/rng.dart';

/// Id режима для маршрута (`?mode=grow`) и повтора с экрана итогов.
const malchyGrowMode = 'grow';

/// Префикс id вопросов «Вырасти животное»: `grow-<вид>-<стадия>`.
const growIdPrefix = 'grow-';

/// «Вырасти животное» «Малчы» (ТЗ 4.8): детёныш взрослеет, на каждой стадии — новое название.
/// Вопросы одного вида идут подряд по стадиям ([Species.stages]); в раунде — все виды
/// со стадиями в случайном порядке, как в возрастной шкале (цепочку роста не обрываем, A-44),
/// поэтому длина раунда известна заранее и правило «N из M» на экране уровня точное.
/// Неверные варианты — другие возрастные названия того же вида (добор — из других видов).
List<OptionQuestion> growRound({
  required Map<String, Species> species,
  required int level,
  required Rng rng,
  int optionCount = 4,
}) {
  final chains = [
    for (final s in species.values)
      if (s.stages.length >= 2) s,
  ]..sort((a, b) => a.id.compareTo(b.id));
  return [
    for (final s in shuffled(chains, rng))
      ...growQuestions(species: s, all: species, level: level, rng: rng, optionCount: optionCount),
  ];
}

/// Вопросы-стадии одного вида по порядку взросления.
List<OptionQuestion> growQuestions({
  required Species species,
  required Map<String, Species> all,
  required int level,
  required Rng rng,
  int optionCount = 4,
}) {
  final ages = {for (final a in species.ages) a.id: a};
  final others = [
    for (final s in all.values)
      if (s.id != species.id) ...s.ages,
  ]..sort((a, b) => a.id.compareTo(b.id));
  return [
    for (final (i, id) in species.stages.indexed)
      if (ages[id] case final a?)
        OptionQuestion(
          id: '$growIdPrefix${species.id}-$i',
          game: GameId.malchy,
          level: level,
          // Вопрос («…: …. Аты эмне?») строит интерфейс через l10n; здесь — только вид и возраст.
          prompt: Bilingual('${species.name.ky}: ${a.age.ky}', '${species.name.ru}: ${a.age.ru}'),
          options: [a.name.ky, ..._distractors(a, species.ages, others, rng, optionCount - 1)],
          correct: 0,
          explanation: Bilingual(
            '${a.name.ky} — ${species.name.ky.toLowerCase()}, ${a.age.ky}.',
            '${a.name.ky} — ${a.name.ru} (${a.age.ru}).',
          ),
          review: a.review,
          species: species.id,
          age: a.age,
        ),
  ];
}

List<String> _distractors(AgeName correct, List<AgeName> own, List<AgeName> others, Rng rng, int count) {
  final names = <String>{correct.name.ky};
  final out = <String>[];
  final sameSpecies = [...own]..sort((a, b) => a.id.compareTo(b.id));
  for (final a in [...shuffled(sameSpecies, rng), ...shuffled(others, rng)]) {
    if (out.length == count) break;
    if (names.add(a.name.ky)) out.add(a.name.ky);
  }
  return out;
}

/// Номер стадии вопроса «Вырасти животное» (0 — новорождённый) или null для обычного вопроса.
int? growStage(OptionQuestion q) {
  if (!q.id.startsWith(growIdPrefix)) return null;
  return int.tryParse(q.id.substring(q.id.lastIndexOf('-') + 1));
}
