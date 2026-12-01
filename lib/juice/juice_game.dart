import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Слой эффектов на Flame: искры, пыль, кольца, вспышка, летящее «+N», конфетти.
///
/// Игра прозрачна и касаний не принимает — она лежит поверх обычных виджетов поля.
/// Движок стоит на паузе, пока нет ни одного эффекта: пустой слой не планирует кадры
/// и не тратит батарею (ТЗ 4.9), а тесты «оседают» как раньше.
///
/// Координаты всех методов — логические пиксели слоя (левый верхний угол — ноль).
class JuiceGame extends FlameGame {
  JuiceGame({math.Random? random}) : _random = random ?? math.Random() {
    pauseEngine();
  }

  final math.Random _random;

  /// Предел одновременно живых частиц: серия быстрых ответов не «заваливает» кадр.
  static const maxParticles = 220;

  /// Предел одновременно живых узлов (кольца, вспышки, «+N»).
  static const maxNodes = 14;

  int _particles = 0;
  int _nodes = 0;

  /// Сколько частиц и узлов сейчас живёт (для тестов и отладки).
  int get liveParticles => _particles;
  int get liveNodes => _nodes;
  bool get idle => _nodes == 0;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  void update(double dt) {
    // Эффекты идут по реальному времени: после долгого кадра эффект там, где ему положено быть,
    // и заканчивается вовремя. Сворачивание сюда не попадает — Flame сам ставит слой на паузу,
    // а после возврата отсчёт начинается заново.
    super.update(dt);
    if (_nodes == 0 && !paused) pauseEngine();
  }

  bool get _ready => isAttached && hasLayout;

  void _spawn(Component node, {int particles = 0}) {
    _nodes++;
    _particles += particles;
    add(node);
    if (paused) resumeEngine();
  }

  void _released(int particles) {
    _nodes = math.max(0, _nodes - 1);
    _particles = math.max(0, _particles - particles);
  }

  /// Убрать всё немедленно (включили «уменьшить движение», экран закрывается).
  void clear() {
    for (final c in children.toList()) {
      if (c is _JuiceParticles || c is _JuiceNode) c.removeFromParent();
    }
  }

  int _budget(int wanted) => math.min(wanted, maxParticles - _particles);

  double _between(double a, double b) => a + (b - a) * _random.nextDouble();

  /// Сноп искр из точки: ромбы и полоски цветов палитры разлетаются и падают.
  void sparks(Offset at, {required List<Color> colors, int count = 16, double power = 1}) {
    if (!_ready || colors.isEmpty) return;
    final n = _budget(count);
    if (n <= 0) return;
    final life = 0.75 + 0.15 * power.clamp(0.0, 2.0);
    _spawn(
      _JuiceParticles(
        count: n,
        onDone: _released,
        position: Vector2(at.dx, at.dy),
        particle: Particle.generate(
          count: n,
          lifespan: life,
          generator: (i) {
            final angle = _between(-math.pi, math.pi);
            // Чуть больше вверх, чем вниз: сноп, а не клякса.
            final speed = _between(90, 250) * power;
            final velocity = Vector2(math.cos(angle) * speed, math.sin(angle) * speed - 70 * power);
            return _piece(
              color: colors[i % colors.length],
              velocity: velocity,
              gravity: 520,
              size: _between(3.5, 6.5),
              spin: _between(-1, 1),
              diamond: i.isEven,
              lifespan: life,
            );
          },
        ),
      ),
      particles: n,
    );
  }

  /// Облачко пыли у земли: копыта, упавший предмет.
  void dust(Offset at, {Color color = const Color(0xFFC9B48A), int count = 8, double spread = 1}) {
    if (!_ready) return;
    final n = _budget(count);
    if (n <= 0) return;
    const life = 0.55;
    _spawn(
      _JuiceParticles(
        count: n,
        onDone: _released,
        position: Vector2(at.dx, at.dy),
        particle: Particle.generate(
          count: n,
          lifespan: life,
          generator: (i) {
            final side = i.isEven ? 1.0 : -1.0;
            final velocity = Vector2(side * _between(18, 70) * spread, -_between(8, 46));
            final radius = _between(3, 6);
            final paint = Paint();
            return AcceleratedParticle(
              lifespan: life,
              speed: velocity,
              acceleration: Vector2(-velocity.x * 1.4, 30),
              child: ComputedParticle(
                lifespan: life,
                renderer: (canvas, p) {
                  final t = p.progress;
                  paint.color = color.withValues(alpha: 0.5 * (1 - t));
                  canvas.drawCircle(Offset.zero, radius * (1 + 1.6 * t), paint);
                },
              ),
            );
          },
        ),
      ),
      particles: n,
    );
  }

