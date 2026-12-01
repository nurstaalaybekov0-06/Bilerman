import 'dart:convert';

import '../config/game_config.dart';
import '../game_id.dart';
import '../rules/placement.dart';
import 'models.dart';

enum IssueLevel { error, warning }

/// Замечание валидатора: где и что не так. Ошибка делает игру недоступной (ТЗ 4.4),
/// предупреждение — нет (непроверенный контент, нехватка объёма).
class ContentIssue {
  const ContentIssue(this.level, this.file, this.path, this.message);

  final IssueLevel level;
  final String file;
  final String path;
  final String message;

  bool get isError => level == IssueLevel.error;

  @override
  String toString() => '${isError ? 'ОШИБКА' : 'внимание'} $file $path: $message';
}

/// Сведения о файле изображения для проверки бюджета (ТЗ 4.9: WebP, ≤ 200 КБ).
class AssetInfo {
  const AssetInfo({required this.bytes, required this.isWebp});

  final int bytes;
  final bool isWebp;
}

/// Доступ к файлам ассетов: CLI читает с диска, приложение — из бандла.
/// null — файла нет.
typedef AssetProbe = AssetInfo? Function(String path);

/// Имена файлов контента в `assets/content/`.
abstract final class ContentFiles {
  static const kinshipTerms = 'kinship_terms.json';
  static const trees = 'trees.json';
  static const horseColors = 'horse_colors.json';
  static const livestock = 'livestock.json';
  static const relatives = 'relatives.json';
  static const ustukans = 'ustukans.json';

  /// Необязательный словарь «кыргызское слово → русский перевод» для подписей ответов
  /// (макет: «Ырыс / благополучие»). Ошибка в нём — предупреждение, игры доступны.
  static const glossary = 'glossary.json';

  /// Необязательные задания сборки из макета (кадры 31, 33, 34): дерево двух семей,
  /// возрастная шкала, пословица. Нет файла — сборки строятся из вопросов (ТЗ 4.6 `slots`/`tiles`).
  static const assemble = 'assemble.json';

  static String forGame(GameId g) => '${g.id}.json';

  /// Какие файлы нужны игре: битый любой из них — игра недоступна.
  static List<String> requiredBy(GameId g) => switch (g) {
    GameId.tuugandar => [forGame(g), kinshipTerms, trees],
    GameId.jylkychy => [forGame(g), horseColors],
    GameId.malchy => [forGame(g), livestock],
    GameId.chechen => [forGame(g)],
    GameId.dastorkon => [forGame(g), relatives, ustukans],
  };

  static List<String> get all => {for (final g in GameId.values) ...requiredBy(g), glossary, assemble}.toList();
}

/// Контент одной игры, прошедший проверку.
class GameContent {
  const GameContent({required this.game, required this.tasks});

  final GameId game;
  final List<TaskRecord> tasks;

  List<TaskRecord> forLevel(int level) => [
    for (final t in tasks)
      if (t.level == level) t,
  ];
}

/// Итог загрузки всего контента: доступные игры, недоступные с причинами, справочники.
class ContentBundle {
  ContentBundle({
    required this.games,
    required this.issues,
    required this.kinshipTerms,
    required this.trees,
    required this.horseColors,
    required this.species,
    required this.relatives,
    required this.ustukans,
    this.glossary = const {},
    this.assemblies = const {},
  });

  final Map<GameId, GameContent> games;
  final List<ContentIssue> issues;
  final Map<String, KinshipTerm> kinshipTerms;
  final Map<String, FamilyTree> trees;
  final Map<String, HorseColor> horseColors;
  final Map<String, Species> species;
  final Map<String, Relative> relatives;
  final Map<String, Ustukan> ustukans;

  /// Кыргызское слово → русский перевод (`glossary.json`).
  final Map<String, String> glossary;

  /// Задания сборки из `assemble.json` по виду: `tree`, `timeline`, `proverb`.
  final Map<String, List<PlacementTask>> assemblies;

  bool isAvailable(GameId g) => games.containsKey(g);

  /// Ошибки, из-за которых игра недоступна.
  List<ContentIssue> errorsFor(GameId g) {
    final files = ContentFiles.requiredBy(g).toSet();
    return [
      for (final i in issues)
        if (i.isError && files.contains(i.file)) i,
    ];
  }
}

