import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'game_visuals.dart';
import 'world_art.dart';

/// A textured, articulated horse. Four leg chains follow a four-beat walk;
/// the neck, withers and tail have independent, smaller secondary movements.
/// Walking uses the scene clock so catching the horse freezes its exact pose.
///
/// Лошадь живая и когда стоит: дышит, обмахивается хвостом, время от времени опускает
/// голову к траве ([idle]). У каждой свой ритм ([seed]) — табун не движется строем.
/// Idle-жизнь идёт, пока включено фоновое движение ([GameWorld.ambient]) и не выбрано
/// «уменьшить движение»; в тестах и упрощённой графике лошадь стоит.
class HorseArt extends StatefulWidget {
  const HorseArt({
    super.key,
    required this.coat,
    required this.width,
    required this.height,
    this.selected = false,
    this.animate = true,
    this.walkPhase,
    this.facingRight = false,
    this.idle = true,
    this.seed = 0,
    this.graze = 0,
  });

  /// 0…1 — насколько лошадь опустила голову к траве по внешним часам (остановка бродящей
  /// лошади); 0 — по своему ритму idle-жизни.
  final double graze;

  final String coat;
  final double width;
  final double height;
  final bool selected;

  /// Приветствие и вход в кадр шагом (у образцов в загонах и предмета под пальцем — нет).
  final bool animate;

  /// Фаза шага от внешних часов (бродит, идёт в загон); null — стоит.
  final double? walkPhase;
  final bool facingRight;

  /// Дышит и пасётся, пока стоит.
  final bool idle;

  /// Сдвиг ритма idle-жизни, чтобы лошади не двигались одинаково.
  final int seed;

  @override
  State<HorseArt> createState() => _HorseArtState();
}

