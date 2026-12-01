import '../content/models.dart';
import '../game_id.dart';
import '../util/rng.dart';

/// Как считать очки за расстановку (ТЗ 4.8).
enum PlacementScoring {
  /// «Собери дерево», возрастная шкала: каждое место — отдельная оценка.
  perSlot,

  /// Сборка пословицы: верная сборка целиком — одна оценка (10 очков).
  whole,
}

/// Задание «расставь по местам»: места по порядку и верная плашка для каждого.
class PlacementTask {
  const PlacementTask({
    required this.id,
    required this.game,
    required this.level,
    required this.slots,
    required this.answer,
    required this.tiles,
    required this.scoring,
    required this.explanation,
    this.treeId,
    this.title,
    this.prompt,
    this.note,
    this.slotLabels = const {},
    this.slotPortraits = const {},
    this.tileTranslations = const {},
    this.speciesId,
  });

  /// Вопрос задания («Как родители двух семей называют друг друга?»); null — по виду сборки.
  final Bilingual? prompt;

  /// Контекст под вопросом («Семья 1: родители жениха», «От младшего к старшему»).
  final Bilingual? note;

  /// Подписи мест («Отец семьи 1», «2 года», «1»); нет — места рисуются по дереву / номеру.
  final Map<String, Bilingual> slotLabels;

  /// Портрет места (id родственника для `assets/images/relatives/`).
  final Map<String, String> slotPortraits;

  /// Русский перевод плашки («Кудагый» → «сватья»).
  final Map<String, String> tileTranslations;

  /// Животное возрастной шкалы (картинка над местами).
  final String? speciesId;

  final String id;
  final GameId game;
  final int level;

  /// Места по порядку (узлы дерева / позиции шкалы / позиции слов).
  final List<String> slots;

  /// Верная плашка (текст) для каждого места.
  final Map<String, String> answer;

  /// Плашки в банке (перемешаны; могут повторяться тексты — слова пословицы).
  final List<String> tiles;
  final PlacementScoring scoring;
  final Bilingual explanation;
  final String? treeId;

  /// Подпись задания (вид скота для шкалы).
  final Bilingual? title;

  int get evaluations => scoring == PlacementScoring.perSlot ? slots.length : 1;
}

/// Проверка расстановки: верно ли заполнено каждое место.
Map<String, bool> checkPlacement(PlacementTask t, Map<String, String?> placed) => {
  for (final s in t.slots) s: placed[s] == t.answer[s],
};

/// «Собери дерево» (ТЗ 4.8, уровень 3): места — люди дерева, чьи термины известны по контенту;
/// берутся деревья вопросов этого уровня, где таких людей не меньше [minSlots].
/// Если у вопросов уровня есть поле `slots` (ТЗ 4.6), места дерева — только перечисленные там.
List<PlacementTask> buildTreeTasks({
  required List<OptionQuestion> questions,
  required Map<String, FamilyTree> trees,
  required int level,
  required Rng rng,
  int minSlots = 3,
  Map<String, String> ruNames = const {},
}) {
  final known = <String, Map<String, String>>{};
  for (final q in questions) {
    if (q.treeId == null || q.target == null) continue;
    (known[q.treeId!] ??= {})[q.target!] = q.correctOption;
  }
  final treeIds = {
    for (final q in questions)
      if (q.level == level && q.treeId != null) q.treeId!,
  }.toList()..sort();
  final out = <PlacementTask>[];
  for (final id in treeIds) {
    final tree = trees[id];
    final terms = known[id] ?? const {};
    // Одинаковые термины на одном дереве сделали бы проверку неоднозначной — такие места пропускаем.
    final unique = {
      for (final e in terms.entries)
        if (terms.values.where((v) => v == e.value).length == 1) e.key: e.value,
    };
    final chosen = {
      for (final q in questions)
        if (q.level == level && q.treeId == id) ...?q.slots,
    };
    if (chosen.isNotEmpty) unique.removeWhere((node, _) => !chosen.contains(node));
    if (tree == null || unique.length < minSlots) continue;
    final slots = [
      for (final n in tree.nodes)
        if (unique.containsKey(n.id)) n.id,
    ];
    out.add(
      PlacementTask(
        id: 'build-$id',
        game: GameId.tuugandar,
        level: level,
        slots: slots,
        answer: {for (final s in slots) s: unique[s]!},
        tiles: shuffled([for (final s in slots) unique[s]!], rng),
        // Дерево оценивается целиком: все места верны — одно верное задание (D34).
        scoring: PlacementScoring.whole,
        // По-русски — термин и перевод из справочника терминов ([ruNames]: термин ky → ru).
        explanation: Bilingual(
          [for (final s in slots) unique[s]].join(', '),
          [
            for (final s in slots)
              if (ruNames[unique[s]] case final ru?) '${unique[s]} — $ru' else unique[s],
          ].join(', '),
        ),
        treeId: id,
      ),
    );
  }
  return out;
}

