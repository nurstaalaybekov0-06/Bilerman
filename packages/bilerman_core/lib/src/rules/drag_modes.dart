import '../content/models.dart';
import '../config/game_config.dart';
import '../game_id.dart';
import '../util/rng.dart';
import 'round_session.dart';

/// Раскладка раунда «Жылкычы» по табунам (ТЗ 4.8 «Табун»).
/// L1 — по одной лошади без таймера; L2/L3 — табуны с общим временем.
class TabunPlan {
  const TabunPlan({required this.herds, required this.secondsPerHorse});

  /// Номера слотов раунда, сгруппированные по табунам.
  final List<List<int>> herds;
  final int secondsPerHorse;

  int get horses => herds.fold(0, (s, h) => s + h.length);

  bool get isTimed => herds.any((h) => h.length > 1);

  /// Время на табун: N лошадей × секунд на лошадь; null — без таймера.
  Duration? timeFor(int herdIndex) => isTimed ? Duration(seconds: herds[herdIndex].length * secondsPerHorse) : null;
}

TabunPlan planTabun(GameConfig c, int level) {
  final size = c.tabunHerdSize[level];
  if (size == null) throw ArgumentError.value(level, 'level');
  final total = c.tabunHorsesPerRound;
  final herds = <List<int>>[];
  for (var start = 0; start < total; start += size) {
    final end = start + size < total ? start + size : total;
    herds.add([for (var i = start; i < end; i++) i]);
  }
  return TabunPlan(herds: herds, secondsPerHorse: c.tabunSecondsPerHorse);
}

/// Время табуна вышло: все неразведённые лошади — ошибки (ТЗ 4.8).
List<AnswerResult> expireHerd(RoundSession session, List<int> herd) => [
  for (final slot in herd)
    if (!session.isAnswered(slot)) session.answer(slot, correct: false),
];

/// Раскладка раунда «Дасторкон» по блюдам (ТЗ 4.8 «Всё блюдо»).
class DishPlan {
  const DishPlan({required this.dishes});

  final List<List<int>> dishes;

  int get pieces => dishes.fold(0, (s, d) => s + d.length);
  bool get isWholeDish => dishes.any((d) => d.length > 1);
}

/// L1 — 10 заданий по одному устукану; L2/L3 — `dishes_per_round` блюд по 4/6 кусков.
DishPlan planDishes(GameConfig c, int level) {
  final pieces = c.dishPieces[level];
  if (pieces == null) throw ArgumentError.value(level, 'level');
  if (pieces == 1) {
    return DishPlan(
      dishes: [
        for (var i = 0; i < c.roundSize; i++) [i],
      ],
    );
  }
  return DishPlan(
    dishes: [
      for (var d = 0; d < c.dishesPerRound; d++) [for (var p = 0; p < pieces; p++) d * pieces + p],
    ],
  );
}

/// Шкала уважения гостей (ТЗ 4.8, Q8): старт 100, −20 за ошибку, на нуле блюдо провалено.
class RespectMeter {
  RespectMeter({required this.start, required this.penalty, required this.failAt}) : _value = start;

  factory RespectMeter.fromConfig(GameConfig c) =>
      RespectMeter(start: c.respectStart, penalty: c.respectPenalty, failAt: c.respectFailAt);

  final int start;
  final int penalty;
  final int failAt;
  int _value;

  int get value => _value;
  double get fraction => start == 0 ? 0 : _value / start;
  bool get failed => _value <= failAt;

  void registerMistake() {
    _value = (_value - penalty).clamp(failAt, start);
  }
}

/// Ход раздачи одного блюда: очки идут через [RoundSession], здесь — шкала,
/// провал блюда и бонус за полностью верную раздачу.
class DishTracker {
  DishTracker({required this.session, required this.slots, required this.respect, required this.perfectBonus});

  final RoundSession session;
  final List<int> slots;
  final RespectMeter respect;
  final int perfectBonus;
  bool _closed = false;
  bool _bonusAwarded = false;

  bool get isDone => _closed || slots.every(session.isAnswered);
  bool get failed => respect.failed;
  bool get bonusAwarded => _bonusAwarded;

  /// Все куски блюда отданы верно (подсказки не мешают бонусу).
  bool get isPerfect => slots.every((s) => session.isAnswered(s)) && slots.every(_correct);

