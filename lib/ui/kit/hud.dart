import 'dart:math' as math;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

import '../../juice/juice_layer.dart';
import '../../juice/juice_motion.dart';
import '../../l10n/app_localizations.dart';
import '../../state/round_recorder.dart';
import '../theme/theme.dart';
import 'controls.dart';
import 'icons.dart';
import 'game_visuals.dart';

/// Компактная раскладка игровых экранов 360×640 (макет: «-compact» кадры, D04).
bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).height < 700;

/// «×1,5» — десятичная запятая в обоих языках.
String formatMultiplier(double m) {
  final s = m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toString();
  return '×${s.replaceAll('.', ',')}';
}

/// Заголовок и подзаголовок раунда. В шаге задания дня / финала (кадры 12, 13) — «Бүгүн» /
/// «Финал» и «Туугандар · L3» (повтор дня — «Тренировка · …»), иначе — игра и [subtitle].
(String, String) roundHeading(
  L10n l,
  StepFrame? frame, {
  required GameId game,
  required int level,
  required String subtitle,
}) {
  final name = switch (game) {
    GameId.tuugandar => l.gameTuugandar,
    GameId.jylkychy => l.gameJylkychy,
    GameId.malchy => l.gameMalchy,
    GameId.chechen => l.gameChechen,
    GameId.dastorkon => l.gameDastorkon,
  };
  if (frame == null) return (name, subtitle);
  return (
    frame.exam ? l.stepTitleExam : l.stepTitleDaily,
    [if (frame.practice) l.practicePrefix, l.stepSubtitle(name, level)].join(' · '),
  );
}

/// Плашка HUD поверх кадра игры: белая, читается на любом фото.
const _pill = Color(0xF2FFFFFF);
const _ink = Color(0xFF000000);
const _mutedInk = Color(0xFF6E6B65);

/// Тень текста поверх фото.
const _textShadow = [Shadow(color: Color(0x8C000000), blurRadius: 10)];

/// Верхняя строка раунда: «назад», игра и уровень, баланс — поверх кадра игры.
class RoundTopBar extends StatelessWidget {
  const RoundTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.balance,
    required this.onExit,
    this.simple = false,
  });

  final String title;
  final String subtitle;
  final int balance;
  final VoidCallback onExit;
  final bool simple;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final l = L10n.of(context);
    return SizedBox(
      height: BShape.minTap,
      child: Row(
        children: [
          BackTile(onTap: onExit, semanticLabel: l.exitRoundTitle, onImage: true),
          const SizedBox(width: 12),
          Expanded(
            child: ShrinkToFit(
              alignment: AlignmentDirectional.centerStart,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.section.copyWith(color: const Color(0xFFFFFFFF), shadows: _textShadow),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: t.captionTight.copyWith(color: const Color(0xE6FFFFFF), shadows: _textShadow),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ScoreChip(balance: balance, simple: simple, onImage: true),
        ],
      ),
    );
  }
}

/// Состояние кнопки подсказки (`HintButton`): доступна или почему нет.
enum HintChipState { available, low, used, limit, select, forbidden }

HintChipState hintChipState(HintCheck check) => switch (check.block) {
  HintBlock.none => HintChipState.available,
  HintBlock.notEnoughPoints => HintChipState.low,
  HintBlock.roundLimit => HintChipState.limit,
  HintBlock.disabled => HintChipState.forbidden,
  HintBlock.alreadyUsedOnSlot || HintBlock.slotAnswered => HintChipState.used,
};

/// Вторая строка HUD: нить прогресса N/10, серия и множитель, подсказка с ценой.
class RoundHudRow extends StatelessWidget {
  const RoundHudRow({
    super.key,
    required this.accent,
    required this.progressLabel,
    required this.progress,
    required this.streak,
    required this.multiplier,
    required this.hintState,
    required this.hintPrice,
    required this.hintsUsed,
    required this.hintsPerRound,
    required this.onHint,
    this.simple = false,
    this.tierUp = false,
  });

  final Color accent;

  /// «3/10» или «3/10 · Повтор».
  final String progressLabel;
  final double progress;
  final int streak;
  final double multiplier;
  final HintChipState hintState;
  final int hintPrice;
  final int hintsUsed;
  final int hintsPerRound;
  final VoidCallback onHint;
  final bool simple;

