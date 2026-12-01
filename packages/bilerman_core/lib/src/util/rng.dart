import 'package:fixnum/fixnum.dart';

/// Источник случайности. Свой, а не `dart:math Random`: поведение `Random(seed)`
/// не гарантировано между версиями Dart, а задание дня должно быть стабильным (ADR-006).
abstract interface class Rng {
  /// Равномерное целое в [0, max).
  int nextInt(int max);
}

// 64-битные константы задаются через Int64: литералы больше 2^53 не компилируются
// под веб (в JavaScript int — это double). Арифметика Int64 переполняется по модулю
// 2^64 одинаково на Dart VM и в браузере, поэтому последовательности совпадают везде.
final Int64 _golden = Int64.parseHex('9E3779B97F4A7C15');
final Int64 _mix1 = Int64.parseHex('BF58476D1CE4E5B9');
final Int64 _mix2 = Int64.parseHex('94D049BB133111EB');
final Int64 _fnvOffset = Int64.parseHex('CBF29CE484222325');
final Int64 _fnvPrime = Int64.parseHex('100000001B3');

/// SplitMix64 — простой и хорошо перемешивающий генератор.
class SplitMix64 implements Rng {
  /// [seed] в вебе точен до 2^53 — этого хватает для микросекунд и маленьких зёрен.
  SplitMix64(int seed) : _state = Int64(seed);

  /// Зерно из полного 64-битного значения (например, [fnv1a64Int64]).
  SplitMix64.fromInt64(Int64 seed) : _state = seed;

  Int64 _state;

  Int64 _next() {
    _state = _state + _golden;
    var z = _state;
    z = (z ^ z.shiftRightUnsigned(30)) * _mix1;
    z = (z ^ z.shiftRightUnsigned(27)) * _mix2;
    return z ^ z.shiftRightUnsigned(31);
  }

  /// Сырое 64-битное значение. Точно на Dart VM; в вебе int не вмещает 64 бита.
  int nextRaw() => _next().toInt();

  @override
  int nextInt(int max) {
    if (max <= 0) throw RangeError.value(max, 'max', 'должно быть > 0');
    // Берём старшие 31 бит без знака; смещение по модулю пренебрежимо для малых max.
    return _next().shiftRightUnsigned(33).toInt() % max;
  }
}

/// FNV-1a 64 над UTF-16 кодами строки — стабильный хэш для зерна генератора.
Int64 fnv1a64Int64(String s) {
  var h = _fnvOffset;
  for (final c in s.codeUnits) {
    h ^= c & 0xFF;
    h *= _fnvPrime;
    h ^= c >> 8;
    h *= _fnvPrime;
  }
  return h;
}

/// [fnv1a64Int64] как int. Точно на Dart VM; для зерна используйте [SplitMix64.fromInt64].
int fnv1a64(String s) => fnv1a64Int64(s).toInt();

/// Перемешивание Фишера — Йетса копии списка.
List<T> shuffled<T>(List<T> items, Rng rng) {
  final out = List<T>.of(items);
  for (var i = out.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final t = out[i];
    out[i] = out[j];
    out[j] = t;
  }
  return out;
}
