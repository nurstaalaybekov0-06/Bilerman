import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/theme/theme.dart';
import 'haptics.dart';
import 'juice_game.dart';

/// Звуковые события откликов (docs/MOTION.md, «Звуки»). Экран решает, чем их озвучить
/// (`JuiceLayer.onCue`); без обработчика — тишина.
enum JuiceCue { pick, drop, streak, celebrate }

/// Пульт эффектов экрана: одинаковая обратная связь во всех играх.
///
/// Координаты — глобальные (как у `RenderBox.localToGlobal`); слой сам переводит их в свои.
/// В режиме «уменьшить движение» / «упрощённая графика» частицы и полёты не рисуются,
/// но вибрация и события остаются — обратная связь не пропадает.
class JuiceController {
  JuiceController._(this._game, this._layerKey);

  final JuiceGame _game;
  final GlobalKey _layerKey;

  /// Куда летит «+N»: значок баланса в шапке раунда (ставит `ScoreChip`).
  final GlobalKey scoreKey = GlobalKey(debugLabel: 'juice-score');

  bool _reduced = false;
  bool _haptics = true;
  List<Color> _festive = const [];
  Color _success = const Color(0xFF16834A);
  Color _error = const Color(0xFFD0102B);
  Color _gold = const Color(0xFFF2B705);
  TextStyle _scoreStyle = const TextStyle(fontSize: 18);

  /// Баланс в шапке «придержан»: число побежит, когда до него долетит «+N» (причина →
  /// следствие). Экран включает это через [holdScore] в момент ответа.
  final ValueNotifier<bool> scoreHeld = ValueNotifier(false);
  Timer? _holdTimer;

  /// Придержать число баланса до прилёта «+N». Страховка: через 2,2 с отпустит само.
  void holdScore() {
    if (_reduced) return;
    scoreHeld.value = true;
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(milliseconds: 2200), releaseScore);
  }

  void releaseScore() {
    _holdTimer?.cancel();
    _holdTimer = null;
    scoreHeld.value = false;
  }

  void _dispose() {
    _holdTimer?.cancel();
    scoreHeld.dispose();
  }

  /// Озвучка откликов: задаёт экран через [JuiceLayer.onCue]; по умолчанию — тишина.
  void Function(JuiceCue cue)? onCue;

  /// Для тестов: слой эффектов.
  @visibleForTesting
  JuiceGame get game => _game;

  bool get reduced => _reduced;

  Offset? _local(Offset global) {
    final box = _layerKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.globalToLocal(global);
  }

  /// Центр виджета с ключом [key] в глобальных координатах.
  static Offset? centerOf(GlobalKey key) => centerOfContext(key.currentContext);

  static Offset? centerOfContext(BuildContext? context) {
    final box = context?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  void haptic(Haptic h) {
    if (_haptics) playHaptic(h);
  }

  /// Взяли предмет в руку.
  void pick() {
    haptic(Haptic.pick);
    onCue?.call(JuiceCue.pick);
  }

  /// Короткое кольцо от точки касания (поймал, выбрал).
  void tap(Offset global, {Color? color}) {
    haptic(Haptic.pick);
    final at = _reduced ? null : _local(global);
    if (at != null) _game.ring(at, color: color ?? _gold, radius: 26, grow: 2.2);
  }

  /// Плашка встала на своё место (ещё без оценки): короткое кольцо и лёгкий отклик.
  void snap(Offset global, {Color? color}) {
    haptic(Haptic.pick);
    onCue?.call(JuiceCue.drop);
    final at = _reduced ? null : _local(global);
    if (at != null) _game.ring(at, color: color ?? _gold, radius: 20, grow: 1.9, width: 2.5);
  }

  /// Предмет опустился на землю / встал на место: пыль у точки.
  void land(Offset global, {double spread = 1}) {
    onCue?.call(JuiceCue.drop);
    final at = _reduced ? null : _local(global);
    if (at != null) _game.dust(at, spread: spread);
  }

  /// Верно: искры (чем длиннее серия — тем гуще), кольцо, вибрация и «+N» к балансу.
  void correct(Offset global, {int streak = 0, int points = 0}) {
    haptic(Haptic.success);
    final at = _reduced ? null : _local(global);
    if (at == null || points <= 0) releaseScore();
    if (at == null) return;
    final heat = streak.clamp(0, 8) / 8;
    _game
      ..ring(at, color: _success, radius: 24, grow: 2.3 + heat)
      ..sparks(at, colors: _festive, count: 14 + (heat * 18).round(), power: 1 + heat * 0.6);
    if (points > 0) {
      final to = centerOf(scoreKey);
      _game.score(
        at,
        text: '+$points',
        style: _scoreStyle,
        background: _success,
        to: to == null ? null : _local(to),
        onArrive: releaseScore,
      );
    }
  }

  /// Неверно: мягкая красноватая вспышка и кольцо, без агрессии.
  void wrong(Offset global) {
    haptic(Haptic.error);
    final at = _reduced ? null : _local(global);
    if (at == null) return;
    _game
      ..flash(_error)
      ..ring(at, color: _error, radius: 22, grow: 1.9, width: 2.5);
  }

  /// Серия перешла на новый множитель: золотой сноп от бейджа.
  void streakUp(Offset global) {
    onCue?.call(JuiceCue.streak);
    final at = _reduced ? null : _local(global);
    if (at != null) _game.sparks(at, colors: [_gold, const Color(0xFFFFFFFF)], count: 18, power: 0.9);
  }

  /// Празднование: конфетти в цветах палитры.
  void celebrate() {
    haptic(Haptic.celebrate);
    onCue?.call(JuiceCue.celebrate);
    if (!_reduced) _game.confetti(colors: _festive);
  }
}

