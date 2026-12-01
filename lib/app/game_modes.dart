import 'package:bilerman_core/bilerman_core.dart';

import '../l10n/app_localizations.dart';

/// Режимы игр и их уровни — как в меню макета (кадры 04 и 29, этап 5).
/// Прохождение уровня и бонус общие для всех режимов игры (D05): уровень открывается
/// проходом предыдущего в любом режиме. `id` — параметр маршрута `?mode=`.
enum GameMode {
  familyTree(GameId.tuugandar, 'who', {1, 2, 3}),
  familyReverse(GameId.tuugandar, 'find', {1, 2, 3}),
  familyBuild(GameId.tuugandar, 'build', {3}),
  herdQuiz(GameId.malchy, 'quiz', {1, 2, 3}),
  herdGrow(GameId.malchy, 'grow', {1, 2, 3}),
  herdScale(GameId.malchy, 'scale', {1, 2, 3}),
  speechMakal(GameId.chechen, 'makal', {1, 2, 3}),
  speechRiddle(GameId.chechen, 'tabyshmak', {1, 2, 3}),
  speechAssemble(GameId.chechen, 'assemble', {3}),
  speechLines(GameId.chechen, 'lines', {1, 2, 3}),
  horseSingle(GameId.jylkychy, 'single', {1, 2, 3}),
  horseHerd(GameId.jylkychy, 'herd', {2, 3}),
  horseCatch(GameId.jylkychy, 'catch', {3}),
  tableSingle(GameId.dastorkon, 'single', {1, 2, 3}),
  tableDish(GameId.dastorkon, 'dish', {2, 3}),
  tableGuest(GameId.dastorkon, 'guest', {2, 3});

  const GameMode(this.game, this.id, this.levels);

  final GameId game;
  final String id;

  /// Уровни, на которых режим есть в меню.
  final Set<int> levels;

  /// Основной режим игры (без `?mode=` в маршруте).
  bool get isDefault => this == forGame(game).first;

  static List<GameMode> forGame(GameId g) => [
    for (final m in values)
      if (m.game == g) m,
  ];

  /// Режим по маршруту; неизвестный или чужой — основной режим игры.
  static GameMode parse(GameId g, String? id) =>
      values.where((m) => m.game == g && m.id == id).firstOrNull ?? forGame(g).first;

  String title(L10n l) => switch (this) {
    familyTree => l.modeFamilyTree,
    familyReverse => l.modeFamilyReverse,
    familyBuild => l.modeFamilyBuild,
    herdQuiz => l.modeHerdQuiz,
    herdGrow => l.modeHerdGrow,
    herdScale => l.modeHerdScale,
    speechMakal => l.modeSpeechMakal,
    speechRiddle => l.modeSpeechRiddle,
    speechAssemble => l.modeSpeechAssemble,
    speechLines => l.modeSpeechLines,
    horseSingle => l.modeHorseSingle,
    horseHerd => l.modeHorseHerd,
    horseCatch => l.modeHorseCatch,
    tableSingle => l.modeTableSingle,
    tableDish => l.modeTableDish,
    tableGuest => l.modeTableGuest,
  };

  /// Название режима в подзаголовке раунда — только у режимов с другой механикой
  /// («Уровень 2 · Табун», «L2 · Всё блюдо»); у вопросов и сборок — только уровень.
  String shortTitle(L10n l) => switch (this) {
    horseHerd || horseCatch || tableDish || tableGuest => title(l),
    _ => '',
  };

  String route(int level) => '/game/${game.id}/play/$level${isDefault ? '' : '?mode=$id'}';
}

/// Сколько оцениваемых заданий даст режим на уровне при текущем контенте; 0 — недоступен
/// («мало заданий», A-30). Для сборок — сумма мест всех задач раунда.
/// [role] — роль игрока в «Туугандар»: вопросы и деревья задаются от её лица (REQ-4.8-33).
int modeRoundSize(GameMode m, int level, ContentBundle content, GameConfig config, {Sex role = Sex.male}) {
  if (!m.levels.contains(level)) return 0;
  final tasks = content.games[m.game]?.tasks ?? const <TaskRecord>[];
  final all = tasks.whereType<OptionQuestion>().toList();
  RoleView forRole({bool reverse = false}) =>
      tuugandarQuestions(base: all, trees: content.trees, role: role, roundSize: config.roundSize, reverse: reverse);
  final questions = m.game == GameId.tuugandar ? forRole().questions : all;
  final rng = SplitMix64(0);
  int capped(int n) => config.roundSizeFor(n);
  // Сборки макета (`assemble.json`): раунд из целых сборок уровня, как у вопросов.
  int? designed(String kind) {
    final n = (content.assemblies[kind] ?? const <PlacementTask>[]).where((t) => t.level == level).length;
    return n == 0 ? null : capped(n);
  }

  switch (m) {
    case GameMode.familyTree:
      return capped(questions.where((q) => q.level == level).length);
    case GameMode.familyReverse:
      return capped(forRole(reverse: true).questions.where((q) => q.level == level).length);
    case GameMode.familyBuild:
      return designed('tree') ??
          buildTreeTasks(
            questions: questions,
            trees: content.trees,
            level: level,
            rng: rng,
          ).fold<int>(0, (s, t) => s + t.evaluations);
    case GameMode.herdQuiz:
      return capped(questions.where((q) => q.level == level).length);
    case GameMode.herdGrow:
      final n = growRound(species: content.species, level: level, rng: rng).length;
      return n < config.minRoundSize ? 0 : n;
    case GameMode.herdScale:
      return designed('timeline') ??
          ageScaleTasks(species: content.species, rng: rng, level: level).fold<int>(0, (s, t) => s + t.evaluations);
    case GameMode.speechMakal:
      return capped(questions.where((q) => q.level == level && q.mode == ChechenMode.makal).length);
    case GameMode.speechRiddle:
      return capped(questions.where((q) => q.level == level && q.mode == ChechenMode.tabyshmak).length);
    case GameMode.speechLines:
      return capped(questions.where((q) => q.level == level && q.mode == ChechenMode.tabyshmak && q.byLines).length);
    case GameMode.speechAssemble:
      return designed('proverb') ?? capped(proverbTasks(questions: questions, level: level, rng: rng).length);
    case GameMode.horseSingle || GameMode.horseHerd || GameMode.horseCatch:
      return playableEvaluations(config, m.game, level, tasks.where((t) => t.level == level).length);
    case GameMode.tableSingle:
      return capped(tasks.whereType<DastorkonTask>().where((t) => t.level == level && !t.isWholeDish).length);
    case GameMode.tableDish:
      final dishes = tasks.whereType<DastorkonTask>().where((t) => t.level == level && t.isWholeDish && !t.hasGuest);
      return dishes.length >= config.dishesPerRound
          ? dishes.take(config.dishesPerRound).fold(0, (s, t) => s + t.ustukans.length)
          : 0;
    case GameMode.tableGuest:
      final dishes = tasks.whereType<DastorkonTask>().where((t) => t.level == level && t.hasGuest);
      return dishes.isEmpty ? 0 : dishes.take(config.dishesPerRound).fold(0, (s, t) => s + t.ustukans.length);
  }
}
