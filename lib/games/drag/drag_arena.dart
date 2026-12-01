import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../juice/juice_motion.dart';
import '../../ui/theme/tokens.dart';

/// Общий слой перетаскивания для «Жылкычы» и «Дасторкон» (ADR-005, спеки docs/screens).
///
/// Во время жеста экран не перестраивается: позиция предмета — [pointer], подсветка —
/// отдельный флаг у каждой цели (меняются только «старая» и «новая» цель), сам предмет
/// рисуется в своём RepaintBoundary поверх сцены (ТЗ 4.9 «Перерисовка»).
class DragArenaController {
  DragArenaController({required this.onDrop, this.canDrag, this.onPick, this.onBlocked, this.onDelivered});

  /// Предмет долетел до принявшей его цели (в упрощённой графике — сразу): момент для
  /// «прилип» — пыль, искры, отклик цели. Только представление, на оценку не влияет.
  final void Function(String item, String target)? onDelivered;

  /// Жест начат на предмете, который сейчас нельзя тащить (бродящая лошадь не поймана).
  final void Function(String item)? onBlocked;

  /// Выбор сделан (отпускание над целью или тап → тап). Возвращает true, если цель
  /// приняла предмет; иначе предмет возвращается на место.
  final bool Function(String item, String target) onDrop;
  final bool Function(String item)? canDrag;

  /// Предмет взят пальцем (item) или отпущен (null) — экран знает «взятую» лошадь/кусок
  /// ещё до первого движения, и подсказка (затемнение цели) действует во время жеста.
  final void Function(String? item)? onPick;

  final ValueNotifier<String?> dragging = ValueNotifier(null);
  final ValueNotifier<Offset> pointer = ValueNotifier(Offset.zero);
  final ValueNotifier<String?> selected = ValueNotifier(null);

  /// Возврат предмета на место: (id, откуда) — слой анимирует полёт назад.
  final ValueNotifier<(String, Offset)?> returning = ValueNotifier(null);

  /// Предметы, которые сейчас летят (в цель или обратно): на их местах остаётся «тень».
  final ValueNotifier<Set<String>> flying = ValueNotifier(const {});

  /// Successful placement flies into the receiving place: (item, target, from, to).
  final ValueNotifier<(String, String, Offset, Offset)?> delivering = ValueNotifier(null);

  final Map<String, GlobalKey> _targetKeys = {};
  final Map<String, GlobalKey> _sourceKeys = {};
  final Map<String, ValueNotifier<bool>> _hoverFlags = {};
  GlobalKey? _arenaKey;
  String? _hover;
  Set<String> _disabled = {};

  String? get hover => _hover;

  /// Цели, которые не принимают предмет (подсказка затемнила, ТЗ 4.2).
  set disabled(Set<String> v) => _disabled = v;
  bool isDisabled(String target) => _disabled.contains(target);

