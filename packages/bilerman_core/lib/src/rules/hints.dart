import '../util/rng.dart';

/// Выбор того, что убирает подсказка: один неверный кандидат, ещё не убранный.
/// «Кандидат» — вариант ответа, загон или родственник (ТЗ 4.2, таблица).
/// Возвращает null, если убирать нечего (остались только верные).
/// Порядок [candidates] задаёт вызывающий (порядок на экране) — так выбор воспроизводим.
T? pickHintElimination<T>({
  required List<T> candidates,
  required Set<T> correct,
  required Set<T> alreadyEliminated,
  required Rng rng,
}) {
  final wrong = [
    for (final c in candidates)
      if (!correct.contains(c) && !alreadyEliminated.contains(c)) c,
  ];
  if (wrong.isEmpty) return null;
  return wrong[rng.nextInt(wrong.length)];
}

/// Подсказка в расстановке (ТЗ 4.2: «один элемент закрепляется на верном месте»): место
/// выбирается только среди незакреплённых, которые пусты или заполнены неверно, —
/// закреплять уже верную плашку значило бы взять очки за пустую подсказку (ревью Фазы 7).
/// [placed] — что сейчас стоит на месте (null — пусто). null — подсказывать нечего.
String? pickPlacementHint({
  required List<String> slots,
  required Map<String, String> answer,
  required Map<String, String?> placed,
  required Set<String> pinned,
  required Rng rng,
}) {
  final candidates = [
    for (final s in slots)
      if (!pinned.contains(s) && placed[s] != answer[s]) s,
  ];
  if (candidates.isEmpty) return null;
  return candidates[rng.nextInt(candidates.length)];
}
