import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late DateTime now;
  RoundTimer timer() => RoundTimer(limit: realConfig().chechenTimer, clock: () => now);

  setUp(() => now = DateTime.utc(2026, 10, 1, 12));

  test('REQ-4.3-18: таймер 30 с из конфига, истекает ровно на лимите', () {
    final t = timer()..restart();
    now = now.add(const Duration(seconds: 29));
    expect(t.expired, isFalse);
    expect(t.remaining, const Duration(seconds: 1));
    now = now.add(const Duration(seconds: 5));
    expect(t.expired, isTrue);
    expect(t.elapsed, const Duration(seconds: 30));
  });

  test('REQ-4.9-07: на паузе (свёрнуто, пояснение) время не идёт', () {
    final t = timer()..restart();
    now = now.add(const Duration(seconds: 10));
    t.pause();
    now = now.add(const Duration(minutes: 5));
    expect(t.elapsed, const Duration(seconds: 10));
    t.resume();
    now = now.add(const Duration(seconds: 3));
    expect(t.elapsed, const Duration(seconds: 13));
  });

  test('повторные pause/resume безопасны; restart обнуляет', () {
    final t = timer()..restart();
    t
      ..pause()
      ..pause()
      ..resume()
      ..resume();
    now = now.add(const Duration(seconds: 2));
    expect(t.elapsed, const Duration(seconds: 2));
    t.restart();
    expect(t.elapsed, Duration.zero);
  });

  test('A-30: уровень с пулом меньше минимума недоступен, иначе раунд ≤ 10', () {
    final c = realConfig();
    expect(
      [c.roundSizeFor(0), c.roundSizeFor(4), c.roundSizeFor(5), c.roundSizeFor(8), c.roundSizeFor(40)],
      [0, 0, 5, 8, 10],
    );
    expect(configWith('round.min_size', 1).roundSizeFor(1), 1);
  });
}
