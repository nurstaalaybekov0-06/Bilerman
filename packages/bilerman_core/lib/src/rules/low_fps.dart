import 'dart:collection';

/// Детектор «частота кадров долго ниже порога» (ТЗ 4.9, упрощённая графика).
///
/// На вход — длительность каждого кадра (от начала сборки до конца растеризации).
/// Окно — последние кадры общей длительностью не меньше [window]; если в окне кадр
/// в среднем дольше 1/[minFps] секунды, детектор срабатывает (один раз).
/// Паузы без кадров (экран стоит) в счёт не идут: считается только время отрисовки,
/// поэтому редкий одиночный рывок не срабатывает, а затяжное торможение — да.
class LowFpsDetector {
  LowFpsDetector({required int minFps, required this.window})
    : budgetMicros = 1000000 ~/ minFps,
      _windowMicros = window.inMicroseconds;

  final Duration window;
  final int budgetMicros;
  final int _windowMicros;
  final Queue<int> _frames = Queue();
  int _sum = 0;
  bool _fired = false;

  bool get fired => _fired;

  /// Добавить кадр; true — порог пересечён именно сейчас.
  bool add(Duration frame) {
    if (_fired) return false;
    final us = frame.inMicroseconds;
    _frames.addLast(us);
    _sum += us;
    // Самый короткий «хвост» кадров, покрывающий окно.
    while (_frames.length > 1 && _sum - _frames.first >= _windowMicros) {
      _sum -= _frames.removeFirst();
    }
    if (_sum < _windowMicros) return false;
    if (_sum / _frames.length > budgetMicros) {
      _fired = true;
      return true;
    }
    return false;
  }
}