/// Разбирает и проверяет контент. Никогда не бросает исключений из-за данных:
/// всё плохое превращается в [ContentIssue] (ТЗ 4.4 — без аварийного завершения).
ContentBundle parseContent(Map<String, String?> files, {required GameConfig config, AssetProbe? assets}) =>
    _Parser(files, config, assets).run();

class _Parser {
  _Parser(this.files, this.config, this.assets);

  final Map<String, String?> files;
  final GameConfig config;
  final AssetProbe? assets;
  final issues = <ContentIssue>[];
  final _seenIds = <String, String>{};

  final kinship = <String, KinshipTerm>{};
  final trees = <String, FamilyTree>{};
  final colors = <String, HorseColor>{};
  final species = <String, Species>{};
  final relatives = <String, Relative>{};
  final ustukans = <String, Ustukan>{};
  final glossary = <String, String>{};
  final assemblies = <String, List<PlacementTask>>{};

  ContentBundle run() {
    _dictionary(ContentFiles.kinshipTerms, _kinshipTerm);
    _dictionary(ContentFiles.trees, _tree);
    _dictionary(ContentFiles.horseColors, _horseColor);
    _dictionary(ContentFiles.livestock, _species);
    _dictionary(ContentFiles.relatives, _relative);
    _dictionary(ContentFiles.ustukans, _ustukan);
    _glossary();
    _assemblies();

    final games = <GameId, GameContent>{};
    for (final g in GameId.values) {
      final tasks = <TaskRecord>[];
      _items(ContentFiles.forGame(g), (r) {
        if (r.str('game') != g.id) {
          r.error('game', 'ожидалось "${g.id}"');
          return;
        }
        final t = switch (g) {
          GameId.tuugandar || GameId.malchy || GameId.chechen => _optionQuestion(r, g),
          GameId.jylkychy => _horseTask(r),
          GameId.dastorkon => _dastorkonTask(r),
        };
        if (t != null) tasks.add(t);
      });
      final file = ContentFiles.forGame(g);
      // «Пусто» — отдельная причина, только если сам файл без других ошибок.
      if (tasks.isEmpty && files[file] != null && !issues.any((i) => i.isError && i.file == file)) {
        issues.add(ContentIssue(IssueLevel.error, file, r'$', 'нет ни одного задания'));
      }
      final hasErrors = ContentFiles.requiredBy(g).any((f) => issues.any((i) => i.isError && i.file == f));
      if (!hasErrors) games[g] = GameContent(game: g, tasks: List.unmodifiable(tasks));
    }
    return ContentBundle(
      games: games,
      issues: List.unmodifiable(issues),
      kinshipTerms: kinship,
      trees: trees,
      horseColors: colors,
      species: species,
      relatives: relatives,
      ustukans: ustukans,
      glossary: glossary,
      assemblies: {for (final e in assemblies.entries) e.key: List.unmodifiable(e.value)},
    );
  }

  static const _assemblyGames = {'tree': GameId.tuugandar, 'timeline': GameId.malchy, 'proverb': GameId.chechen};

