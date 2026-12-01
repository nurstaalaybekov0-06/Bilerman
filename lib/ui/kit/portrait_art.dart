import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'art.dart';
import 'game_visuals.dart';

/// Expressions are triggered by play: a nod, a head shake, a welcoming lean.
enum PortraitMood { neutral, welcoming, pleased, unsure, waiting }

/// Realistic family portraits with a finite nod or shake in response to play.
/// Между откликами портрет едва заметно «дышит» (у каждого свой ритм) — пока включено
/// фоновое движение ([GameWorld.ambient]) и не выбрано «уменьшить движение».
class FamilyPortrait extends StatefulWidget {
  const FamilyPortrait({
    super.key,
    required this.relative,
    this.size = 64,
    this.mood = PortraitMood.neutral,
    this.trigger,
    this.opacity = 1,
    this.ringColor = const Color(0xFFE1C28A),
    this.ringWidth = 1.5,
  });

  final String relative;
  final double size;
  final PortraitMood mood;
  final Object? trigger;
  final double opacity;

  /// Кольцо вокруг портрета (в дереве — роль узла: «Сен», загаданный, верно/неверно).
  final Color ringColor;
  final double ringWidth;

  @override
  State<FamilyPortrait> createState() => _FamilyPortraitState();
}

class _FamilyPortraitState extends State<FamilyPortrait> with TickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// Часы «дыхания», секунды; пересчёт ~30 раз в секунду.
  final ValueNotifier<double> _idleT = ValueNotifier(0);
  Ticker? _idleTicker;
  double _idleBase = 0;
  bool _initialized = false;

  void _syncIdle() {
    final run =
        GameWorld.ambient &&
        !GameMotionScope.reduced(context) &&
        widget.mood != PortraitMood.waiting &&
        widget.opacity > .5;
    final ticker = _idleTicker ??= createTicker((elapsed) {
      final now = _idleBase + elapsed.inMicroseconds / 1e6;
      if (now - _idleT.value >= 1 / 30) _idleT.value = now;
    });
    if (run && !ticker.isActive) {
      ticker.start().ignore();
    } else if (!run && ticker.isActive) {
      _idleBase = _idleT.value;
      ticker.stop();
    }
  }

  void _play() {
    if (GameMotionScope.reduced(context) || widget.mood == PortraitMood.waiting) {
      _motion.value = 1;
    } else {
      _motion.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _play();
    } else if (GameMotionScope.reduced(context)) {
      _motion.value = 1;
    }
    _syncIdle();
  }

  @override
  void didUpdateWidget(FamilyPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.relative != widget.relative || oldWidget.mood != widget.mood || oldWidget.trigger != widget.trigger) {
      _play();
    }
    _syncIdle();
  }

  @override
  void dispose() {
    _motion.dispose();
    _idleTicker?.dispose();
    _idleT.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: Opacity(
        opacity: widget.opacity,
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_motion, _idleT]),
            // Фото рисуется один раз и кэшируется слоем: кивок и «дыхание» меняют только
            // преобразование, а не перерисовывают картинку 30 раз в секунду.
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.ringColor,
                  boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: Padding(
                  padding: EdgeInsets.all(widget.ringWidth),
                  child: ClipOval(
                    child: ArtImage(
                      ArtPaths.relative(widget.relative),
                      width: widget.size - widget.ringWidth * 2,
                      height: widget.size - widget.ringWidth * 2,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
            builder: (context, child) {
              final v = _motion.value;
              final gesture = math.sin(v * math.pi);
              final k = widget.size / 64;
              // Отклик на игру: «принял» — два кивка вниз, «отказал» — качает головой,
              // «сюда» — подаётся навстречу. Амплитуды заметны, но невелики.
              final dx = widget.mood == PortraitMood.unsure ? math.sin(v * math.pi * 6) * gesture * 4.5 * k : 0.0;
              final dy = widget.mood == PortraitMood.pleased ? math.sin(v * math.pi * 3).abs() * gesture * 4 * k : 0.0;
              final lean = widget.mood == PortraitMood.welcoming ? 0.05 : 0.025;
              // «Дыхание» между откликами: у каждого портрета свой ритм.
              final alive = _idleTicker?.isActive ?? false;
              final own = widget.relative.hashCode % 97 * .37;
              final breath = alive ? math.sin(_idleT.value * 1.5 + own) : 0.0;
              return Transform.translate(
                offset: Offset(dx, dy + breath * .5 * k),
                child: Transform.scale(scale: 1 + gesture * lean + breath * .010, child: child),
              );
            },
          ),
        ),
      ),
    ),
  );
}
