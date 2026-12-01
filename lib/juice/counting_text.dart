import 'package:flutter/material.dart';

import 'juice_motion.dart';

/// Число, которое «бежит» к новому значению, когда оно выросло (начисление очков).
/// Уменьшение (плата за подсказку, сброс) и режим без анимаций — мгновенно.
class CountingText extends StatefulWidget {
  const CountingText({
    super.key,
    required this.value,
    required this.style,
    this.reduced = false,
    this.duration = JuiceMotion.count,
    this.maxLines = 1,
  });

  final int value;
  final TextStyle style;
  final bool reduced;
  final Duration duration;
  final int maxLines;

  @override
  State<CountingText> createState() => _CountingTextState();
}

class _CountingTextState extends State<CountingText> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration, value: 1);
  late int _from = widget.value;

  /// Что сейчас написано на экране.
  late int _shown = widget.value;

  int get _current {
    final t = Curves.easeOutCubic.transform(_c.value);
    return (_from + (widget.value - _from) * t).round();
  }

  @override
  void didUpdateWidget(CountingText old) {
    super.didUpdateWidget(old);
    if (widget.value == old.value && widget.reduced == old.reduced) return;
    if (widget.reduced || widget.value <= old.value) {
      _c.stop();
      _c.value = 1;
      _from = widget.value;
      return;
    }
    // Новое начисление посреди счёта: продолжаем с того, что сейчас на экране.
    _from = _c.isAnimating ? _shown : old.value;
    _c
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      _shown = _current;
      return Text('$_shown', key: const ValueKey('balance-text'), style: widget.style, maxLines: widget.maxLines);
    },
  );
}
