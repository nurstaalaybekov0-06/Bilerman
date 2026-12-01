import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../juice/juice_motion.dart';
import '../../ui/kit/game_visuals.dart';

/// Анимации обратной связи (DESIGN_DIRECTION «Язык анимаций», ТЗ 4.7: не только цветом).
enum FxKind {
  /// Верно: «поп» масштаба 1 → 1,15 → 1.
  pop,

  /// Неверно: покачивание по горизонтали (лошадь упирается в ограду).
  shake,

  /// Родственник «кивает» — принял устукан.
  nod,

  /// Родственник «качает головой» — отказ (поворот ±8°).
  refuse,

  /// Верная цель после ошибки — двойной пульс.
  pulse,
}

/// Проигрывает [kind] один раз при каждой смене [trigger]. В упрощённой графике — без анимации.
class Fx extends StatefulWidget {
  const Fx({
    super.key,
    required this.kind,
    required this.trigger,
    required this.child,
    this.simple = false,
    this.playOnMount = true,
  });

  final FxKind kind;
  final Object? trigger;
  final Widget child;
  final bool simple;

  /// Играть ли эффект, если виджет появился уже с заданным [trigger] (false — только на
  /// смену значения: шкала не «вздрагивает» заново при каждом новом блюде).
  final bool playOnMount;

  @override
  State<Fx> createState() => _FxState();
}

class _FxState extends State<Fx> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  }

  bool _initialized = false;
  bool get _reduced => widget.simple || GameMotionScope.reduced(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _c.value = 1;
    } else if (!_initialized && widget.trigger != null && widget.playOnMount) {
      _c.forward(from: 0);
    }
    _initialized = true;
  }

  @override
  void didUpdateWidget(Fx old) {
    super.didUpdateWidget(old);
    if (_reduced) {
      _c.value = 1;
    } else if (widget.trigger != old.trigger && widget.trigger != null) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        final still = _reduced || t == 0 || t == 1;
        final fade = 1 - t;
        var dx = 0.0;
        var dy = 0.0;
        var scale = 1.0;
        var angle = 0.0;
        if (!still) {
          switch (widget.kind) {
            // «Поп» 1 → 1,15 → 1 с возвратом по easeOutBack (общая кривая откликов).
            case FxKind.pop:
              scale = JuiceMotion.pop(t);
            case FxKind.shake:
              dx = math.sin(t * math.pi * 6) * 7 * fade;
            case FxKind.nod:
              dy = -math.sin(t * math.pi * 4).abs() * 6 * fade;
            case FxKind.refuse:
              angle = math.sin(t * math.pi * 6) * 0.14 * fade;
            case FxKind.pulse:
              scale = 1 + 0.06 * math.sin(t * math.pi * 4).abs();
          }
        }
        // Форма дерева одна и та же в покое и в движении: дочерний виджет не пересоздаётся
        // в начале и в конце эффекта (иначе лошадь или портрет «входили бы в кадр» заново).
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(dx, dy, 0, 1)
            ..rotateZ(angle)
            ..scaleByDouble(scale, scale, 1, 1),
          child: child,
        );
      },
    );
  }
}
