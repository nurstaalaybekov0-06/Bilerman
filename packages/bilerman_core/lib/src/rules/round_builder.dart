import '../util/rng.dart';
import 'mistakes.dart';

/// Состав раунда: до [maxRepeats] записей из списка ошибок той же игры и уровня,
/// остальное — случайно из пула без повторов (ТЗ 4.8, ASSUMPTIONS A-15).
class RoundPlan {
  const RoundPlan({required this.ids, required this.repeatIds});

  final List<String> ids;
  final Set<String> repeatIds;
}

RoundPlan buildRound({
  required List<String> pool,
  required List<MistakeEntry> mistakes,
  required int size,
  required int maxRepeats,
  required Rng rng,
}) {
  final available = pool.toSet();
  // Сначала самые «трудные»: больше ошибок, затем давнее последний ответ.
  final ranked = mistakes.where((m) => available.contains(m.questionId)).toList()
    ..sort((a, b) {
      final byCount = b.mistakesCount.compareTo(a.mistakesCount);
      if (byCount != 0) return byCount;
      final byTime = a.lastAnswerAt.compareTo(b.lastAnswerAt);
      if (byTime != 0) return byTime;
      return a.questionId.compareTo(b.questionId);
    });

  final repeatLimit = maxRepeats < size ? maxRepeats : size;
  final repeats = [for (final m in ranked.take(repeatLimit)) m.questionId];
  final repeatSet = repeats.toSet();

  // Остальные вопросы из списка ошибок в случайную часть не берём, чтобы повторов
  // было не больше лимита (ТЗ 4.8: «до 3 из 10»); добираем ими, только если пул мал.
  final mistakeIds = {for (final m in ranked) m.questionId};
  // Пул сортируется, чтобы при одинаковом зерне результат не зависел от порядка в JSON.
  final clean = shuffled([...pool.where((id) => !mistakeIds.contains(id))]..sort(), rng);
  final spare = shuffled([...pool.where((id) => mistakeIds.contains(id) && !repeatSet.contains(id))]..sort(), rng);
  final fresh = [...clean, ...spare].take(size - repeats.length);

  return RoundPlan(ids: shuffled([...repeats, ...fresh], rng), repeatIds: repeatSet);
}
