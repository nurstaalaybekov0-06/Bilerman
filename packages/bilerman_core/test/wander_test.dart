import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  const period = Duration(seconds: 8);

  test('REQ-4.8-38: смещение бродящей лошади в пределах [-1, 1], у лошадей разное', () {
    for (var i = 0; i < 5; i++) {
      for (var ms = 0; ms < 60000; ms += 137) {
        final (x, y) = wanderOffset(
          t: Duration(milliseconds: ms),
          index: i,
          period: period,
        );
        expect(x.abs(), lessThanOrEqualTo(1.0));
        expect(y.abs(), lessThanOrEqualTo(1.0));
      }
    }
    final t = const Duration(seconds: 3);
    expect(wanderOffset(t: t, index: 0, period: period), isNot(wanderOffset(t: t, index: 1, period: period)));
  });

  test('REQ-4.8-38: движение плавное — за кадр (16 мс) сдвиг меньше 2 % размаха', () {
    for (var ms = 0; ms < 20000; ms += 16) {
      final (x0, y0) = wanderOffset(
        t: Duration(milliseconds: ms),
        index: 2,
        period: period,
      );
      final (x1, y1) = wanderOffset(
        t: Duration(milliseconds: ms + 16),
        index: 2,
        period: period,
      );
      expect((x1 - x0).abs(), lessThan(0.02));
      expect((y1 - y0).abs(), lessThan(0.02));
    }
  });

  test('REQ-4.8-38: уровень и период брожения — из конфига', () {
    final c = realConfig();
    // Цикл блуждания 6 с — как в макете (кадр 36, D38).
    expect((c.tabunWanderLevel, c.tabunWanderPeriod), (3, const Duration(seconds: 6)));
    final off = configWith('tabun.wander', {'level': 0, 'period_seconds': 5});
    expect((off.tabunWanderLevel, off.tabunWanderPeriod), (0, const Duration(seconds: 5)));
  });
}
