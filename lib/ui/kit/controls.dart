import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../juice/counting_text.dart';
import '../../juice/juice_layer.dart';
import '../theme/theme.dart';
import 'icons.dart';
import 'chuko.dart';

export 'chuko.dart' show ChukoIcon;
import 'game_visuals.dart';

enum BButtonKind { primary, secondary, ghost }

/// Белый текст на красном.
const onBrand = Color(0xFFFFFFFF);

/// Кнопка: основная — красная, вторичная — серая плашка, «прозрачная» — тонкая обводка.
/// Нажатие — лёгкое сжатие. Длинный текст переносится — высота растёт.
class BButton extends StatefulWidget {
  const BButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = BButtonKind.primary,
    this.icon,
    this.dense = false,
  });

  const BButton.secondary({super.key, required this.label, required this.onPressed, this.icon, this.dense = false})
    : kind = BButtonKind.secondary;

  const BButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.dense = false})
    : kind = BButtonKind.ghost;

  final String label;
  final VoidCallback? onPressed;
  final BButtonKind kind;
  final BIcon? icon;

  /// Компактная высота 48 (кнопки уровней).
  final bool dense;

  @override
  State<BButton> createState() => _BButtonState();
}

class _BButtonState extends State<BButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && widget.onPressed != null) setState(() => _down = v);
  }

  @override
  void didUpdateWidget(BButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) _down = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = GameMotionScope.reduced(context);
    final enabled = widget.onPressed != null;
    final (bg, fg, border) = !enabled
        ? (c.disabled, c.muted, null)
        : switch (widget.kind) {
            BButtonKind.primary => (_down ? c.brandPressed : c.brand, onBrand, null),
            BButtonKind.secondary => (_down ? c.sand : c.white, c.ink, null),
            BButtonKind.ghost => (_down ? c.white : c.felt.withValues(alpha: 0), c.ink, c.border),
          };
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _down && !reduced ? 0.97 : 1,
          duration: reduced ? Duration.zero : BMotion.press,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : BMotion.press,
            constraints: BoxConstraints(minHeight: widget.dense ? BShape.minTap : BShape.buttonHeight),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(BShape.rAnswer),
              border: border == null ? null : Border.all(color: border, width: 1.2),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[BIconView(widget.icon!, size: 20, color: fg), const SizedBox(width: 8)],
                Flexible(
                  child: Text(
                    widget.label,
                    style: context.type.button.copyWith(color: fg),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Круглая кнопка «назад» 48×48: серая плашка (на фото — белая).
class BackTile extends StatelessWidget {
  const BackTile({super.key, required this.onTap, this.semanticLabel, this.onImage = false});

  final VoidCallback onTap;
  final String? semanticLabel;

  /// Поверх сцены игры — белый круг.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: semanticLabel ?? L10n.of(context).back,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: BShape.minTap,
          height: BShape.minTap,
          decoration: BoxDecoration(color: onImage ? const Color(0xF2FFFFFF) : c.white, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.only(right: 2),
            child: BIconView(BIcon.back, color: onImage ? const Color(0xFF000000) : c.ink, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Заголовок внутреннего экрана: «назад» + заголовок.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.onBack, this.trailing});

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: BShape.minTap),
    child: Row(
      children: [
        if (onBack != null) ...[BackTile(onTap: onBack!), const SizedBox(width: 14)],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: context.type.heading, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Солнце флага, нарисованное просто: диск и тонкие лучи. Значок баланса.
class SunCoin extends StatelessWidget {
  const SunCoin({super.key, this.size = 20, this.spin = 0});

  final double size;

  /// Поворот лучей (обороты) — при начислении солнце «проворачивается».
  final double spin;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _SunPainter(context.colors.gold, spin)),
  );
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.color, this.spin);

  final Color color;
  final double spin;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.2, r * 0.13);
    canvas.drawCircle(c, r * 0.5, p);
    for (var i = 0; i < 12; i++) {
      final a = (i / 12 + spin) * 2 * math.pi;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r * 0.68, c + d * r * (i.isEven ? 0.98 : 0.86), p);
    }
  }

  @override
  bool shouldRepaint(_SunPainter old) => old.color != color || old.spin != spin;
}

/// Баланс хранилища обновляется сразу; на экране число «добегает» до него, а чүкө
/// проворачивается. Экранным читалкам сразу сообщается настоящее значение.
class ScoreChip extends StatefulWidget {
  const ScoreChip({super.key, required this.balance, this.simple = false, this.width, this.onImage = false});

  final int balance;
  final bool simple;
  final double? width;
  final bool onImage;

  @override
  State<ScoreChip> createState() => _ScoreChipState();
}