  /// Последний ответ поднял множитель — вокруг бейджа разлетаются лучи.
  final bool tierUp;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: BShape.minTap,
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            label: progressLabel,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    progressLabel,
                    style: context.type.secondaryStrong.copyWith(color: const Color(0xFFFFFFFF), shadows: _textShadow),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 6),
                FillBar(value: progress, color: const Color(0xFFFFFFFF), track: const Color(0x4DFFFFFF), height: 5),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        ComboBadge(streak: streak, multiplier: multiplier, simple: simple, tierUp: tierUp),
        const SizedBox(width: 8),
        HintChip(state: hintState, price: hintPrice, used: hintsUsed, limit: hintsPerRound, onTap: onHint),
      ],
    ),
  );
}

/// Серия и множитель: белая плашка; при ×1,5/×2 — солнечно-жёлтая. Каждый шаг серии —
/// короткий «поп» (чем длиннее серия, тем заметнее), новый множитель — лучи и золотой
/// сноп, сброс серии — плашка «оседает».
class ComboBadge extends StatefulWidget {
  const ComboBadge({
    super.key,
    required this.streak,
    required this.multiplier,
    this.simple = false,
    this.tierUp = false,
  });

  final int streak;
  final double multiplier;
  final bool simple;
  final bool tierUp;

  @override
  State<ComboBadge> createState() => _ComboBadgeState();
}

class _ComboBadgeState extends State<ComboBadge> with TickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: BMotion.combo);
  late final AnimationController _step = AnimationController(vsync: this, duration: JuiceMotion.streak);

  /// Последнее изменение серии — сброс (плашка оседает, а не подпрыгивает).
  bool _lost = false;

  bool get _reduced => widget.simple || GameMotionScope.reduced(context);

  @override
  void didUpdateWidget(ComboBadge old) {
    super.didUpdateWidget(old);
    if (_reduced) {
      _burst.value = 0;
      _step.value = 0;
      return;
    }
    if (widget.streak != old.streak) {
      _lost = widget.streak < old.streak;
      _step.forward(from: 0);
    }
    // Лучи — только когда множитель вырос: потерю серии не празднуем.
    if (widget.tierUp && widget.multiplier > old.multiplier) {
      _burst.forward(from: 0);
      final at = JuiceController.centerOfContext(context);
      if (at != null) JuiceLayer.maybeOf(context)?.streakUp(at);
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    _step.dispose();
    super.dispose();
  }

  double _scale() {
    var s = 1.0;
    final b = _burst.value;
    if (b > 0 && b < 1) s *= 1 + 0.14 * math.sin(math.pi * b);
    final v = _step.value;
    if (v > 0 && v < 1) {
      s *= _lost
          ? 1 - 0.08 * math.sin(math.pi * v)
          // Нарастающая интенсивность: 0,08 на первом шаге … 0,18 к пятому.
          : JuiceMotion.pop(v, peak: 0.08 + 0.025 * widget.streak.clamp(0, 4));
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final hot = widget.multiplier > 1;
    final mult = formatMultiplier(widget.multiplier);
    final badge = AnimatedContainer(
      duration: _reduced ? Duration.zero : BMotion.hint,
      width: 76,
      height: BShape.minTap,
      decoration: BoxDecoration(color: hot ? c.gold : _pill, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: ShrinkToFit(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mult, style: t.number.copyWith(color: _ink, height: 1.1), maxLines: 1),
            Text(
              l.seriesCount(widget.streak),
              style: t.captionTight.copyWith(color: hot ? _ink : _mutedInk, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: '${l.seriesCount(widget.streak)}, $mult',
      container: true,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_burst, _step]),
        child: badge,
        builder: (context, child) {
          final v = _burst.value;
          final scale = _scale();
          if (scale == 1 && (v == 0 || v == 1)) return child!;
          final scaled = Transform.scale(scale: scale, child: child);
          if (v == 0 || v == 1) return scaled;
          return CustomPaint(foregroundPainter: _BurstPainter(v, c.gold), child: scaled);
        },
      ),
    );
  }
}

/// Лучи, разлетающиеся от бейджа серии.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6
      ..color = color.withValues(alpha: 1 - t);
    final e = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * 2 * math.pi;
      final d = Offset(math.cos(a), math.sin(a));
      final r0 = size.shortestSide * 0.55 + 6 * e;
      final r1 = r0 + 6 + 16 * e;
      canvas.drawLine(center + d * r0, center + d * r1, p);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.color != color;
}