  /// Конфетти — два «фонтана» с боков: полоски, ромбы-ою и кружки цветов палитры.
  void confetti({required List<Color> colors, int count = 72}) {
    if (!_ready || colors.isEmpty) return;
    final n = _budget(count);
    if (n <= 0) return;
    final w = size.x;
    final h = size.y;
    const life = 1.5;
    _spawn(
      _JuiceParticles(
        count: n,
        onDone: _released,
        particle: Particle.generate(
          count: n,
          lifespan: life,
          generator: (i) {
            final left = i.isEven;
            final origin = Vector2(left ? -8 : w + 8, h * _between(0.30, 0.42));
            final angle = left ? _between(-1.25, -0.45) : math.pi - _between(-1.25, -0.45);
            final speed = _between(0.55, 1.15) * math.max(w, 320) * 1.25;
            return _piece(
              color: colors[i % colors.length],
              position: origin,
              velocity: Vector2(math.cos(angle) * speed, math.sin(angle) * speed),
              gravity: 760,
              drag: 1.1,
              size: _between(5, 9),
              spin: _between(-1, 1),
              diamond: i % 3 == 0,
              round: i % 3 == 1,
              flutter: true,
              lifespan: life,
            );
          },
        ),
      ),
      particles: n,
    );
  }

  Particle _piece({
    required Color color,
    required Vector2 velocity,
    required double gravity,
    required double size,
    required double spin,
    required double lifespan,
    Vector2? position,
    double drag = 0,
    bool diamond = false,
    bool round = false,
    bool flutter = false,
  }) {
    final paint = Paint();
    final phase = _between(0, math.pi * 2);
    return AcceleratedParticle(
      lifespan: lifespan,
      position: position,
      speed: velocity,
      acceleration: Vector2(-velocity.x * drag, gravity),
      child: ComputedParticle(
        lifespan: lifespan,
        renderer: (canvas, p) {
          final t = p.progress;
          // Гаснет в последней трети.
          paint.color = color.withValues(alpha: (1 - ((t - 0.66) / 0.34).clamp(0.0, 1.0)));
          canvas.save();
          canvas.rotate(phase + spin * t * 9);
          // «Бумажка» переворачивается в воздухе.
          if (flutter) canvas.scale(1, math.cos(phase + t * 14).abs() * 0.8 + 0.2);
          if (round) {
            canvas.drawCircle(Offset.zero, size * 0.42, paint);
          } else if (diamond) {
            canvas.drawPath(_diamond(size), paint);
          } else {
            canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: size * 1.5, height: size * 0.6), paint);
          }
          canvas.restore();
        },
      ),
    );
  }

  static Path _diamond(double s) => Path()
    ..moveTo(0, -s * 0.62)
    ..lineTo(s * 0.44, 0)
    ..lineTo(0, s * 0.62)
    ..lineTo(-s * 0.44, 0)
    ..close();

  /// Кольцо, расходящееся от точки (поймал, попал, прилип).
  void ring(Offset at, {required Color color, double radius = 22, double grow = 2.4, double width = 3}) {
    if (!_ready || _nodes >= maxNodes) return;
    const d = 0.42;
    _spawn(
      _RingNode(color: color, radius: radius, stroke: width, onDone: _released)
        ..position = Vector2(at.dx, at.dy)
        ..scale = Vector2.all(0.6)
        ..addAll([
          ScaleEffect.to(Vector2.all(grow), EffectController(duration: d, curve: Curves.easeOutCubic)),
          OpacityEffect.fadeOut(EffectController(duration: d, curve: Curves.easeIn)),
          RemoveEffect(delay: d + 0.02),
        ]),
    );
  }

  /// Мягкая вспышка на весь слой (ошибка — красноватая, без «наказания»).
  void flash(Color color, {double strength = 0.16}) {
    if (!_ready || _nodes >= maxNodes) return;
    _spawn(
      _FlashNode(color: color, onDone: _released)
        ..size = size.clone()
        ..opacity = 0
        ..add(
          SequenceEffect([
            OpacityEffect.to(strength, EffectController(duration: 0.07, curve: Curves.easeOut)),
            OpacityEffect.fadeOut(EffectController(duration: 0.26, curve: Curves.easeOut)),
            RemoveEffect(),
          ]),
        ),
    );
  }

  /// Всплывающее «+N»: выскакивает из точки [from], замирает и улетает к балансу [to]
  /// (если цели нет — поднимается и тает). [onArrive] — в момент прилёта.
  void score(
    Offset from, {
    required String text,
    required TextStyle style,
    required Color background,
    Offset? to,
    VoidCallback? onArrive,
  }) {
    if (!_ready || _nodes >= maxNodes) {
      onArrive?.call();
      return;
    }
    final node = _ScoreNode(text: text, style: style, background: background, onDone: _released)
      ..position = Vector2(from.dx, from.dy)
      ..scale = Vector2.all(0.3);
    const hold = 0.42;
    const fly = 0.46;
    node.addAll([
      ScaleEffect.to(Vector2.all(1), EffectController(duration: 0.24, curve: Curves.easeOutBack)),
      MoveEffect.by(Vector2(0, -22), EffectController(duration: 0.3, curve: Curves.easeOutCubic)),
    ]);
    if (to == null) {
      node.addAll([
        MoveEffect.by(Vector2(0, -26), EffectController(duration: fly, startDelay: hold, curve: Curves.easeIn)),
        OpacityEffect.fadeOut(EffectController(duration: fly, startDelay: hold, curve: Curves.easeIn)),
        RemoveEffect(delay: hold + fly + 0.02, onComplete: onArrive),
      ]);
    } else {
      node.addAll([
        MoveEffect.to(
          Vector2(to.dx, to.dy),
          EffectController(duration: fly, startDelay: hold, curve: Curves.easeInOutCubic),
        ),
        ScaleEffect.to(Vector2.all(0.5), EffectController(duration: fly, startDelay: hold, curve: Curves.easeIn)),
        OpacityEffect.fadeOut(EffectController(duration: 0.12, startDelay: hold + fly - 0.1)),
        RemoveEffect(delay: hold + fly + 0.02, onComplete: onArrive),
      ]);
    }
    _spawn(node);
  }
}