  GlobalKey targetKey(String id) => _targetKeys.putIfAbsent(id, GlobalKey.new);
  GlobalKey sourceKey(String id) => _sourceKeys.putIfAbsent(id, GlobalKey.new);
  ValueNotifier<bool> hoverFlag(String id) => _hoverFlags.putIfAbsent(id, () => ValueNotifier(false));

  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final arena = _arenaKey?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || arena == null || !box.attached) return null;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: arena);
    return topLeft & box.size;
  }

  /// Прямоугольник цели в координатах арены (для тестов и раскладки).
  Rect? targetRect(String id) => _targetKeys[id] == null ? null : _rectOf(_targetKeys[id]!);
  Rect? sourceRect(String id) => _sourceKeys[id] == null ? null : _rectOf(_sourceKeys[id]!);

  String? _hitTest(Offset local) {
    for (final e in _targetKeys.entries) {
      if (_disabled.contains(e.key)) continue;
      final r = _rectOf(e.value);
      if (r != null && r.contains(local)) return e.key;
    }
    return null;
  }

  void _setHover(String? id) {
    if (id == _hover) return;
    if (_hover != null) hoverFlag(_hover!).value = false;
    _hover = id;
    if (id != null) hoverFlag(id).value = true;
  }

  Offset _toLocal(Offset global) {
    final arena = _arenaKey?.currentContext?.findRenderObject() as RenderBox?;
    return arena == null ? global : arena.globalToLocal(global);
  }

  void start(String item, Offset global) {
    // Один предмет за раз: второй палец не перехватывает чужое перетаскивание.
    if (dragging.value != null) return;
    if (canDrag?.call(item) == false) {
      onBlocked?.call(item);
      return;
    }
    selected.value = null;
    pointer.value = _toLocal(global);
    dragging.value = item;
    onPick?.call(item);
    // Подсветка — в том же кадре, что и касание (ТЗ 4.9: ≤ 100 мс).
    _setHover(_hitTest(pointer.value));
  }

  /// Движение пальца, который несёт [item]; события других пальцев игнорируются.
  void move(String item, Offset global) {
    if (dragging.value != item) return;
    pointer.value = _toLocal(global);
    _setHover(_hitTest(pointer.value));
  }

  void end(String item) {
    if (dragging.value != item) return;
    final target = _hover;
    final at = pointer.value;
    _setHover(null);
    dragging.value = null;
    final destination = target == null ? null : targetRect(target)?.center;
    final accepted = target != null && onDrop(item, target);
    if (accepted) {
      if (destination != null) {
        delivering.value = (item, target, at, destination);
      } else {
        onDelivered?.call(item, target);
      }
    }
    onPick?.call(null);
    if (!accepted) returning.value = (item, at);
  }

  /// Жест прерван (звонок, сворачивание, потеря фокуса): предмет возвращается,
  /// выбор не засчитывается (ТЗ 4.4). [item] = null — прервать любой жест (сворачивание).
  void cancel([String? item]) {
    final current = dragging.value;
    if (current == null || (item != null && item != current)) return;
    final at = pointer.value;
    _setHover(null);
    dragging.value = null;
    onPick?.call(null);
    returning.value = (current, at);
  }

  /// Тап по предмету — выбрать / снять выбор (альтернативный ввод, ТЗ 4.3).
  void tapItem(String item) {
    if (canDrag?.call(item) == false) return;
    selected.value = selected.value == item ? null : item;
  }

  /// Тап по цели при выбранном предмете — выбор.
  void tapTarget(String target) {
    final item = selected.value;
    if (item == null || _disabled.contains(target)) return;
    selected.value = null;
    final from = sourceRect(item)?.center;
    final to = targetRect(target)?.center;
    final accepted = onDrop(item, target);
    if (!accepted) return;
    if (from != null && to != null) {
      delivering.value = (item, target, from, to);
    } else {
      onDelivered?.call(item, target);
    }
  }

  void dispose() {
    dragging.dispose();
    pointer.dispose();
    selected.dispose();
    returning.dispose();
    delivering.dispose();
    flying.dispose();
    for (final f in _hoverFlags.values) {
      f.dispose();
    }
  }
}

/// Сцена с перетаскиванием: содержимое + слой «летящего» предмета.
class DragArena extends StatefulWidget {
  const DragArena({
    super.key,
    required this.controller,
    required this.child,
    required this.floatingBuilder,
    required this.floatingSize,
    this.simple = false,
    this.deliveryDuration = const Duration(milliseconds: 420),
    this.deliveryArc = 32,
    this.deliveryScale = 0.65,
    this.deliveryCurve = Curves.easeOutCubic,
    this.deliveryOvershoot = JuiceMotion.snapOvershoot,
  });

  final DragArenaController controller;
  final Widget child;
  final Widget Function(BuildContext context, String item) floatingBuilder;
  final Size floatingSize;
  final bool simple;

  /// Полёт принятого предмета в цель: длительность, высота дуги (0 — по прямой: лошадь идёт,
  /// а не прыгает) и масштаб, до которого он уменьшается, «входя» в цель.
  final Duration deliveryDuration;
  final double deliveryArc;
  final double deliveryScale;

  /// Ход по пути к цели: по умолчанию быстро и с замедлением к месту; у того, кто идёт
  /// сам (лошадь), — ровный шаг.
  final Curve deliveryCurve;

  /// На сколько пикселей предмет проскакивает цель и пружинит назад (0 — без перелёта).
  final double deliveryOvershoot;

  @override
  State<DragArena> createState() => _DragArenaState();
}

/// Сведения о полёте предмета для [DragArena.floatingBuilder]: пока предмет летит в цель
/// или обратно, он может ожить (лошадь перебирает ногами и смотрит туда, куда идёт).
class DragFlight extends InheritedWidget {
  const DragFlight({
    super.key,
    required this.progress,
    required this.from,
    required this.to,
    required this.delivery,
    required super.child,
  });

  /// 0…1 по ходу полёта.
  final Animation<double> progress;
  final Offset from;
  final Offset to;

  /// true — летит в принявшую цель, false — возвращается на место.
  final bool delivery;

  static DragFlight? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DragFlight>();

