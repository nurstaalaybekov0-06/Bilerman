import '../config/game_config.dart';

/// «Чечен» — загадка по строчкам (ТЗ 4.8): строки открываются через равные промежутки
/// внутри общего таймера; первая — сразу. [lines] — число строк, [limit] — таймер вопроса.
Duration riddleLineInterval({required Duration limit, required int lines}) =>
    lines <= 1 ? limit : Duration(microseconds: limit.inMicroseconds ~/ lines);

/// Сколько строк открыто к моменту [elapsed] (от 1 до [lines]).
int riddleLinesShown({required Duration elapsed, required Duration limit, required int lines}) {
  if (lines <= 1) return 1;
  final step = riddleLineInterval(limit: limit, lines: lines).inMicroseconds;
  final shown = elapsed.inMicroseconds ~/ step + 1;
  return shown < 1 ? 1 : (shown > lines ? lines : shown);
}

/// Очки за верную отгадку при [shown] открытых строках: 20 за первую, −5 за каждую
/// следующую, не меньше 10 (числа — из конфига).
int riddleLinePoints(RiddleLinesConfig c, int shown) {
  final p = c.firstLinePoints - c.step * (shown - 1);
  return p < c.minPoints ? c.minPoints : p;
}