/// Подсказка: лампа, цена «−20», счётчик «1/3».
class HintChip extends StatelessWidget {
  const HintChip({
    super.key,
    required this.state,
    required this.price,
    required this.used,
    required this.limit,
    required this.onTap,
  });

  final HintChipState state;
  final int price;
  final int used;
  final int limit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final l = L10n.of(context);
    final enabled = state == HintChipState.available;
    final forbidden = state == HintChipState.forbidden;
    final reason = switch (state) {
      HintChipState.available => null,
      HintChipState.low => l.hintReasonLow(price),
      HintChipState.used => l.hintUsed,
      HintChipState.limit => l.hintReasonLimit(limit),
      HintChipState.select => l.hintSelectFirst,
      HintChipState.forbidden => l.hintsForbidden,
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: l.hintSemantics(price) + (reason == null ? '' : '. $reason'),
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedOpacity(
          duration: BMotion.hint,
          opacity: enabled ? 1 : 0.6,
          child: Container(
            width: 96,
            height: BShape.minTap,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: _pill, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                // Финал без подсказок: замок вместо лампы.
                BIconView(forbidden ? BIcon.lock : BIcon.bulb, size: 22, color: _ink),
                const SizedBox(width: 6),
                Expanded(
                  child: forbidden
                      // Одной строкой, уменьшаясь целиком — без переноса посреди слова.
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(l.hintsForbidden, style: t.captionTight.copyWith(color: _ink), maxLines: 1),
                        )
                      : ShrinkToFit(
                          alignment: AlignmentDirectional.centerStart,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('−$price', style: t.number.copyWith(color: _ink, fontSize: 15, height: 1.1)),
                              Text('$used/$limit', style: t.captionTight.copyWith(color: _mutedInk, fontSize: 11)),
                            ],
                          ),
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

/// Таймер: белая полоса; последние 5 с — красная.
class TimerStrip extends StatelessWidget {
  const TimerStrip({
    super.key,
    required this.secondsLeft,
    required this.fraction,
    this.note,
    this.noteActive = true,
    this.color,
    this.noteColor,
  });

  /// Цвет полосы: по умолчанию чёрный.
  final Color? color;

  /// Цвет подписи при [noteActive].
  final Color? noteColor;

  final int secondsLeft;

  /// Доля оставшегося времени (полоса).
  final double fraction;

  /// «Быстро +5» / «+5 закрыт» / «20 очков».
  final String? note;
  final bool noteActive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final last5 = secondsLeft <= 5;
    return Semantics(
      label: l.timerSemantics(secondsLeft),
      liveRegion: last5,
      excludeSemantics: true,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: _pill, borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 24,
              child: Row(
                children: [
                  BIconView(BIcon.timer, size: 20, color: last5 ? c.brand : _ink),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 64,
                    // Последние секунды: число «тикает» — короткий толчок на каждую секунду.
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(last5 ? secondsLeft : -1),
                      tween: Tween(begin: last5 && !GameMotionScope.reduced(context) ? 1.22 : 1.0, end: 1.0),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, alignment: Alignment.centerLeft, child: child),
                      child: Text(l.secondsShort(secondsLeft), style: t.number.copyWith(color: last5 ? c.brand : _ink)),
                    ),
                  ),
                  if (note != null)
                    Expanded(
                      child: Text(
                        note!,
                        textAlign: TextAlign.end,
                        style: t.captionTight.copyWith(color: noteActive ? (noteColor ?? c.success) : _mutedInk),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            FillBar(value: fraction, color: last5 ? c.brand : (color ?? _ink), track: const Color(0x1F000000)),
          ],
        ),
      ),
    );
  }
}

/// Подпись под ответами: «Выбери ответ», причина недоступности подсказки, «Повтор · 1/2».
class HintReasonLine extends StatelessWidget {
  const HintReasonLine(this.text, {super.key, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: context.type.caption.copyWith(
      color: strong ? context.colors.ink : context.colors.muted,
      fontWeight: strong ? FontWeight.w600 : null,
    ),
  );
}
