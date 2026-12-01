import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// Общий язык «сочных» откликов: одни и те же кривые и длительности во всех играх
/// (docs/MOTION.md). Микрореакции 100–200 мс, переходы 250–400 мс, празднование ≤ 1,5 с.
abstract final class JuiceMotion {
  /// Захват предмета: подъём над полем.
  static const lift = Duration(milliseconds: 140);

  /// Бегущий счётчик очков.
  static const count = Duration(milliseconds: 620);

  /// Шаг серии: короткий «поп» бейджа.
  static const streak = Duration(milliseconds: 320);

  /// Смена поля на пояснение и обратно.
  static const swap = Duration(milliseconds: 320);

  /// Насколько предмет увеличивается, пока его несут.
  static const liftScale = 0.12;

  /// Наибольший перелёт при прилипании к цели, логические пиксели: одинаковый на любом
  /// расстоянии, чтобы дальний бросок не «залетал» на соседние элементы.
  static const snapOvershoot = 10.0;

  /// «Поп» масштаба 1.0 → 1+[peak] → 1.0: быстрый подъём (≈ треть времени) и возврат
  /// по easeOutBack с лёгким провалом ниже единицы. [t] — прогресс 0…1.
  static double pop(double t, {double peak = 0.15}) {
    if (t <= 0 || t >= 1) return 1;
    const rise = 0.36;
    if (t < rise) return 1 + peak * Curves.easeOutCubic.transform(t / rise);
    return 1 + peak * (1 - Curves.easeOutBack.transform((t - rise) / (1 - rise)));
  }

  /// Прилипание к цели (snap with overshoot): доля перелёта 0…1 по ходу полёта [t].
  /// Предмет почти долетел, проскакивает место и пружинит назад; в начале и в конце — 0.
  static double snap(double t) {
    if (t <= 0.55 || t >= 1) return 0;
    final p = (t - 0.55) / 0.45;
    // sin·(1 − p) достигает ≈ 0,58 при p ≈ 0,35 — нормируем к 1.
    return math.sin(p * math.pi) * (1 - p) / 0.58;
  }

  /// Затухающая тряска: [waves] колебаний, амплитуда падает к концу. Возвращает −1…1.
  static double shake(double t, {int waves = 3}) {
    if (t <= 0 || t >= 1) return 0;
    return math.sin(t * waves * 2 * math.pi) * (1 - t);
  }
}
