import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  LowFpsDetector detector() {
    final c = realConfig();
    return LowFpsDetector(minFps: c.perfLowFps, window: c.perfLowFpsWindow);
  }

  int framesUntilFire(LowFpsDetector d, Duration frame, {int max = 2000}) {
    for (var i = 1; i <= max; i++) {
      if (d.add(frame)) return i;
    }
    return -1;
  }

  test('REQ-4.9-09: 25 кадров/с дольше 5 с — срабатывает; 60 кадров/с — нет', () {
    // 40 мс на кадр → 125 кадров = 5 с.
    expect(framesUntilFire(detector(), const Duration(milliseconds: 40)), 125);
    expect(framesUntilFire(detector(), const Duration(milliseconds: 16)), -1);
    // Ровно 30 кадров/с (33,3 мс) — ещё не «ниже 30».
    expect(framesUntilFire(detector(), const Duration(microseconds: 33333)), -1);
  });

  test('REQ-4.9-09: одиночный рывок среди плавных кадров не срабатывает; после срабатывания — тишина', () {
    final d = detector();
    for (var i = 0; i < 100; i++) {
      d.add(const Duration(milliseconds: 16));
    }
    expect(d.add(const Duration(milliseconds: 900)), isFalse);
    expect(framesUntilFire(d, const Duration(milliseconds: 16)), -1);
    final slow = detector();
    framesUntilFire(slow, const Duration(milliseconds: 50));
    expect(slow.fired, isTrue);
    expect(slow.add(const Duration(milliseconds: 50)), isFalse, reason: 'предлагаем один раз');
  });

  test('REQ-4.9-09: короткое торможение (< окна) не срабатывает, затяжное — да', () {
    final d = detector();
    // 2 с по 50 мс (40 кадров), затем плавно.
    for (var i = 0; i < 40; i++) {
      expect(d.add(const Duration(milliseconds: 50)), isFalse);
    }
    expect(framesUntilFire(d, const Duration(milliseconds: 16), max: 1000), -1);
  });

  test('REQ-4.9-09: порог и окно — из конфига', () {
    final c = configWith('performance', {'low_fps': 20, 'low_fps_seconds': 2});
    final d = LowFpsDetector(minFps: c.perfLowFps, window: c.perfLowFpsWindow);
    // 40 мс = 25 кадров/с — выше порога 20: не срабатывает.
    expect(framesUntilFire(d, const Duration(milliseconds: 40)), -1);
    final d2 = LowFpsDetector(minFps: c.perfLowFps, window: c.perfLowFpsWindow);
    // 60 мс < 20 кадров/с, окно 2 с → 34 кадра (2040 мс).
    expect(framesUntilFire(d2, const Duration(milliseconds: 60)), 34);
  });
}