  /// Блюдо роздано целиком верно и без подсказок — так считается «верно» для списка ошибок (A-14).
  bool get cleanForMistakes => isPerfect && !slots.any(session.hintUsedOn);

  bool _correct(int slot) => session.answerFor(slot)?.correct ?? false;

  /// Ответ на кусок. При провале шкалы остальные куски засчитываются ошибками.
  List<AnswerResult> answer(int slot, {required bool correct}) {
    if (!slots.contains(slot)) throw ArgumentError.value(slot, 'slot', 'не из этого блюда');
    if (_closed) throw StateError('блюдо уже закрыто');
    final results = [session.answer(slot, correct: correct)];
    if (!results.first.correct) {
      respect.registerMistake();
      if (respect.failed) {
        for (final s in slots) {
          if (!session.isAnswered(s)) results.add(session.answer(s, correct: false));
        }
        _closed = true;
      }
    }
    if (!_closed && slots.every(session.isAnswered)) {
      _closed = true;
      if (isPerfect && perfectBonus > 0) {
        session.addBonus(BonusKind.dishPerfect, perfectBonus);
        _bonusAwarded = true;
      }
    }
    return results;
  }
}

/// Сколько оценок даёт уровень при данном пуле записей; 0 — уровень недоступен (A-30).
/// «Всё блюдо» (куски > 1): нужно `dishes_per_round` блюд, оценок — блюда × куски.
int playableEvaluations(GameConfig c, GameId game, int level, int records) {
  final pieces = c.dishPieces[level] ?? 1;
  if (game == GameId.dastorkon && pieces > 1) {
    return records >= c.dishesPerRound ? c.dishesPerRound * pieces : 0;
  }
  if (game == GameId.jylkychy) {
    // «Раунд состоит из 10 лошадей» — tabun.horses_per_round (ТЗ 4.8).
    if (records < c.minRoundSize) return 0;
    return records < c.tabunHorsesPerRound ? records : c.tabunHorsesPerRound;
  }
  return c.roundSizeFor(records);
}

/// Загоны табуна (A-25): масти всех лошадей табуна + добор до нужного числа
/// из загонов первой лошади, затем из всех мастей. Порядок перемешан.
List<String> herdPens({
  required List<String> horseColors,
  required List<String> firstHorsePens,
  required List<String> allColors,
  required int count,
  required Rng rng,
}) {
  final pens = <String>{...horseColors};
  for (final p in [...shuffled(firstHorsePens, rng), ...shuffled(allColors, rng)]) {
    if (pens.length >= count) break;
    pens.add(p);
  }
  return shuffled(pens.toList(), rng);
}

/// «Неожиданный гость» (ТЗ 4.8): предварительная раздача блюда. Куски кладутся без оценки
/// и перекладываются до подтверждения; гость садится за стол после [DastorkonTask.guestAfter]
/// разложенных кусков (и больше не уходит); подтвердить можно, когда разложено всё.
class HeldDistribution {
  HeldDistribution(this.task, this.slots) : _arrived = task.guestAfter == 0;

  final DastorkonTask task;

  /// Слоты кусков этого блюда в раунде.
  final List<int> slots;
  final Map<int, String> _held = {};
  bool _arrived;

  bool get guestArrived => task.hasGuest && _arrived;
  String? heldAt(int slot) => _held[slot];

  /// Кто сидит за столом сейчас.
  List<String> get seats => [...task.seats, if (guestArrived) task.guest!];
  bool get complete => slots.every(_held.containsKey);

  /// Положить (или переложить) кусок [slot] родственнику [relative]. false — нельзя:
  /// кусок не из блюда, родственника нет за столом (гость ещё не пришёл) или он уже у него.
  bool give(int slot, String relative) {
    if (!slots.contains(slot) || !seats.contains(relative) || _held[slot] == relative) return false;
    _held[slot] = relative;
    if (!_arrived && _held.length >= task.guestAfter) _arrived = true;
    return true;
  }
}

/// Бродящие лошади (ТЗ 4.8): тащить можно только пойманную касанием лошадь.
/// [active] = false (нет брожения) — все лошади считаются пойманными.
class CatchState {
  CatchState({required this.active});

  final bool active;
  final Set<int> _caught = {};

  bool isCaught(int slot) => !active || _caught.contains(slot);

  /// Поймать лошадь; true — поймана только что.
  bool catchHorse(int slot) => active && _caught.add(slot);
}