/// Возрастная шкала «Малчы» (ТЗ 4.8, кадр 33): названия по порядку взросления. Места подписаны
/// возрастом, над ними — животное; сборка оценивается целиком (D34). Уровень раунда — [level].
List<PlacementTask> ageScaleTasks({required Map<String, Species> species, required Rng rng, int level = 1}) {
  final out = <PlacementTask>[];
  for (final s in species.values) {
    if (s.stages.length < 3) continue;
    final ages = {for (final a in s.ages) a.id: a};
    final slots = [for (var i = 0; i < s.stages.length; i++) '${s.id}#$i'];
    out.add(
      PlacementTask(
        id: 'scale-${s.id}',
        game: GameId.malchy,
        level: level,
        slots: slots,
        answer: {for (var i = 0; i < slots.length; i++) slots[i]: ages[s.stages[i]]!.name.ky},
        tiles: shuffled([for (final st in s.stages) ages[st]!.name.ky], rng),
        scoring: PlacementScoring.whole,
        // Справка как в макете (кадр 33): «Кулун — до 1 года; Тай — 1–2 года; …».
        explanation: Bilingual(
          [for (final st in s.stages) '${ages[st]!.name.ky} — ${ages[st]!.age.ky}'].join('; '),
          [for (final st in s.stages) '${ages[st]!.name.ky} — ${ages[st]!.age.ru}'].join('; '),
        ),
        title: s.name,
        slotLabels: {for (var i = 0; i < slots.length; i++) slots[i]: ages[s.stages[i]]!.age},
        tileTranslations: {for (final st in s.stages) ages[st]!.name.ky: ages[st]!.name.ru},
        speciesId: s.id,
      ),
    );
  }
  return out;
}

/// Сборка пословицы «Чечен» (ТЗ 4.8, уровень 3, «Макал»): плашки из поля `tiles` (ТЗ 4.6),
/// иначе — слова целой пословицы.
List<PlacementTask> proverbTasks({required List<OptionQuestion> questions, required int level, required Rng rng}) {
  final out = <PlacementTask>[];
  for (final q in questions) {
    if (q.mode != ChechenMode.makal || q.level != level) continue;
    final words =
        q.tiles ??
        q.prompt.ky.replaceAll('___', q.correctOption).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length < 3) continue;
    final slots = [for (var i = 0; i < words.length; i++) '${q.id}#$i'];
    out.add(
      PlacementTask(
        id: '${q.id}-build',
        game: GameId.chechen,
        level: level,
        slots: slots,
        answer: {for (var i = 0; i < words.length; i++) slots[i]: words[i]},
        tiles: shuffled(words, rng),
        scoring: PlacementScoring.whole,
        explanation: Bilingual(words.join(' '), q.meaningRu ?? q.explanation.ru),
      ),
    );
  }
  return out;
}