  @override
  bool updateShouldNotify(DragFlight old) =>
      progress != old.progress || from != old.from || to != old.to || delivery != old.delivery;
}

/// Один полёт предмета: в принявшую его цель или обратно на место.
class _Flight {
  _Flight({required this.item, required this.target, required this.from, required this.to, required this.motion});

  final String item;

  /// Цель, которая приняла предмет; null — возврат на место.
  final String? target;
  final Offset from;
  final Offset to;
  final AnimationController motion;

  bool get delivery => target != null;
}

class _DragArenaState extends State<DragArena> with TickerProviderStateMixin {
  final _key = GlobalKey();

  /// Подъём предмета при захвате: чуть крупнее и с тенью (snap/lift, docs/MOTION.md).
  late final AnimationController _lift;
  late final AppLifecycleListener _lifecycle;

  /// Предметы в полёте. У каждого своя анимация: второй бросок не обрывает первый — лошади
  /// табуна идут в загоны одновременно, и каждая доходит и откликается.
  final List<_Flight> _flights = [];

  /// Откуда и какого размера предмет взяли: под палец он «подтягивается» из своего места,
  /// а не возникает там сразу другим.
  Offset? _grabCenter;
  double _grabScale = 1;

  @override
  void initState() {
    super.initState();
    _lift = AnimationController(vsync: this, duration: JuiceMotion.lift);
    widget.controller._arenaKey = _key;
    widget.controller.returning.addListener(_onReturn);
    widget.controller.delivering.addListener(_onDelivery);
    widget.controller.dragging.addListener(_onDragging);
    _lifecycle = AppLifecycleListener(
      onInactive: widget.controller.cancel,
      onHide: widget.controller.cancel,
      onPause: widget.controller.cancel,
    );
  }

  void _onDragging() {
    final item = widget.controller.dragging.value;
    if (item == null) return;
    // Предмет снова взяли, пока он летел (переложить кусок гостя): полёт прекращается
    // без отклика цели — двойника в воздухе не остаётся.
    _abandon(item);
    final origin = widget.controller.sourceRect(item);
    _grabCenter = origin?.center;
    _grabScale = origin == null ? 1 : (origin.width / widget.floatingSize.width).clamp(1.0, 4.0);
    if (widget.simple) {
      _lift.value = 1;
    } else {
      _lift.forward(from: 0);
    }
  }

  void _syncFlying() => widget.controller.flying.value = {for (final f in _flights) f.item};

  void _fly({required String item, String? target, required Offset from, required Offset to}) {
    _abandon(item);
    final motion = AnimationController(
      vsync: this,
      // Возврат мимо цели или при прерывании — 220 мс (таблица анимаций макета).
      duration: target != null ? widget.deliveryDuration : BMotion.returnItem,
    );
    final flight = _Flight(item: item, target: target, from: from, to: to, motion: motion);
    // Только статус «завершено»: оборванный полёт (закрыли экран, снова взяли предмет)
    // цели не «доставляется».
    motion.addStatusListener((status) {
      if (status == AnimationStatus.completed) _land(flight);
    });
    setState(() => _flights.add(flight));
    _syncFlying();
    motion.forward();
  }

  /// Полёт закончен: предмет исчезает из слоя, принявшая цель откликается.
  void _land(_Flight f) {
    if (!mounted || !_flights.contains(f)) return;
    _retire(f);
    final target = f.target;
    if (target != null) widget.controller.onDelivered?.call(f.item, target);
  }

  void _retire(_Flight f) {
    setState(() => _flights.remove(f));
    _syncFlying();
    // Контроллер освобождается после текущего кадра: сейчас может идти его же обратный вызов.
    scheduleMicrotask(f.motion.dispose);
  }

  /// Прекратить полёт предмета [item] без отклика цели.
  void _abandon(String item) {
    for (final f in _flights.where((f) => f.item == item).toList()) {
      f.motion.stop();
      _retire(f);
    }
  }

  void _onReturn() {
    final r = widget.controller.returning.value;
    if (r == null) return;
    final origin = widget.controller.sourceRect(r.$1);
    widget.controller.returning.value = null;
    if (origin == null || widget.simple) return;
    _fly(item: r.$1, from: r.$2, to: origin.center);
  }

  void _onDelivery() {
    final flight = widget.controller.delivering.value;
    if (flight == null) return;
    widget.controller.delivering.value = null;
    if (widget.simple) {
      widget.controller.onDelivered?.call(flight.$1, flight.$2);
      return;
    }
    _fly(item: flight.$1, target: flight.$2, from: flight.$3, to: flight.$4);
  }

