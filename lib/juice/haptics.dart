import 'package:flutter/services.dart';

/// Виды тактильного отклика. Сила подобрана мягко: это обучающая игра, ошибка не «бьёт».
enum Haptic {
  /// Взял предмет, выбрал, поймал.
  pick,

  /// Верный ответ, предмет встал на место.
  success,

  /// Ошибка.
  error,

  /// Итог уровня, новая часть юрты.
  celebrate,
}

/// Вибрация. Вызывается только когда она включена в настройках (см. `JuiceController`).
void playHaptic(Haptic haptic) {
  switch (haptic) {
    case Haptic.pick:
      HapticFeedback.selectionClick();
    case Haptic.success:
      HapticFeedback.lightImpact();
    case Haptic.error:
      HapticFeedback.mediumImpact();
    case Haptic.celebrate:
      HapticFeedback.heavyImpact();
  }
}
