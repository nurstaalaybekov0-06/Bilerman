import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';

import '../data/store.dart';
import 'round_recorder.dart';

enum PlacementKind {
  buildTree('build', GameId.tuugandar, 3, 'tree'),
  ageScale('scale', GameId.malchy, null, 'timeline'),
  proverb('assemble', GameId.chechen, 3, 'proverb');

  const PlacementKind(this.id, this.game, this.onlyLevel, this.contentKind);
  final String id;

  /// Игра режима и единственный уровень (null — любой): режим другой игры или уровня
  /// не открывается даже по прямому маршруту (ревью Фазы 7).
  final GameId game;
  final int? onlyLevel;

  /// Вид сборки в `assemble.json` (кадры 31, 33, 34).
  final String contentKind;

  /// Пословица собирается на время, как обычный «Чечен»: 30 с и +5 быстрее 10 с (T070).
  bool get timed => this == proverb;

  static PlacementKind? tryParse(String? id) => values.where((k) => k.id == id).firstOrNull;
}

enum PlacementPhase { placing, checked, finished }

/// Раунд «расставь по местам» (ТЗ 4.8, кадры 31, 33, 34): «Собери дерево», возрастная шкала,
/// сборка пословицы. Плашки перетаскиваются (или ставятся тапом) на места, «Проверить» —
/// проверка; подсказка закрепляет один элемент на верном месте (ТЗ 4.2). Задания — из
/// `assemble.json`, иначе из генераторов core. Все режимы засчитывают уровень (D05).
class PlacementRoundController extends ChangeNotifier {
  PlacementRoundController._({
    required this.kind,
    required this.tasks,
    required this.recorder,
    required this.config,
    required Rng rng,
  }) : session = RoundSession(
         RoundRules.standard(
           config,
           evaluations: tasks.fold<int>(0, (s, t) => s + t.evaluations),
           timed: kind.timed,
           hintsEnabled: config.orderingHintEffect == HintEffect.pinOneItem,
         ),
       ),
       _rng = rng {
    _startTask();
  }

  static Future<PlacementRoundController> create({
    required PlacementKind kind,
    required GameId game,
    required int level,
    required GameConfig config,
    required ContentBundle content,
    required GameStore store,
    required List<LevelRecord> levels,
    required int balance,
    required void Function(int) onBalance,
    Rng? rng,
    DateTime Function()? now,
    Future<void> Function()? afterFrame,
  }) async {
    if (game != kind.game || (kind.onlyLevel != null && level != kind.onlyLevel)) throw const RoundUnavailable();
    final clock = now ?? DateTime.now;
    final random = rng ?? SplitMix64(clock().microsecondsSinceEpoch);
    final mistakes = await store.loadMistakes(game: game, level: level);
    final questions = content.games[game]?.tasks.whereType<OptionQuestion>().toList() ?? const <OptionQuestion>[];
    final designed = [
      for (final t in content.assemblies[kind.contentKind] ?? const <PlacementTask>[])
        if (t.level == level) t,
    ];
    final all = designed.isNotEmpty
        ? designed
        : switch (kind) {
            PlacementKind.buildTree => buildTreeTasks(
              questions: questions,
              trees: content.trees,
              level: level,
              rng: random,
              ruNames: {for (final t in content.kinshipTerms.values) t.name.ky: t.name.ru},
            ),
            PlacementKind.ageScale => ageScaleTasks(species: content.species, rng: random, level: level),
            PlacementKind.proverb => proverbTasks(questions: questions, level: level, rng: random),
          };
    // Сборки макета и пословицы — раунд обычного размера с повтором ошибок (ТЗ 4.8);
    // деревья и шкалы генераторов — все (в каждом много мест, видов скота всего пять).
    final byRound = designed.isNotEmpty || kind == PlacementKind.proverb;
    final List<PlacementTask> tasks;
    if (byRound) {
      final byId = {for (final t in all) t.id: t};
      final plan = buildRound(
        pool: byId.keys.toList(),
        mistakes: mistakes,
        size: config.roundSize,
        maxRepeats: config.mistakesMaxPerRound,
        rng: random,
      );
      tasks = [for (final id in plan.ids) byId[id]!];
    } else {
      tasks = all;
    }
    // Сборок меньше минимума раунда — режим недоступен (A-30).
    if (tasks.isEmpty || (byRound && tasks.length < config.minRoundSize)) {
      throw const RoundUnavailable();
    }
    late final PlacementRoundController c;
    final recorder = RoundRecorder(
      game: game,
      level: level,
      config: config,
      store: store,
      mistakes: mistakes,
      levels: levels,
      balance: balance,
      onBalance: onBalance,
      onChanged: () => c._notify(),
      now: clock,
      afterFrame: afterFrame,
    );
    c = PlacementRoundController._(kind: kind, tasks: tasks, recorder: recorder, config: config, rng: random);
    return c;
  }