  /// Задания сборки (необязательные): битая запись пропускается с предупреждением.
  void _assemblies() {
    final text = files[ContentFiles.assemble];
    if (text == null) return;
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      issues.add(ContentIssue(IssueLevel.warning, ContentFiles.assemble, r'$', 'битый JSON: ${e.message}'));
      return;
    }
    final items = decoded is Map<String, Object?> ? decoded['items'] : null;
    if (items is! List<Object?>) {
      issues.add(ContentIssue(IssueLevel.warning, ContentFiles.assemble, r'$', 'ожидался объект {"items": [...]}'));
      return;
    }
    Bilingual? bi(Object? v) => v is Map<String, Object?> && v['ky'] is String && v['ru'] is String
        ? Bilingual(v['ky']! as String, v['ru']! as String)
        : null;
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final path = 'items[$i]';
      try {
        if (it is! Map<String, Object?>) throw const FormatException('ожидался объект');
        final kind = it['kind'];
        final game = _assemblyGames[kind];
        final id = it['id'];
        final level = it['level'];
        final slots = it['slots'];
        final solution = it['solution'];
        final tiles = it['tiles'];
        if (game == null || id is! String || level is! int || slots is! List || solution is! List || tiles is! List) {
          throw const FormatException('нужны kind (tree/timeline/proverb), id, level, slots, solution, tiles');
        }
        if (slots.length != solution.length || slots.length < 2) {
          throw const FormatException('slots и solution разной длины');
        }
        final slotIds = [for (var k = 0; k < slots.length; k++) '$id#$k'];
        final labels = <String, Bilingual>{};
        final portraits = <String, String>{};
        for (var k = 0; k < slots.length; k++) {
          final sl = slots[k];
          if (bi(sl) case final b?) labels[slotIds[k]] = b;
          if (sl is Map<String, Object?> && sl['portrait'] is String) portraits[slotIds[k]] = sl['portrait']! as String;
        }
        final tileTexts = <String>[];
        final ru = <String, String>{};
        for (final tl in tiles) {
          final b = bi(tl);
          if (b == null) throw const FormatException('плашка — {"ky", "ru"}');
          tileTexts.add(b.ky);
          if (b.ru.isNotEmpty) ru[b.ky] = b.ru;
        }
        final answer = {for (var k = 0; k < slots.length; k++) slotIds[k]: solution[k] as String};
        // Плашки — ровно те же слова, что в решении (иначе сборку не собрать).
        final need = [...answer.values]..sort();
        final have = [...tileTexts]..sort();
        if (need.join('|') != have.join('|')) throw const FormatException('плашки не совпадают с решением');
        (assemblies[kind! as String] ??= []).add(
          PlacementTask(
            id: id,
            game: game,
            level: level,
            slots: slotIds,
            answer: answer,
            tiles: tileTexts,
            // Сборка оценивается целиком: все места верны — одно верное задание (D34).
            scoring: PlacementScoring.whole,
            explanation: bi(it['explanation']) ?? const Bilingual('', ''),
            prompt: bi(it['prompt']),
            note: bi(it['note']),
            slotLabels: labels,
            slotPortraits: portraits,
            tileTranslations: ru,
            speciesId: it['species'] as String?,
          ),
        );
      } on Object catch (e) {
        final msg = e is FormatException ? e.message : '$e';
        issues.add(ContentIssue(IssueLevel.warning, ContentFiles.assemble, path, msg));
      }
    }
  }

  /// Словарь необязателен: нет файла или он битый — предупреждение, подписи просто не показываются.
  void _glossary() {
    final text = files[ContentFiles.glossary];
    if (text == null) return;
    try {
      final decoded = jsonDecode(text);
      final items = decoded is Map<String, Object?> ? decoded['items'] : null;
      if (items is! List<Object?>) throw const FormatException('ожидался объект {"items": [...]}');
      for (final item in items) {
        if (item is Map<String, Object?> && item['ky'] is String && item['ru'] is String) {
          glossary[item['ky']! as String] = item['ru']! as String;
        }
      }
    } on FormatException catch (e) {
      issues.add(ContentIssue(IssueLevel.warning, ContentFiles.glossary, r'$', 'словарь не прочитан: ${e.message}'));
    }
  }

  // ── каркас ────────────────────────────────────────────────────────────────

  void _dictionary(String file, void Function(_Rec r) parse) => _items(file, parse);

  void _items(String file, void Function(_Rec r) parse) {
    final text = files[file];
    if (text == null) {
      issues.add(ContentIssue(IssueLevel.error, file, r'$', 'файл отсутствует'));
      return;
    }
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      issues.add(ContentIssue(IssueLevel.error, file, r'$', 'битый JSON: ${e.message}'));
      return;
    }
    if (decoded is! Map<String, Object?> || decoded['items'] is! List<Object?>) {
      issues.add(ContentIssue(IssueLevel.error, file, r'$', 'ожидался объект {"version": 1, "items": [...]}'));
      return;
    }
    final items = decoded['items'] as List<Object?>;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final path = 'items[$i]';
      if (item is! Map<String, Object?>) {
        issues.add(ContentIssue(IssueLevel.error, file, path, 'ожидался объект'));
        continue;
      }
      final r = _Rec(this, file, path, item);
      final id = r.str('id');
      if (id != null) {
        r.path = '$path($id)';
        final prev = _seenIds[id];
        if (prev != null) {
          r.error('id', 'повторяется (уже есть в $prev)');
          continue;
        }
        _seenIds[id] = file;
      }
      // Разбор продолжается после ошибок, чтобы отчёт показал все проблемы сразу;
      // любая ошибка в файле всё равно делает игру недоступной.
      parse(r);
    }
  }

  void _image(_Rec r, String key, String? path) {
    if (path == null) return;
    final probe = assets;
    if (probe == null) return;
    final info = probe(path);
    if (info == null) {
      r.error(key, 'нет файла изображения $path');
    } else if (!info.isWebp) {
      r.error(key, 'не WebP: $path (ТЗ 4.9)');
    } else if (info.bytes > 200 * 1024) {
      r.error(key, '${(info.bytes / 1024).ceil()} КБ > 200 КБ: $path (ТЗ 4.9)');
    }
  }

  // ── справочники ───────────────────────────────────────────────────────────

  void _kinshipTerm(_Rec r) {
    final id = r.str('id');
    final name = r.bilingual('name');
    final cat = r.oneOf('category', KinshipCategory.values, (c) => c.id);
    if (id == null || name == null || cat == null) return;
    kinship[id] = KinshipTerm(id: id, name: name, category: cat, review: r.review());
  }

  void _tree(_Rec r) {
    final id = r.str('id');
    final rawNodes = r.list('nodes');
    if (id == null || rawNodes == null) return;
    final nodes = <TreeNode>[];
    for (var i = 0; i < rawNodes.length; i++) {
      final n = r.child('nodes[$i]', rawNodes[i]);
      if (n == null) continue;
      final nid = n.str('id');
      final sex = n.oneOf('sex', Sex.values, (s) => s == Sex.male ? 'm' : 'f');
      final gen = n.integer('gen');
      final col = n.number('col');
      if (nid == null || sex == null || gen == null || col == null) continue;
      if (nodes.any((x) => x.id == nid)) n.error('id', 'узел повторяется');
      nodes.add(
        TreeNode(
          id: nid,
          sex: sex,
          gen: gen,
          col: col,
          label: n.has('label_ky') ? n.bilingual('label') : null,
          isMe: n.optBool('me') ?? false,
        ),
      );
    }
    final ids = {for (final n in nodes) n.id};
    if (nodes.where((n) => n.isMe).length != 1) r.error('nodes', 'должен быть ровно один узел "me"');

    final couples = <(String, String)>[];
    for (final pair in r.list('couples') ?? const <Object?>[]) {
      if (pair is List<Object?> && pair.length == 2 && pair.every((p) => p is String && ids.contains(p))) {
        couples.add((pair[0] as String, pair[1] as String));
      } else {
        r.error('couples', 'пара должна ссылаться на два узла: $pair');
      }
    }
    final children = <String, List<String>>{};
    final rawChildren = r.map('children') ?? const <String, Object?>{};
    for (final e in rawChildren.entries) {
      final parents = e.value;
      if (!ids.contains(e.key) ||
          parents is! List<Object?> ||
          parents.isEmpty ||
          parents.length > 2 ||
          !parents.every((p) => p is String && ids.contains(p))) {
        r.error('children.${e.key}', 'ребёнок и родители должны быть узлами дерева');
        continue;
      }
      children[e.key] = parents.cast<String>();
    }
    trees[id] = FamilyTree(id: id, nodes: nodes, couples: couples, children: children);
  }

  void _horseColor(_Rec r) {
    final id = r.str('id');
    final name = r.bilingual('name');
    final sample = r.str('sample_image');
    final images = r.strings('images');
    if (id == null || name == null || sample == null || images == null) return;
    _image(r, 'sample_image', sample);
    for (final img in images) {
      _image(r, 'images', img);
    }
    colors[id] = HorseColor(id: id, name: name, sampleImage: sample, images: images, review: r.review());
  }

  void _species(_Rec r) {
    final id = r.str('id');
    final name = r.bilingual('name');
    final rawAges = r.list('ages');
    if (id == null || name == null || rawAges == null) return;
    final ages = <AgeName>[];
    for (var i = 0; i < rawAges.length; i++) {
      final a = r.child('ages[$i]', rawAges[i]);
      if (a == null) continue;
      final aid = a.str('id');
      final aname = a.bilingual('name');
      final age = a.bilingual('age');
      if (aid == null || aname == null || age == null) continue;
      ages.add(AgeName(id: aid, name: aname, age: age, review: a.review()));
    }
    final stages = r.has('stages') ? (r.strings('stages') ?? const <String>[]) : const <String>[];
    for (final st in stages) {
      if (!ages.any((a) => a.id == st)) r.error('stages', 'нет возрастного названия $st у вида $id');
    }
    species[id] = Species(id: id, name: name, ages: ages, stages: stages);
  }

  void _relative(_Rec r) {
    final id = r.str('id');
    final name = r.bilingual('name');
    final avatar = r.str('avatar');
    if (id == null || name == null || avatar == null) return;
    _image(r, 'avatar', avatar);
    relatives[id] = Relative(id: id, name: name, avatar: avatar, review: r.review());
  }

  void _ustukan(_Rec r) {
    final id = r.str('id');
    final name = r.bilingual('name');
    final image = r.str('image');
    if (id == null || name == null || image == null) return;
    _image(r, 'image', image);
    ustukans[id] = Ustukan(id: id, name: name, image: image, review: r.review());
  }

  // ── задания ───────────────────────────────────────────────────────────────

  int? _level(_Rec r) {
    final l = r.integer('level');
    if (l != null && (l < 1 || l > config.levelCount)) {
      r.error('level', 'уровень 1–${config.levelCount}, а не $l');
      return null;
    }
    return l;
  }

  OptionQuestion? _optionQuestion(_Rec r, GameId g) {
    final id = r.str('id');
    final level = _level(r);
    final prompt = r.bilingual('prompt');
    final options = r.strings('options');
    final correct = r.integer('correct');
    final explanation = r.bilingual('explanation');
    final image = r.optStr('image');
    if (id == null || level == null || prompt == null || options == null || correct == null || explanation == null) {
      return null;
    }
    if (options.length != 4) r.error('options', 'нужно 4 варианта, а не ${options.length} (ТЗ 4.3)');
    if (options.toSet().length != options.length) r.error('options', 'варианты повторяются');
    if (correct < 0 || correct >= options.length) {
      r.error('correct', 'индекс вне массива options');
      return null;
    }
    _image(r, 'image', image);

    String? treeId, target, sp, meaning;
    List<String>? lines, linesRu, slots, tiles;
    Sex? perspective;
    Bilingual? age;
    ChechenMode? mode;
    switch (g) {
      case GameId.tuugandar:
        treeId = r.str('tree');
        target = r.str('target');
        final tree = trees[treeId];
        if (treeId != null && tree == null) r.error('tree', 'нет дерева $treeId в ${ContentFiles.trees}');
        if (tree != null && target != null) {
          final node = tree.node(target);
          if (node == null) r.error('target', 'нет узла $target в дереве $treeId');
          if (node != null && node.isMe) r.error('target', 'выделен сам игрок');
        }
        final byName = {for (final t in kinship.values) t.name.ky.toLowerCase(): t};
        for (final o in options) {
          if (!byName.containsKey(o.toLowerCase())) r.error('options', '«$o» нет в справочнике терминов');
        }
        if (r.has('slots')) {
          slots = r.strings('slots');
          for (final s in slots ?? const <String>[]) {
            final node = tree?.node(s);
            if (tree != null && node == null) r.error('slots', 'нет узла $s в дереве $treeId');
            if (node != null && node.isMe) r.error('slots', 'место «Сен» не заполняется');
          }
          if (slots != null && slots.toSet().length != slots.length) r.error('slots', 'места повторяются');
        }
        if (r.has('perspective')) {
          perspective = r.oneOf('perspective', Sex.values, (x) => x == Sex.male ? 'male' : 'female');
          // Роль должна совпадать с полом «Сен» на дереве, иначе термин неверен (ТЗ 4.8).
          if (tree != null && perspective != null && tree.nodes.any((n) => n.isMe) && tree.me.sex != perspective) {
            r.error('perspective', 'не совпадает с полом «Сен» на дереве $treeId');
          }
        }
        final term = byName[options[correct].toLowerCase()];
        final expected = KinshipCategory.values[(level - 1).clamp(0, 2)];
        if (term != null && term.category != expected) {
          r.warning(
            'correct',
            'термин «${term.name.ky}» (${term.category.id}) на уровне $level, ожидается ${expected.id}',
          );
        }
      case GameId.malchy:
        sp = r.str('species');
        age = r.bilingual('age');
        final s = species[sp];
        if (sp != null && s == null) r.error('species', 'нет вида $sp в ${ContentFiles.livestock}');
        if (s != null && !s.ages.any((a) => a.name.ky == options[correct])) {
          r.error('correct', '«${options[correct]}» нет среди возрастных названий вида $sp');
        }
      case GameId.chechen:
        mode = r.oneOf('mode', ChechenMode.values, (m) => m.id);
        meaning = r.str('meaning_ru');
        if (mode == ChechenMode.makal && !prompt.ky.contains('___')) {
          r.error('prompt_ky', 'в пословице нет пропуска «___»');
        }
        if (r.has('tiles')) {
          tiles = r.strings('tiles');
          if (mode != ChechenMode.makal) r.error('tiles', 'плашки бывают только у пословицы (mode = makal)');
          final full = prompt.ky.replaceAll('___', options[correct]).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
          if (tiles != null && tiles.join(' ').split(RegExp(r'\s+')).join(' ') != full.join(' ')) {
            r.error('tiles', 'плашки по порядку должны составлять пословицу целиком');
          }
          if (tiles != null && tiles.length < 3) r.error('tiles', 'нужно не меньше 3 плашек');
        }
        if (r.has('lines')) {
          lines = r.strings('lines');
          if (mode != ChechenMode.tabyshmak) r.error('lines', 'строки бывают только у загадки (mode = tabyshmak)');
          if (lines != null && (lines.length < 2 || lines.any((x) => x.trim().isEmpty))) {
            r.error('lines', 'нужно не меньше 2 непустых строк');
          }
        }
        if (r.has('lines_ru')) {
          linesRu = r.strings('lines_ru');
          if (lines == null) r.error('lines_ru', 'перевод строк без строк lines');
          if (lines != null && linesRu != null && linesRu.length != lines.length) {
            r.error('lines_ru', 'строк перевода ${linesRu.length}, а строк загадки ${lines.length}');
          }
        }
      case GameId.jylkychy || GameId.dastorkon:
        break;
    }
    return OptionQuestion(
      id: id,
      game: g,
      level: level,
      prompt: prompt,
      image: image,
      options: options,
      correct: correct,
      explanation: explanation,
      review: r.review(),
      treeId: treeId,
      target: target,
      species: sp,
      age: age,
      mode: mode,
      meaningRu: meaning,
      perspective: perspective,
      lines: lines,
      linesRu: linesRu,
      slots: slots,
      tiles: tiles,
    );
  }

  HorseTask? _horseTask(_Rec r) {
    final id = r.str('id');
    final level = _level(r);
    final image = r.str('image');
    final color = r.str('horse_color');
    final pens = r.strings('pens');
    final explanation = r.bilingual('explanation');
    if (id == null || level == null || image == null || color == null || pens == null || explanation == null) {
      return null;
    }
    const pensByLevel = {1: 3, 2: 4, 3: 6};
    if (pens.length != pensByLevel[level]) {
      r.error('pens', 'на уровне $level нужно ${pensByLevel[level]} загонов, а не ${pens.length} (ТЗ 4.3)');
    }
    if (pens.toSet().length != pens.length) r.error('pens', 'загоны повторяются');
    for (final p in pens) {
      if (!colors.containsKey(p)) r.error('pens', 'нет масти $p в ${ContentFiles.horseColors}');
    }
    if (!pens.contains(color)) r.error('horse_color', 'масти лошади нет среди загонов');
    final c = colors[color];
    if (c == null) r.error('horse_color', 'нет масти $color');
    if (c != null && !c.images.contains(image)) r.warning('image', 'изображение не из набора масти $color');
    _image(r, 'image', image);
    return HorseTask(
      id: id,
      level: level,
      image: image,
      horseColor: color,
      pens: pens,
      explanation: explanation,
      review: r.review(),
    );
  }

  DastorkonTask? _dastorkonTask(_Rec r) {
    final id = r.str('id');
    final level = _level(r);
    final seats = r.strings('seats');
    final explanation = r.bilingual('explanation');
    if (id == null || level == null || seats == null || explanation == null) return null;

    final List<String> pieces;
    final List<Set<String>> recipients;
    final raw = r.raw['correct_recipients'];
    if (r.has('ustukans')) {
      pieces = r.strings('ustukans') ?? const [];
      final rows = raw is List<Object?> ? raw : null;
      if (rows == null || rows.length != pieces.length || rows.any((x) => x is! List<Object?>)) {
        r.error('correct_recipients', 'для «Всё блюдо» — массив списков, по одному на каждый устукан');
        return null;
      }
      recipients = [for (final row in rows) (row as List<Object?>).whereType<String>().toSet()];
    } else {
      final single = r.str('ustukan');
      final list = r.strings('correct_recipients');
      if (single == null || list == null) return null;
      pieces = [single];
      recipients = [list.toSet()];
    }

    const seatsByLevel = {1: 4, 2: 6, 3: 8};
    // Неожиданный гость занимает одно из мест уровня, пока его нет — место пустует (D43).
    final seated = seats.length + (r.has('guest') ? 1 : 0);
    if (seated != seatsByLevel[level]) {
      r.error('seats', 'на уровне $level за столом ${seatsByLevel[level]} родственников, а не $seated (ТЗ 4.3)');
    }
    if (seats.toSet().length != seats.length) r.error('seats', 'места повторяются');
    for (final s in seats) {
      if (!relatives.containsKey(s)) r.error('seats', 'нет родственника $s в ${ContentFiles.relatives}');
    }
    if (level == 1 && !{'chong_ata', 'chong_ene', 'ata', 'ene'}.containsAll(seats)) {
      r.error('seats', 'на уровне 1 за столом чоң ата, чоң эне, ата, эне (ТЗ 4.3)');
    }
    // Один устукан — режим «по одному» на любом уровне; иначе — «Всё блюдо» уровня (ТЗ 4.8).
    final expectedPieces = config.dishPieces[level] ?? 1;
    if (pieces.length != 1 && pieces.length != expectedPieces) {
      r.error('ustukans', 'на уровне $level на блюде $expectedPieces кус., а не ${pieces.length} (ТЗ 4.8)');
    }
    for (final u in pieces) {
      if (!ustukans.containsKey(u)) r.error('ustukan', 'нет устукана $u в ${ContentFiles.ustukans}');
    }
    // «Неожиданный гость» (ТЗ 4.8): только у «Всё блюдо»; гость — из справочника и не за столом.
    String? guest;
    var guestAfter = 0;
    if (r.has('guest')) {
      guest = r.str('guest');
      guestAfter = r.integer('guest_after') ?? 0;
      if (pieces.length < 2) r.error('guest', 'гость бывает только в «Всё блюдо»');
      if (guest != null && !relatives.containsKey(guest)) {
        r.error('guest', 'нет родственника $guest в ${ContentFiles.relatives}');
      }
      if (guest != null && seats.contains(guest)) r.error('guest', 'гость уже сидит за столом');
      if (guestAfter < 0 || guestAfter >= pieces.length) {
        r.error('guest_after', 'гость приходит после 0…${pieces.length - 1} розданных кусков');
      }
    }
    final allowed = {...seats, ?guest};
    for (var i = 0; i < recipients.length; i++) {
      if (recipients[i].isEmpty) r.error('correct_recipients', 'кусок $i: нет верного получателя');
      if (!allowed.containsAll(recipients[i])) {
        r.error('correct_recipients', 'кусок $i: получатель не сидит за столом');
      }
    }
    List<Bilingual>? notes;
    if (r.has('piece_notes_ky') || r.has('piece_notes_ru')) {
      final ky = r.strings('piece_notes_ky');
      final ru = r.strings('piece_notes_ru');
      if (ky != null && ru != null) {
        if (ky.length != pieces.length || ru.length != pieces.length) {
          r.error('piece_notes_ky', 'по справке на каждый кусок: кусков ${pieces.length}');
        } else {
          notes = [for (var i = 0; i < ky.length; i++) Bilingual(ky[i], ru[i])];
        }
      }
    }
    final situation = r.has('situation_ky') ? r.bilingual('situation') : null;
    if (level < 3 && situation == null) r.error('situation_ky', 'на уровнях 1–2 нужен текст-ориентир (ТЗ 4.3)');
    if (level == 3 && situation != null) r.error('situation_ky', 'на уровне 3 текста-ориентира нет (ТЗ 4.3)');
    final region = r.optStr('region');
    if (level == 3 && region == null) r.warning('region', 'на уровне 3 учитываются региональные различия');
    return DastorkonTask(
      id: id,
      level: level,
      ustukans: pieces,
      seats: seats,
      correctRecipients: recipients,
      situation: situation,
      region: region,
      explanation: explanation,
      review: r.review(),
      guest: guest,
      guestAfter: guestAfter,
      pieceNotes: notes,
    );
  }
}