/// Оборачивает экран игры: содержимое + прозрачный слой эффектов Flame поверх него.
/// Слой не принимает касаний и не виден экранным читалкам.
class JuiceLayer extends StatefulWidget {
  const JuiceLayer({super.key, required this.child, this.reduced = false, this.haptics = true, this.onCue});

  final Widget child;

  /// Упрощённая графика из настроек (системное «уменьшить движение» учитывается само).
  final bool reduced;

  /// Вибрация включена в настройках.
  final bool haptics;

  /// Озвучка откликов (захват, «встал на место», серия, празднование). Звук выключается в
  /// настройках — это решает обработчик (`playSfx`).
  final void Function(JuiceCue cue)? onCue;

  /// Пульт эффектов ближайшего слоя; null — экран без слоя (тогда эффектов просто нет).
  static JuiceController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_JuiceScope>()?.controller;

  @override
  State<JuiceLayer> createState() => _JuiceLayerState();
}

class _JuiceLayerState extends State<JuiceLayer> {
  final _layerKey = GlobalKey(debugLabel: 'juice-layer');
  late final JuiceGame _game = JuiceGame();
  late final JuiceController _controller = JuiceController._(_game, _layerKey);

  @override
  void dispose() {
    _game
      ..clear()
      ..pauseEngine();
    _controller._dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = widget.reduced || MediaQuery.disableAnimationsOf(context);
    if (reduced && !_controller._reduced) _game.clear();
    _controller
      .._reduced = reduced
      .._haptics = widget.haptics
      ..onCue = widget.onCue
      .._success = c.success
      .._error = c.error
      .._gold = c.gold
      // Празднуем цветами флага и «верно» — без посторонних оттенков.
      .._festive = [c.gold, c.brand, c.success, const Color(0xFFFFFFFF)]
      .._scoreStyle = context.type.number.copyWith(color: const Color(0xFFFBF3E4), fontSize: 18, height: 1.2);
    return _JuiceScope(
      controller: _controller,
      child: Stack(
        key: _layerKey,
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (!reduced)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(child: GameWidget<JuiceGame>(game: _game, autofocus: false)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Один раз запускает празднование ближайшего слоя, когда экран появился (итоги, награда).
/// Задержка — чтобы слой успел загрузиться, а переход между экранами закончился.
class JuiceCelebration extends StatefulWidget {
  const JuiceCelebration({super.key, this.delay = const Duration(milliseconds: 420)});

  final Duration delay;

  @override
  State<JuiceCelebration> createState() => _JuiceCelebrationState();
}

class _JuiceCelebrationState extends State<JuiceCelebration> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) JuiceLayer.maybeOf(context)?.celebrate();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _JuiceScope extends InheritedWidget {
  const _JuiceScope({required this.controller, required super.child});

  final JuiceController controller;

  @override
  bool updateShouldNotify(_JuiceScope oldWidget) => controller != oldWidget.controller;
}