/// Частицы, которые сообщают игре о своём конце (учёт лимита и пауза движка).
class _JuiceParticles extends ParticleSystemComponent {
  _JuiceParticles({required this.count, required this.onDone, super.particle, super.position});

  final int count;
  final void Function(int particles) onDone;

  @override
  void onRemove() {
    onDone(count);
    super.onRemove();
  }
}

/// Узел эффекта с прозрачностью — цель для OpacityEffect.
abstract class _JuiceNode extends PositionComponent implements OpacityProvider {
  _JuiceNode({required this.onDone, super.anchor});

  final void Function(int particles) onDone;

  @override
  double opacity = 1;

  @override
  void onRemove() {
    onDone(0);
    super.onRemove();
  }
}

class _RingNode extends _JuiceNode {
  _RingNode({required this.color, required this.radius, required this.stroke, required super.onDone})
    : super(anchor: Anchor.center);

  final Color color;
  final double radius;
  final double stroke;
  final Paint _paint = Paint()..style = PaintingStyle.stroke;

  @override
  void render(Canvas canvas) {
    _paint
      ..color = color.withValues(alpha: opacity.clamp(0.0, 1.0))
      // Толщина линии не растёт вместе с кольцом.
      ..strokeWidth = stroke / math.max(0.2, scale.x);
    canvas.drawCircle(Offset.zero, radius, _paint);
  }
}

class _FlashNode extends _JuiceNode {
  _FlashNode({required this.color, required super.onDone});

  final Color color;
  final Paint _paint = Paint();

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    // Виньетка: к краям плотнее, центр почти чистый — задание остаётся читаемым.
    _paint.shader = ui.Gradient.radial(Offset(w / 2, h / 2), math.max(w, h) * 0.7, [
      color.withValues(alpha: 0),
      color.withValues(alpha: opacity.clamp(0.0, 1.0)),
    ]);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _paint);
  }
}

class _ScoreNode extends _JuiceNode {
  _ScoreNode({required String text, required TextStyle style, required this.background, required super.onDone})
    : _text = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout(),
      super(anchor: Anchor.center);

  final TextPainter _text;
  final Color background;
  final Paint _paint = Paint();
  final Paint _layer = Paint();

  @override
  void render(Canvas canvas) {
    final w = _text.width + 24;
    final h = _text.height + 8;
    final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final a = opacity.clamp(0.0, 1.0);
    final fading = a < 1;
    if (fading) {
      _layer.color = Color.fromRGBO(255, 255, 255, a);
      canvas.saveLayer(box.inflate(2), _layer);
    }
    _paint.color = background;
    canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(h / 2)), _paint);
    _text.paint(canvas, Offset(-_text.width / 2, -_text.height / 2));
    if (fading) canvas.restore();
  }

  @override
  void onRemove() {
    _text.dispose();
    super.onRemove();
  }
}