/// Обёртка над записью JSON: типизированное чтение с накоплением замечаний.
class _Rec {
  _Rec(this.p, this.file, this.path, this.raw);

  final _Parser p;
  final String file;
  String path;
  final Map<String, Object?> raw;

  void error(String key, String msg) => p.issues.add(ContentIssue(IssueLevel.error, file, '$path.$key', msg));
  void warning(String key, String msg) => p.issues.add(ContentIssue(IssueLevel.warning, file, '$path.$key', msg));

  bool has(String key) => raw.containsKey(key);

  _Rec? child(String key, Object? value) {
    if (value is Map<String, Object?>) return _Rec(p, file, '$path.$key', value);
    error(key, 'ожидался объект');
    return null;
  }

  String? str(String key) {
    final v = raw[key];
    if (v is String && v.trim().isNotEmpty) return v;
    error(key, v == null ? 'нет поля' : 'ожидалась непустая строка');
    return null;
  }

  String? optStr(String key) => has(key) ? str(key) : null;

  bool? optBool(String key) {
    if (!has(key)) return null;
    final v = raw[key];
    if (v is bool) return v;
    error(key, 'ожидалось true/false');
    return null;
  }

  int? integer(String key) {
    final v = raw[key];
    if (v is int) return v;
    error(key, v == null ? 'нет поля' : 'ожидалось целое');
    return null;
  }