  @override
  void didUpdateWidget(DragArena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.simple && !oldWidget.simple && _flights.isNotEmpty) {
      // Включили «упрощённую графику» посреди полёта: предметы сразу на местах, принятые
      // доставлены. Уведомления — после кадра: сейчас идёт построение дерева.
      final landed = [
        for (final f in _flights)
          if (f.target != null) (f.item, f.target!),
      ];
      for (final f in _flights) {
        f.motion.dispose();
      }
      _flights.clear();
      _lift.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncFlying();
        for (final (item, target) in landed) {
          widget.controller.onDelivered?.call(item, target);
        }
      });
    }
  }

  @override
  void dispose() {
    widget.controller.returning.removeListener(_onReturn);
    widget.controller.delivering.removeListener(_onDelivery);
    widget.controller.dragging.removeListener(_onDragging);
    _lifecycle.dispose();
    for (final f in _flights) {
      f.motion.dispose();
    }
    _flights.clear();
    _lift.dispose();
    super.dispose();
  }

  double get _carried => widget.simple ? 1 : 1 + JuiceMotion.liftScale;

  /// Масштаб предмета под пальцем: из размера на поле — к размеру «в руке» (чуть крупнее
  /// обычного), с лёгким перелётом.
  double _liftScale() {
    if (widget.simple) return 1;
    final t = Curves.easeOutBack.transform(_lift.value.clamp(0.0, 1.0));
    return _grabScale + (_carried - _grabScale) * t;
  }

  /// Положение предмета под пальцем: первые мгновения он едет из своего места к пальцу.
  Offset _carryPosition() {
    final pointer = widget.controller.pointer.value;
    final from = _grabCenter;
    if (widget.simple || from == null || _lift.value >= 1) return pointer;
    return Offset.lerp(from, pointer, Curves.easeOutCubic.transform(_lift.value))!;
  }

  Offset _flightPosition(_Flight f) {
    final v = f.motion.value;
    if (!f.delivery) return Offset.lerp(f.from, f.to, BMotion.back.transform(v))!;
    final t = widget.deliveryCurve.transform(v);
    final path = f.to - f.from;
    // Прилипание: у самой цели предмет проскакивает её на несколько пикселей и пружинит назад.
    final overshoot = path.distance < 1
        ? Offset.zero
        : path / path.distance * widget.deliveryOvershoot * JuiceMotion.snap(v);
    return Offset.lerp(f.from, f.to, t)! + overshoot + Offset(0, -math.sin(v * math.pi) * widget.deliveryArc);
  }

  double _flightScale(_Flight f) {
    final v = f.motion.value;
    if (!f.delivery) return _carried + (1 - _carried) * Curves.easeOutCubic.transform(v);
    return _carried + (widget.deliveryScale - _carried) * Curves.easeInOutCubic.transform(v);
  }

  /// Тень под поднятым предметом: гуще, пока его несут, тает при посадке.
  double _flightShadow(_Flight f) => f.delivery ? 1 - Curves.easeIn.transform(f.motion.value) : 1 - f.motion.value;

  @override
  Widget build(BuildContext context) {
    final size = widget.floatingSize;
    return Stack(
      key: _key,
      clipBehavior: Clip.none,
      children: [
        widget.child,
        // Предмет под пальцем. Позицию двигает Flow по ValueNotifier: на движение пальца
        // перерисовывается только этот слой, без build и layout (ТЗ 4.9 «Перерисовка»).
        ValueListenableBuilder<String?>(
          valueListenable: widget.controller.dragging,
          builder: (context, item, _) {
            if (item == null) return const SizedBox.shrink();
            return Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: Flow(
                    delegate: _FloatDelegate(
                      size: size,
                      repaint: Listenable.merge([widget.controller.pointer, _lift]),
                      position: _carryPosition,
                      scale: _liftScale,
                      shadow: () => widget.simple ? 0 : _lift.value,
                    ),
                    children: [const _LiftShadow(), widget.floatingBuilder(context, item)],
                  ),
                ),
              ),
            );
          },
        ),
        // Полёты в цель и возвраты на место (easeOutBack) — тем же способом, каждый своим слоем.
        for (final f in _flights)
          Positioned.fill(
            key: ObjectKey(f),
            child: IgnorePointer(
              child: RepaintBoundary(
                child: DragFlight(
                  progress: f.motion,
                  from: f.from,
                  to: f.to,
                  delivery: f.delivery,
                  child: Flow(
                    delegate: _FloatDelegate(
                      size: size,
                      repaint: f.motion,
                      position: () => _flightPosition(f),
                      scale: () => _flightScale(f),
                      shadow: () => _flightShadow(f),
                    ),
                    children: [
                      const _LiftShadow(),
                      Builder(builder: (context) => widget.floatingBuilder(context, f.item)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Мягкая тень на «земле» под поднятым предметом.
class _LiftShadow extends StatelessWidget {
  const _LiftShadow();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.all(Radius.elliptical(60, 12)),
      boxShadow: [BoxShadow(color: Color(0x59000000), blurRadius: 10, spreadRadius: -2)],
    ),
  );
}

class _FloatDelegate extends FlowDelegate {
  _FloatDelegate({
    required this.size,
    required this.position,
    required this.scale,
    required this.shadow,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Size size;
  final Offset Function() position;
  final double Function() scale;

  /// 0…1 — насколько предмет «в воздухе» (видимость и отступ тени).
  final double Function() shadow;

  Size get _shadowSize => Size(size.width * 0.62, 12);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(i == 0 ? _shadowSize : size);

  @override
  void paintChildren(FlowPaintingContext context) {
    final p = position();
    final factor = scale();
    final air = shadow().clamp(0.0, 1.0);
    if (air > 0) {
      final s = _shadowSize;
      // Тень остаётся на «земле» под предметом и не увеличивается вместе с ним.
      context.paintChild(
        0,
        opacity: air,
        transform: Matrix4.translationValues(p.dx - s.width / 2, p.dy + size.height * factor / 2 - 4 + 6 * air, 0),
      );
    }
    context.paintChild(
      1,
      transform: Matrix4.translationValues(p.dx - size.width * factor / 2, p.dy - size.height * factor / 2, 0)
        ..scaleByDouble(factor, factor, 1, 1),
    );
  }

  @override
  bool shouldRepaint(_FloatDelegate old) => old.size != size;
}

/// Перетаскиваемый предмет. Пока его несут или он летит обратно — на месте «тень».
class DragSource extends StatelessWidget {
  const DragSource({
    super.key,
    required this.id,
    required this.controller,
    required this.child,
    this.enabled = true,
    this.semanticsLabel,
    this.onTap,
  });

  final String id;
  final DragArenaController controller;
  final Widget child;
  final bool enabled;
  final String? semanticsLabel;

  /// Своё действие на тап (поймать бродящую лошадь); по умолчанию — выбор предмета.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: enabled,
      label: semanticsLabel,
      // Отмена касания системой (звонок, системный жест) приходит как PointerCancelEvent;
      // распознаватель превратил бы её в onPanEnd — ловим раньше и возвращаем предмет (ТЗ 4.4).
      child: Listener(
        onPointerCancel: (_) => controller.cancel(id),
        child: GestureDetector(
          key: controller.sourceKey(id),
          behavior: HitTestBehavior.opaque,
          onPanStart: enabled ? (d) => controller.start(id, d.globalPosition) : null,
          onPanUpdate: enabled ? (d) => controller.move(id, d.globalPosition) : null,
          onPanEnd: enabled ? (_) => controller.end(id) : null,
          onPanCancel: enabled ? () => controller.cancel(id) : null,
          onTap: enabled ? (onTap ?? () => controller.tapItem(id)) : null,
          child: ListenableBuilder(
            listenable: Listenable.merge([controller.dragging, controller.flying]),
            // Пока предмет несут или он летит — на месте бледная «тень», без двойника.
            // Выбранный предмет показывает свой контур сам (кадры «выбрана нажатием»).
            builder: (context, child) => Opacity(
              opacity: controller.dragging.value == id || controller.flying.value.contains(id) ? 0.25 : 1,
              child: child,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Цель (загон, место за столом). [builder] получает «под предметом» и «выбран предмет».
class DropTarget extends StatelessWidget {
  const DropTarget({super.key, required this.id, required this.controller, required this.builder, this.semanticsLabel});

  final String id;
  final DragArenaController controller;
  final Widget Function(BuildContext context, bool hovered, bool armed) builder;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        key: controller.targetKey(id),
        behavior: HitTestBehavior.opaque,
        onTap: () => controller.tapTarget(id),
        child: RepaintBoundary(
          child: ValueListenableBuilder<bool>(
            valueListenable: controller.hoverFlag(id),
            builder: (context, hovered, _) => ValueListenableBuilder<String?>(
              valueListenable: controller.selected,
              builder: (context, sel, _) => builder(context, hovered, sel != null),
            ),
          ),
        ),
      ),
    );
  }
}
