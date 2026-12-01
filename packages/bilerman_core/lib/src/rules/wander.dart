import 'dart:math' as math;

/// Бродящие лошади (ТЗ 4.8): смещение лошади [index] в момент [t] — пара чисел в [-1, 1]
/// (доля размаха по x и y). Сумма двух синусов с разными периодами и фазами: движение
/// плавное, без рывков, у каждой лошади своё; [period] — основной период (конфиг).
(double, double) wanderOffset({required Duration t, required int index, required Duration period}) {
  final s = t.inMicroseconds / period.inMicroseconds;
  // «Золотой угол» разносит фазы соседних лошадей.
  final phi = index * 2.399963;
  double wave(double k, double shift) => math.sin(2 * math.pi * s / k + phi + shift);
  final x = 0.6 * wave(1.0, 0) + 0.4 * wave(1.7, 1.3);
  final y = 0.6 * wave(1.3, 2.1) + 0.4 * wave(0.8, 0.7);
  return (x, y);
}