  double? number(String key) {
    final v = raw[key];
    if (v is num) return v.toDouble();
    error(key, v == null ? 'нет поля' : 'ожидалось число');
    return null;
  }

  List<Object?>? list(String key) {
    final v = raw[key];
    if (v is List<Object?>) return v;
    error(key, v == null ? 'нет поля' : 'ожидался массив');
    return null;
  }

  Map<String, Object?>? map(String key) {
    if (!has(key)) return null;
    final v = raw[key];
    if (v is Map<String, Object?>) return v;
    error(key, 'ожидался объект');
    return null;
  }

  List<String>? strings(String key) {
    final l = list(key);
    if (l == null) return null;
    if (l.isEmpty || !l.every((x) => x is String && x.trim().isNotEmpty)) {
      error(key, 'ожидался непустой массив непустых строк');
      return null;
    }
    return l.cast<String>();
  }

  /// Пара `<key>_ky` / `<key>_ru` — обе обязательны.
  Bilingual? bilingual(String key) {
    final ky = str('${key}_ky');
    final ru = str('${key}_ru');
    if (ky == null || ru == null) return null;
    return Bilingual(ky, ru);
  }

  T? oneOf<T>(String key, List<T> values, String Function(T) idOf) {
    final v = raw[key];
    for (final x in values) {
      if (idOf(x) == v) return x;
    }
    error(key, 'допустимо: ${values.map(idOf).join(', ')}; получено $v');
    return null;
  }

  /// Поле `review` необязательно; нет поля — запись считается непроверенной.
  ReviewStatus review() {
    final v = raw['review'];
    if (v == null) return ReviewStatus.needsExpert;
    for (final s in ReviewStatus.values) {
      if (s.id == v) return s;
    }
    error('review', 'допустимо: needs_expert, approved');
    return ReviewStatus.needsExpert;
  }
}
