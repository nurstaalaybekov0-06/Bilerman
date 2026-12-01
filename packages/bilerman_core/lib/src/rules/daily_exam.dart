import '../config/game_config.dart';
import '../game_id.dart';
import '../util/rng.dart';

/// Ключ дня «ГГГГ-ММ-ДД» по локальной дате устройства (ТЗ 4.8: набор зависит только от даты).
String dayKey(DateTime local) =>
    '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

/// Задание дня: по одному заданию из каждой игры (ТЗ 4.8). [pools] — id заданий
/// максимального открытого уровня каждой доступной игры. Генератор — FNV-1a + SplitMix64
/// (ADR-006): одинаковая дата → одинаковый набор на любой версии Dart, в т.ч. после перезапуска.
Map<GameId, String> dailySelection({required String day, required Map<GameId, List<String>> pools}) {
  final out = <GameId, String>{};
  for (final g in GameId.values) {
    final pool = [...?pools[g]]..sort();
    if (pool.isEmpty) continue; // недоступная игра пропускается (A-20)
    final rng = SplitMix64.fromInt64(fnv1a64Int64('bilerman-daily|$day|${g.id}'));
    out[g] = pool[rng.nextInt(pool.length)];
  }
  return out;
}

/// Состояние задания дня (таблица `daily_state`): день последнего выполнения, серия дней
/// и день, за который уже выдана награда за 5/5.
class DailyState {
  const DailyState({this.lastDay, this.streakDays = 0, this.rewardDay});

  final String? lastDay;
  final int streakDays;
  final String? rewardDay;

  bool doneOn(String day) => lastDay == day;
  bool rewardedOn(String day) => rewardDay == day;
}

/// Итог прохождения задания дня: новое состояние и награда (размеры — из конфига).
class DailyCompletion {
  const DailyCompletion({
    required this.state,
    required this.reward,
    required this.streakBonus,
    required this.firstToday,
  });

  final DailyState state;

  /// Награда за полностью верное задание (+25, D24) — один раз в день; иначе 0.
  final int reward;
  final int streakBonus;

  /// Первое выполнение за день: растёт серия; на повторах очки за ответы не начисляются (D24).
  final bool firstToday;
  int get total => reward + streakBonus;
}

/// Задание дня можно повторять (D24): серия растёт при первом выполнении за день даже при
/// ошибках (D25), награда — один раз в день и, если так в конфиге, только за 5/5.
DailyCompletion completeDaily({
  required GameConfig config,
  required DailyState state,
  required String day,
  required int correct,
  required int total,
}) {
  final first = !state.doneOn(day);
  final yesterday = dayKey(DateTime.parse(day).subtract(const Duration(days: 1)));
  final streak = !first ? state.streakDays : (state.lastDay == yesterday ? state.streakDays + 1 : 1);
  final earned = !config.dailyRewardRequiresPerfect || correct >= total;
  final reward = earned && !state.rewardedOn(day) ? config.dailyReward : 0;
  // Бонус за серию (A-23) — за каждый день подряд после первого, не больше максимума; 0 в конфиге — выключен.
  final bonus = first ? ((streak - 1) * config.dailyStreakBonusPerDay).clamp(0, config.dailyStreakBonusMax) : 0;
  return DailyCompletion(
    state: DailyState(lastDay: day, streakDays: streak, rewardDay: reward > 0 ? day : state.rewardDay),
    reward: reward,
    streakBonus: bonus,
    firstToday: first,
  );
}

/// Финальное испытание: по `questions_per_game` заданий каждой игры уровня `exam.level`.
/// null — в какой-то игре не хватает заданий (испытание недоступно, честно сообщаем).
Map<GameId, List<String>>? examSelection({
  required GameConfig config,
  required Map<GameId, List<String>> pools,
  required Rng rng,
}) {
  final out = <GameId, List<String>>{};
  for (final g in GameId.values) {
    final pool = [...?pools[g]]..sort();
    if (pool.length < config.examQuestionsPerGame) return null;
    out[g] = shuffled(pool, rng).take(config.examQuestionsPerGame).toList();
  }
  return out;
}

int examQuestionCount(GameConfig c) => c.examQuestionsPerGame * GameId.values.length;

bool examPassed(GameConfig c, int correct) => correct >= c.examPassCorrect;

/// Испытание открывается после получения всех частей юрты, кроме түндүка (ТЗ 4.8).
bool examUnlocked(GameConfig c, Set<YurtPart> earned) => c.examEnabled && c.yurtParts.values.every(earned.contains);