class _HorseArtState extends State<HorseArt> with TickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
    value: 1,
  );

  /// Часы idle-жизни, секунды. Один тикер на лошадь, перерисовывается только её сетка.
  final ValueNotifier<double> _idleT = ValueNotifier(0);
  Ticker? _idleTicker;
  double _idleBase = 0;
  bool _initialized = false;
  bool _arriving = true;

  bool get _still => !widget.animate || GameMotionScope.reduced(context);

  void _greet() {
    if (_still) {
      _motion.value = 1;
    } else {
      _motion.forward(from: 0);
    }
  }

  /// Idle-тикер идёт только когда он нужен: фон «живой», движение не уменьшено.
  void _syncIdle() {
    final run = widget.idle && GameWorld.ambient && !GameMotionScope.reduced(context);
    // Спокойная жизнь не требует 60 кадров: сетка пересчитывается ~30 раз в секунду.
    final ticker = _idleTicker ??= createTicker((elapsed) {
      final now = _idleBase + elapsed.inMicroseconds / 1e6;
      if (now - _idleT.value >= 1 / 30) _idleT.value = now;
    });
    if (run && !ticker.isActive) {
      ticker.start().ignore();
    } else if (!run && ticker.isActive) {
      // Часы не обнуляются: после паузы лошадь продолжит с той же позы.
      _idleBase = _idleT.value;
      ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _greet();
    } else if (_still) {
      _motion.value = 1;
    }
    _syncIdle();
  }

  @override
  void didUpdateWidget(HorseArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coat != widget.coat || oldWidget.selected != widget.selected || oldWidget.animate != widget.animate) {
      _arriving = oldWidget.coat != widget.coat;
      _greet();
    }
    if (oldWidget.idle != widget.idle) _syncIdle();
  }

  @override
  void dispose() {
    _motion.dispose();
    _idleTicker?.dispose();
    _idleT.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _still;
    final alive = _idleTicker?.isActive ?? false;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: AnimatedBuilder(
            animation: Listenable.merge([_motion, _idleT]),
            builder: (context, _) {
              final greeting = reduced ? 0.0 : math.sin(_motion.value * math.pi);
              // Вход в кадр: лошадь приходит шагом с той стороны, куда смотрит хвостом.
              final entering =
                  _arriving && !widget.selected && !reduced && widget.walkPhase == null && _motion.value < .8;
              final arrive = entering ? Curves.easeOutCubic.transform(_motion.value / .8) : 1.0;
              final phase = GameMotionScope.reduced(context)
                  ? null
                  : widget.walkPhase ?? (entering ? _motion.value * 3.4 : null);
              final pose = HorsePose(
                phase: phase,
                greeting: greeting,
                idle: alive && phase == null ? _idleT.value : null,
                seed: widget.seed,
                graze: GameMotionScope.reduced(context) ? 0 : widget.graze,
              );
              // Сетка нужна всегда, когда лошадь может двигаться; у неподвижных образцов — обычная картинка.
              final skin =
                  !GameMotionScope.reduced(context) && (widget.animate || alive || phase != null || widget.graze > 0);
              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _HoofShadow(selected: widget.selected, fade: arrive),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: widget.width * .045, vertical: widget.height * .025),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: widget.facingRight ? -1.0 : 1.0),
                      duration: reduced ? Duration.zero : const Duration(milliseconds: 260),
                      curve: Curves.easeInOutCubic,
                      child: Opacity(
                        opacity: entering ? (_motion.value * 5).clamp(0.0, 1.0) : 1,
                        child: Transform.translate(
                          offset: Offset((1 - arrive) * widget.width * .5, 0),
                          child: AtlasArt(
                            WorldArt.replacement('assets/images/horses/${widget.coat}.webp')!,
                            fit: BoxFit.contain,
                            warp: skin ? pose.deform : null,
                          ),
                        ),
                      ),
                      builder: (context, facing, child) => Transform.scale(scaleX: facing, child: child),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Continuous mesh skinning keeps the original coat and silhouette attached to
/// their bones. Coordinates refer to one cell of the six-coat texture atlas.
/// The horse faces left: its head is at small x, so "forward" is −x.
@immutable
class HorsePose {
  const HorsePose({this.phase, this.greeting = 0, this.idle, this.seed = 0, this.graze = 0});

  /// Фаза шага в циклах; null — стоит.
  final double? phase;
  final double greeting;

  /// Время idle-жизни в секундах; null — замерла.
  final double? idle;
  final int seed;

  /// 0…1 — голова к траве по внешним часам (остановка бродящей лошади).
  final double graze;

  Offset deform(Offset point) {
    final x = point.dx;
    final y = point.dy;
    final cycle = (phase ?? 0) * math.pi * 2;
    final walking = phase != null;
    var dx = 0.0;
    var dy = 0.0;
    final breath = walking ? math.sin(cycle * 2) * .004 : greeting * .007;
    // Chest expansion and weight transfer, anchored at the hooves.
    dy -= math.sin(y * math.pi) * breath;
    final neck = ((.48 - x) / .3).clamp(0.0, 1.0) * ((.64 - y) / .38).clamp(0.0, 1.0);
    dx += neck * (walking ? math.sin(cycle + .4) * .009 : greeting * .008);
    dy += neck * (walking ? math.cos(cycle) * .007 : -greeting * .012);
    final tail = ((x - .8) / .2).clamp(0.0, 1.0) * ((y - .35) / .5).clamp(0.0, 1.0);
    // Separate fore and hind leg phases, smooth at the shoulder and hip.
    final inLegs = y > .55 && x > .17 && x < .88;
    if (inLegs) {
      final leg = ((y - .55) / .4).clamp(0.0, 1.0);
      final front = x < .52;
      final nearLeg = front ? x > .35 : x > .77;
      final beat = cycle + (front ? 0.0 : math.pi * .5) + (nearLeg ? 0.0 : math.pi);
      // Копыто в воздухе (lift > 0) несётся вперёд, к голове (−x); на земле уходит назад —
      // лошадь идёт вперёд, а не пятится.
      final stride = walking ? -math.sin(beat) : greeting * .12;
      final lift = walking ? math.max(0.0, math.cos(beat)) : 0.0;
      dx += stride * .062 * leg;
      dy -= lift * .036 * leg * leg;
      // Flexion below the knee/hock while the hoof clears the ground.
      dx += (front ? 1 : -1) * lift * .025 * math.max(0.0, leg - .45);
    }
    dx += tail * (walking ? math.sin(cycle - .8) * .022 : greeting * .024);

    // Щиплет траву на остановке (внешние часы): та же поза, что и в idle-жизни.
    final g = walking ? 0.0 : graze.clamp(0.0, 1.0);
    if (g > 0) {
      // Глубже, чем в своей idle-«пастьбе»: на остановке лошадь тянется к траве, чуть вперёд.
      dy += neck * g * .17;
      dx -= neck * g * .045;
    }

    final s = idle;
    if (s != null && !walking) {
      // У каждой лошади свой ритм.
      final own = seed * 1.7;
      // Дыхание: грудь и живот, копыта на месте.
      dy -= math.sin(y * math.pi) * math.sin(s * 1.9 + own) * .0045;
      // Щиплет траву: раз в ~11 с опускает голову на пару секунд и поднимает.
      // Если голову уже опустили по внешним часам — своя «пастьба» не добавляется сверху.
      final own2 = math.pow(math.max(0.0, math.sin(s * .28 + own * 1.3)), 6).toDouble();
      final grazeIdle = math.max(0.0, own2 - g);
      dy += neck * (grazeIdle * .085 + math.sin(s * 1.1 + own) * .004);
      dx -= neck * grazeIdle * .02;
      // Хвост: ленивые взмахи, иногда — резче (отгоняет мух).
      final flick = .35 + .65 * math.pow(math.max(0.0, math.sin(s * .47 + own * 2.1)), 2);
      dx += tail * math.sin(s * 2.6 + own) * .02 * flick;
      // Переступает задней ногой.
      if (inLegs && x > .6) {
        final leg = ((y - .55) / .4).clamp(0.0, 1.0);
        final shift = math.pow(math.max(0.0, math.sin(s * .37 + own * .9)), 8).toDouble();
        dy -= shift * .02 * leg * leg;
        dx -= shift * .012 * leg;
      }
    }
    return Offset(x + dx, y + dy);
  }
}

class _HoofShadow extends CustomPainter {
  const _HoofShadow({required this.selected, this.fade = 1});
  final bool selected;

  /// 0…1 — тень проявляется, пока лошадь входит в кадр.
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width * .51, size.height * .93),
      width: size.width * .77,
      height: size.height * .09,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = const Color(0xFF322213).withValues(alpha: 0.33 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    if (selected) {
      canvas.drawOval(
        rect.inflate(3),
        Paint()
          ..color = const Color(0xFFFFD788)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_HoofShadow oldDelegate) => oldDelegate.selected != selected || oldDelegate.fade != fade;
}