  final PlacementKind kind;
  final List<PlacementTask> tasks;
  final RoundSession session;
  final RoundRecorder recorder;
  final GameConfig config;
  final Rng _rng;

  int _index = 0;
  PlacementPhase _phase = PlacementPhase.placing;

  /// Место → индекс плашки банка.
  final Map<String, int> _placed = {};
  final Set<String> _pinned = {};
  Map<String, bool> _result = const {};
  List<AnswerResult> _answers = const [];
  final List<RoundMistake> _mistakes = [];
  bool _disposed = false;

  int get index => _index;
  PlacementTask get current => tasks[_index];
  PlacementPhase get phase => _phase;
  bool get isLast => _index == tasks.length - 1;
  int get balance => recorder.balance;
  ValueNotifier<bool> get saveFailed => recorder.saveFailed;
  Map<String, bool> get result => _result;
  Set<String> get pinned => _pinned;

  /// Оценки последней проверки: одна за сборку целиком, по одной на место — у дерева генератора.
  List<AnswerResult> get lastAnswers => _answers;
  bool get lastCorrect => _answers.isNotEmpty && _answers.every((a) => a.correct);
  bool get lastTimedOut => _answers.any((a) => a.timedOut);

  /// Верная сборка — места по порядку через « / » (карточка пояснения макета).
  String get solutionText => [for (final s in current.slots) current.answer[s]].join(' / ');

  /// Первый слот сессии для текущего задания.
  int get _offset => tasks.take(_index).fold<int>(0, (s, t) => s + t.evaluations);

  String? tileAt(String slot) => _placed[slot] == null ? null : current.tiles[_placed[slot]!];

  /// Индекс плашки банка на месте [slot] (null — место пусто).
  int? tileIndexAt(String slot) => _placed[slot];
  bool isTileUsed(int i) => _placed.containsValue(i);
  bool get allFilled => current.slots.every(_placed.containsKey);

  void _startTask() {
    _placed.clear();
    _pinned.clear();
    _result = const {};
    _answers = const [];
  }

  /// Поставить плашку [tile] (индекс банка) на место [slot]; занятое место возвращает свою плашку в банк.
  bool place(String slot, int tile) {
    if (_phase != PlacementPhase.placing || _pinned.contains(slot) || !current.slots.contains(slot)) return false;
    _placed.removeWhere((s, t) => t == tile && !_pinned.contains(s));
    _placed[slot] = tile;
    _notify();
    return true;
  }

  /// Снять плашку с места (до проверки).
  void clear(String slot) {
    if (_phase != PlacementPhase.placing || _pinned.contains(slot)) return;
    _placed.remove(slot);
    _notify();
  }

  int _hintSlot(String slot) =>
      current.scoring == PlacementScoring.perSlot ? _offset + current.slots.indexOf(slot) : _offset;

  /// Места, где подсказка что-то даёт: не закреплены и пусты или заполнены неверно.
  List<String> get _hintCandidates => [
    for (final s in current.slots)
      if (!_pinned.contains(s) && tileAt(s) != current.answer[s]) s,
  ];