class _ScoreChipState extends State<ScoreChip> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..addStatusListener(_onStatus);
  bool _pending = false;
  bool _reduced = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _pending && !_reduced) {
      _pending = false;
      _spin.forward(from: 0);
    }
  }

  void _updateMotionPreference() {
    _reduced = widget.simple || GameMotionScope.reduced(context);
    if (_reduced) {
      _pending = false;
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotionPreference();
  }

  @override
  void didUpdateWidget(ScoreChip old) {
    super.didUpdateWidget(old);
    _updateMotionPreference();
    if (_reduced) return;
    if (widget.balance > old.balance) {
      if (_spin.isAnimating) {
        // Coalesce bursts into one subsequent spin, never reset a moving bone.
        _pending = true;
      } else {
        _spin.forward(from: 0);
      }
    } else if (widget.balance < old.balance) {
      _pending = false;
      if (widget.balance == 0) {
        _spin.stop();
        _spin.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L10n.of(context);
    final ink = widget.onImage ? const Color(0xFF000000) : c.ink;
    return Semantics(
      label: l.balanceSemantics(widget.balance),
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      child: Container(
        width: widget.width ?? 140,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: widget.onImage ? const Color(0xF2FFFFFF) : c.white,
          borderRadius: BorderRadius.circular(BShape.rChip),
        ),
        child: Row(
          children: [
            // Сюда прилетает «+N» слоя эффектов (если экран им обёрнут).
            KeyedSubtree(
              key: JuiceLayer.maybeOf(context)?.scoreKey,
              child: AnimatedBuilder(
                animation: _spin,
                builder: (context, _) =>
                    ChukoIcon(turns: _reduced ? 0 : 3 * Curves.easeOutCubic.transform(_spin.value)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.chukoLabel, style: context.type.captionTight.copyWith(color: ink, height: 1)),
                    _HeldBalance(
                      balance: widget.balance,
                      reduced: _reduced,
                      style: context.type.number.copyWith(color: ink, height: 1.15),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Число баланса: «бежит» к новому значению; если слой эффектов придержал его до прилёта
/// «+N» (`JuiceController.holdScore`) — ждёт и стартует вместе с прилётом.
class _HeldBalance extends StatefulWidget {
  const _HeldBalance({required this.balance, required this.reduced, required this.style});

  final int balance;
  final bool reduced;
  final TextStyle style;

  @override
  State<_HeldBalance> createState() => _HeldBalanceState();
}

class _HeldBalanceState extends State<_HeldBalance> {
  /// Последнее значение, показанное без придержки.
  late int _frozen = widget.balance;

  Widget _number(int value) =>
      CountingText(key: const ValueKey('balance'), value: value, reduced: widget.reduced, style: widget.style);

  @override
  Widget build(BuildContext context) {
    final juice = JuiceLayer.maybeOf(context);
    if (juice == null) return _number(widget.balance);
    return ValueListenableBuilder<bool>(
      valueListenable: juice.scoreHeld,
      builder: (context, held, _) {
        // Трата (подсказка) не ждёт: придерживаем только рост.
        if (!held || widget.balance < _frozen) _frozen = widget.balance;
        return _number(_frozen);
      },
    );
  }
}

/// Плоская карточка: серая плашка без рамки и тени.
class BCard extends StatelessWidget {
  const BCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = BShape.rGameCard,
    this.color,
    this.borderColor,
    this.borderWidth = 1.5,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  /// null или прозрачный — без обводки; иначе обводка этого цвета.
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = borderColor == null || borderColor == Colors.transparent ? null : borderColor;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.white,
        borderRadius: BorderRadius.circular(radius),
        border: ring == null ? null : Border.all(color: ring, width: borderWidth),
      ),
      child: child,
    );
    if (onTap == null && semanticLabel == null) return box;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box),
    );
  }
}

/// Полоса прогресса из сегментов (юрта 6 частей, уровни 3/3).
class SegmentBar extends StatelessWidget {
  const SegmentBar({super.key, required this.total, required this.done, this.segmentWidth, this.gap = 4});

  final int total;
  final int done;
  final double? segmentWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget seg(int i) => Container(
      width: segmentWidth,
      height: 4,
      decoration: BoxDecoration(color: i < done ? c.brand : c.border, borderRadius: BorderRadius.circular(2)),
    );
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: segmentWidth == null ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) SizedBox(width: gap),
            segmentWidth == null ? Expanded(child: seg(i)) : seg(i),
          ],
        ],
      ),
    );
  }
}

/// Тонкая полоса заполнения (прогресс раунда, таймер).
class FillBar extends StatelessWidget {
  const FillBar({super.key, required this.value, required this.color, this.track, this.height = 4});

  final double value;
  final Color color;
  final Color? track;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: value.clamp(0.0, 1.0), end: value.clamp(0.0, 1.0)),
      duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 420),
      curve: BMotion.emphasized,
      builder: (context, amount, _) => Container(
        height: height,
        decoration: BoxDecoration(
          color: track ?? context.colors.border,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: amount,
          child: Container(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height / 2)),
          ),
        ),
      ),
    ),
  );
}

/// Число, которое досчитывает от нуля при появлении (итоги, награды).
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.style, this.prefix = ''});

  final int value;
  final TextStyle style;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final reduced = GameMotionScope.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? value.toDouble() : 0, end: value.toDouble()),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('$prefix${v.round()}', style: style),
    );
  }
}

/// Содержимое фиксированной коробки: если крупный шрифт не влезает по высоте —
/// уменьшается целиком (ТЗ 4.7: масштаб 1,3 без переполнений).
class ShrinkToFit extends StatelessWidget {
  const ShrinkToFit({super.key, required this.child, this.alignment = Alignment.center});

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: SizedBox(width: box.maxWidth, child: child),
    ),
  );
}