  HintCheck get hintCheck {
    final candidates = _hintCandidates;
    // Всё уже стоит верно — подсказывать нечего, очки не списываются (ревью Фазы 7).
    if (_phase != PlacementPhase.placing || candidates.isEmpty) return HintCheck(HintBlock.disabled, config.hintPrice);
    // На сборку пословицы — одна подсказка на задание; на дерево/шкалу — одна на место.
    return session.checkHint(_hintSlot(candidates.first), balance: balance);
  }

  /// Подсказка: один элемент закрепляется на верном месте (ТЗ 4.2); выбор места — в core.
  Future<void> useHint() async {
    if (!hintCheck.available) return;
    final t = current;
    final slot = pickPlacementHint(
      slots: t.slots,
      answer: t.answer,
      placed: {for (final s in t.slots) s: tileAt(s)},
      pinned: _pinned,
      rng: _rng,
    );
    if (slot == null) return;
    final want = t.answer[slot]!;
    // Верная плашка: свободная из банка или снятая с места, где она стоит неверно.
    var tile = -1;
    for (var i = 0; i < t.tiles.length; i++) {
      if (t.tiles[i] == want && !_placed.containsValue(i)) tile = i;
    }
    if (tile < 0) {
      final e = _placed.entries.firstWhere(
        (e) => t.tiles[e.value] == want && !_pinned.contains(e.key) && tileAt(e.key) != t.answer[e.key],
      );
      tile = e.value;
      _placed.remove(e.key);
    }
    final hintSlot = _hintSlot(slot);
    session.markHintUsed(hintSlot, balance: balance);
    _placed[slot] = tile;
    _pinned.add(slot);
    _notify();
    await recorder.chargeHint(hintSlot);
  }

  /// «Проверить»: оценки по местам или за сборку целиком; ошибки — в список повторов.
  /// [elapsed] — время задания на таймере (пословица): позже 30 с — неверно, быстрее 10 с — +5.
  void check({Duration? elapsed}) {
    if (_phase != PlacementPhase.placing || !allFilled) return;
    _evaluate(elapsed);
  }

  /// Время вышло (пословица): задание неверно, как бы ни стояли плашки.
  void timeout(Duration limit) {
    if (_phase != PlacementPhase.placing) return;
    _evaluate(limit);
  }

  void _evaluate(Duration? elapsed) {
    final t = current;
    _result = checkPlacement(t, {for (final s in t.slots) s: tileAt(s)});
    final allOk = _result.values.every((v) => v);
    if (t.scoring == PlacementScoring.perSlot) {
      _answers = [
        for (final (i, s) in t.slots.indexed) session.answer(_offset + i, correct: _result[s]!, elapsed: elapsed),
      ];
      for (final (i, a) in _answers.indexed) {
        recorder.recordAnswer(_offset + i, a);
      }
    } else {
      _answers = [session.answer(_offset, correct: allOk, elapsed: elapsed)];
      recorder.recordAnswer(_offset, _answers.single);
    }
    final ok = _answers.every((a) => a.correct);
    final usedHint = _pinned.isNotEmpty;
    recorder.recordMistake(t.id, correct: ok, usedHint: usedHint);
    if (!ok) {
      _mistakes.add(
        RoundMistake(
          explanation: t.explanation,
          given: [for (final s in t.slots) tileAt(s) ?? '—'].join(' / '),
          correct: solutionText,
        ),
      );
    }
    _phase = PlacementPhase.checked;
    _notify();
  }

  Future<NextStep> next() async {
    await recorder.flush();
    if (_phase != PlacementPhase.checked) return NextStep.ignored;
    if (isLast) return NextStep.roundOver;
    _index++;
    _phase = PlacementPhase.placing;
    _startTask();
    _notify();
    return NextStep.advanced;
  }

  Future<RoundSummary> finish({required Set<YurtPart> yurtBefore}) async {
    final s = await recorder.finish(session, _mistakes, yurtBefore: yurtBefore, modeId: kind.id);
    _phase = PlacementPhase.finished;
    _notify();
    return s;
  }

  Future<void> flush() => recorder.flush();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    recorder.dispose();
    _disposed = true;
    super.dispose();
  }
}
