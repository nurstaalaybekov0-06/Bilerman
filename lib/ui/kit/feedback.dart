import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../juice/juice_motion.dart';
import '../../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'controls.dart';
import 'icons.dart';
import 'game_visuals.dart';

/// Состояние плитки ответа (`AnswerOption` / `Quiz/Answer/*`).
enum AnswerState { normal, pressed, correct, wrong, eliminated, disabled }

/// Плитка ответа — кусок войлока со строчкой: кыргызский термин и русский перевод.
/// Ответ «прокрашивает» войлок от точки касания: зелёным — верно, красным — неверно;
/// по верной плитке пробегает золотая строчка, по неверной — дрожь. Убранная
/// подсказкой — бледная и зачёркнутая. Верно/неверно — не только цветом: ✓/✕ и подпись
/// в семантике (ТЗ 4.7).
class AnswerTile extends StatefulWidget {
  const AnswerTile({
    super.key,
    required this.term,
    this.translation,
    required this.state,
    required this.onTap,
    this.compact = false,
    this.simple = false,
    this.number,
    this.accent,
    this.onTapAt,
  });

  /// Центр плитки в глобальных координатах — в момент выбора, перед [onTap]: оттуда
  /// полетят искры и «+N» (слой эффектов).
  final ValueChanged<Offset>? onTapAt;

  final String term;
  final String? translation;
  final AnswerState state;
  final VoidCallback? onTap;
  final bool compact;
  final bool simple;

  /// Порядковый номер (для семантики и тестов); на плитке не рисуется.
  final int? number;
  final Color? accent;

  @override
  State<AnswerTile> createState() => _AnswerTileState();
}

class _AnswerTileState extends State<AnswerTile> with TickerProviderStateMixin {
  late final AnimationController _dye = AnimationController(vsync: this, duration: BMotion.correct);
  late final AnimationController _fx = AnimationController(vsync: this, duration: BMotion.wrong);
  bool _down = false;
  Offset? _touch;
  bool get _reduced => widget.simple || GameMotionScope.reduced(context);

  bool get _dyed => widget.state == AnswerState.correct || widget.state == AnswerState.wrong;

  @override
  void initState() {
    super.initState();
    if (_dyed) _dye.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _fx.value = 1;
      _dye.value = _dyed ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(AnswerTile old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) {
      if (!_dyed) {
        _dye.value = 0;
      } else if (_reduced) {
        _dye.value = 1;
        _fx.value = 1;
      } else {
        _dye.forward(from: 0);
        _fx.forward(from: 0);
      }
    }
    if (widget.state != AnswerState.normal) _down = false;
  }

  @override
  void dispose() {
    _dye.dispose();
    _fx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final s = widget.state;
    final dim = s == AnswerState.eliminated;
    final dyeColor = s == AnswerState.correct ? c.success : c.error;
    final status = switch (s) {
      AnswerState.correct => ' · ${l.correctShort}',
      AnswerState.wrong => ' · ${l.wrongShort}',
      AnswerState.eliminated => ' · ${l.answerRemoved}',
      _ => '',
    };
    final pressed = s == AnswerState.pressed || (_down && !_reduced);
    final height = widget.compact ? 72.0 : 84.0;
    final tile = AnimatedContainer(
      duration: _reduced ? Duration.zero : BMotion.press,
      curve: Curves.easeOutCubic,
      height: height,
      decoration: BoxDecoration(
        color: dim ? c.disabled : (pressed ? c.sand : c.white),
        borderRadius: BorderRadius.circular(BShape.rAnswer),
        border: Border.all(color: s == AnswerState.pressed ? c.ink : c.white, width: 2),
      ),
      child: AnimatedBuilder(
        animation: _dye,
        builder: (context, _) {
          final v = _dyed ? (_reduced ? 1.0 : _dye.value) : 0.0;
          final textOn = ((v - 0.25) / 0.35).clamp(0.0, 1.0);
          final ink = Color.lerp(dim ? c.muted : c.ink, onBrandText, textOn)!;
          final sub = Color.lerp(c.muted, onBrandText.withValues(alpha: 0.85), textOn)!;
          return CustomPaint(
            painter: _DyePainter(progress: v, origin: _touch, color: dyeColor, radius: BShape.rAnswer - 2),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ShrinkToFit(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.term,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.button.copyWith(
                              fontSize: 17,
                              color: ink,
                              decoration: dim ? TextDecoration.lineThrough : null,
                              decorationColor: c.muted,
                            ),
                          ),
                          if (widget.translation != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.translation!,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.caption.copyWith(color: sub, fontSize: 12.5, height: 16 / 12.5),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_dyed)
                    Positioned(
                      top: -2,
                      right: -4,
                      child: Transform.scale(
                        scale: Curves.easeOutBack.transform(((v - 0.35) / 0.65).clamp(0.0, 1.0)),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(color: onBrandText, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: BIconView(
                            s == AnswerState.correct ? BIcon.check : BIcon.cross,
                            size: 14,
                            color: dyeColor,
                            strokeWidth: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
    final enabled = widget.onTap != null && s == AnswerState.normal;
    void choose() {
      final box = context.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        widget.onTapAt?.call(box.localToGlobal(box.size.center(Offset.zero)));
      }
      widget.onTap!();
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: '${widget.term}${widget.translation == null ? '' : ' · ${widget.translation}'}$status',
      onTap: enabled ? choose : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? choose : null,
        onTapDown: enabled
            ? (d) => setState(() {
                _down = true;
                _touch = d.localPosition;
              })
            : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedBuilder(
          animation: _fx,
          builder: (context, child) {
            final v = _fx.value;
            if (_reduced || v == 0 || v == 1) return child!;
            if (s == AnswerState.correct) {
              // «Поп» верного ответа по общей кривой; пик меньше 1,15 — плитки стоят вплотную.
              return Transform.scale(scale: JuiceMotion.pop(v, peak: 0.1), child: child);
            }
            if (s == AnswerState.wrong) {
              // Неверно: затухающая дрожь ±7 dp.
              return Transform.translate(offset: Offset(math.sin(v * math.pi * 6) * 7 * (1 - v), 0), child: child);
            }
            return child!;
          },
          child: AnimatedOpacity(
            duration: _reduced ? Duration.zero : BMotion.hint,
            opacity: s == AnswerState.disabled ? 0.45 : (dim ? 0.6 : 1),
            child: tile,
          ),
        ),
      ),
    );
  }
}

/// Светлый текст на прокрашенном войлоке.
const onBrandText = Color(0xFFFBF3E4);

/// Цвет, растекающийся из точки касания неровным пятном, — как краска по ткани.
class _DyePainter extends CustomPainter {
  _DyePainter({required this.progress, required this.origin, required this.color, required this.radius});

  final double progress;
  final Offset? origin;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final face = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final o = origin ?? face.center;
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((p) => (p - o).distance).reduce(math.max);
    final e = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    canvas.save();
    canvas.clipRRect(face);
    final blot = Path();
    const n = 28;
    for (var i = 0; i <= n; i++) {
      final a = i / n * 2 * math.pi;
      final wobble = 1 + 0.07 * math.sin(a * 5 + 1.3) + 0.04 * math.sin(a * 9 + 0.4);
      final r = far * 1.08 * e * wobble;
      final p = o + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? blot.moveTo(p.dx, p.dy) : blot.lineTo(p.dx, p.dy);
    }
    blot.close();
    canvas.drawPath(blot, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DyePainter old) => old.progress != progress || old.origin != origin || old.color != color;
}

/// Сетка ответов 2×2 с зазором 10; плитки появляются волной.
class AnswerGrid extends StatelessWidget {
  const AnswerGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row * 2 < children.length; row++) ...[
        if (row > 0) const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GameEntrance(
                key: ValueKey(('enter', children[row * 2].key)),
                delay: Duration(milliseconds: 60 * row * 2),
                child: children[row * 2],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: row * 2 + 1 < children.length
                  ? GameEntrance(
                      key: ValueKey(('enter', children[row * 2 + 1].key)),
                      delay: Duration(milliseconds: 60 * (row * 2 + 1)),
                      child: children[row * 2 + 1],
                    )
                  : const SizedBox(),
            ),
          ],
        ),
      ],
    ],
  );
}

enum FeedbackKind { correct, wrong, timeout }

/// Пояснение после ответа: значок и «Верно!/Неверно», верный ответ с переводом,
/// справка, начисление и «Кийинки». Лежит на войлочном листе раунда ([bare]) или
/// отдельной войлочной панелью поверх сцены (игры с перетаскиванием).
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({
    super.key,
    required this.kind,
    required this.answer,
    this.answerTranslation,
    required this.explanation,
    this.gainLine,
    this.gainPositive = true,
    required this.buttonLabel,
    required this.onNext,
    this.title,
    this.expertNote = true,
    this.extra,
    this.prominentAnswer = false,
    this.bare = false,
  });

  /// Ответ крупно — у сборок и загадки по строчкам.
  final bool prominentAnswer;

  final FeedbackKind kind;

  /// Заголовок вместо «Верно!/Неверно/Время вышло» (например, «Табун 1/3»).
  final String? title;

  /// «Верный ответ: Таяке».
  final String answer;
  final String? answerTranslation;
  final String explanation;

  /// «За ответ +15 · скорость +5» / «Серия сброшена».
  final String? gainLine;
  final bool gainPositive;
  final String buttonLabel;
  final VoidCallback onNext;
  final bool expertNote;

  /// Дополнительные строки (сводный лист табуна и блюда).
  final Widget? extra;

  /// Без своей панели — содержимое уже лежит на войлочном листе.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final ok = kind == FeedbackKind.correct;
    final heading =
        title ??
        switch (kind) {
          FeedbackKind.correct => l.correctTitle,
          FeedbackKind.wrong => l.wrongTitle,
          FeedbackKind.timeout => l.timeoutTitle,
        };
    Widget content(BuildContext context) {
      final c = context.colors;
      final t = context.type;
      final accent = ok ? c.success : c.error;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                if (title == null) ...[_VerdictBadge(kind: kind, color: accent), const SizedBox(width: 12)],
                Expanded(
                  child: Text(heading, style: t.heading.copyWith(color: title != null ? c.ink : accent)),
                ),
              ],
            ),
          ),
          if (answer.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(answer, style: prominentAnswer ? t.section : t.button.copyWith(fontSize: 17)),
            if (answerTranslation != null) ...[
              const SizedBox(height: 2),
              Text(answerTranslation!, style: t.secondary.copyWith(color: c.muted)),
            ],
          ],
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: accent, width: 2)),
              ),
              child: Text(explanation, style: t.body.copyWith(fontSize: 15, height: 22 / 15)),
            ),
          ],
          ?extra,
          if (gainLine != null) ...[
            const SizedBox(height: 10),
            Text(gainLine!, style: t.secondaryStrong.copyWith(color: gainPositive ? c.success : c.error)),
          ],
          if (expertNote) ...[const SizedBox(height: 6), Text(l.expertNote, style: t.caption.copyWith(color: c.muted))],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: BButton(label: buttonLabel, onPressed: onNext),
          ),
        ],
      );
    }

    final body = bare
        ? Builder(builder: content)
        : Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).extension<BColors>()!.felt,
              borderRadius: BorderRadius.circular(BShape.rCard),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10))],
            ),
            child: Builder(builder: content),
          );
    return GameEntrance(
      trigger: (kind, answer, title),
      child: SuccessSparkles(active: ok && title == null, child: body),
    );
  }
}

/// Круглый значок вердикта: ✓ рисуется пером, ✕ — двумя штрихами, таймер — для тайм-аута.
class _VerdictBadge extends StatelessWidget {
  const _VerdictBadge({required this.kind, required this.color});

  final FeedbackKind kind;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduced = GameMotionScope.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, v, _) => Transform.scale(
        scale: 0.6 + 0.4 * v,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          alignment: Alignment.center,
          child: BIconView(
            switch (kind) {
              FeedbackKind.correct => BIcon.check,
              FeedbackKind.wrong => BIcon.cross,
              FeedbackKind.timeout => BIcon.timer,
            },
            size: 22,
            color: onBrandText,
            strokeWidth: 2.6,
          ),
        ),
      ),
    );
  }
}

/// Диалог: войлочная панель на затемнении, появляется с лёгким подъёмом.
/// Основное действие — красная кнопка, отмена — вторичная (безопасная).
Future<bool?> showBDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String primary,
  required String secondary,
  BIcon? icon,
  bool largeTitle = false,
  bool secondaryFirst = false,
}) {
  final c = context.colors;
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: secondary,
    barrierColor: c.scrim,
    transitionDuration: BMotion.sheet,
    transitionBuilder: (context, animation, _, child) {
      final e = CurvedAnimation(parent: animation, curve: BMotion.emphasized, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(e), child: child),
      );
    },
    pageBuilder: (context, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Material(
            color: Colors.transparent,
            child: Builder(
              builder: (context) => Container(
                padding: EdgeInsets.all(largeTitle ? 24 : 20),
                decoration: BoxDecoration(
                  color: context.colors.felt,
                  borderRadius: BorderRadius.circular(BShape.rCard),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (icon != null) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: BIconView(icon, size: 32, color: context.colors.brand),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Semantics(
                      header: true,
                      child: Text(title, style: largeTitle ? context.type.heading : context.type.section),
                    ),
                    const SizedBox(height: 10),
                    Text(body, style: context.type.body),
                    SizedBox(height: largeTitle ? 20 : 16),
                    for (final (i, b)
                        in (secondaryFirst
                                ? [
                                    BButton.secondary(label: secondary, onPressed: () => Navigator.pop(context, false)),
                                    BButton(label: primary, onPressed: () => Navigator.pop(context, true)),
                                  ]
                                : [
                                    BButton(label: primary, onPressed: () => Navigator.pop(context, true)),
                                    BButton.secondary(label: secondary, onPressed: () => Navigator.pop(context, false)),
                                  ])
                            .indexed) ...[if (i > 0) const SizedBox(height: 10), b],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Короткое уведомление: чёрная плашка, 2 с, внизу над safe area.
void showBToast(BuildContext context, String message, {BIcon? icon}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: BMotion.toastHold,
        content: Row(
          children: [
            if (icon != null) ...[BIconView(icon, color: const Color(0xFFFFFFFF)), const SizedBox(width: 12)],
            Expanded(
              child: Text(message, style: context.type.body.copyWith(color: const Color(0xFFFFFFFF))),
            ),
          ],
        ),
      ),
    );
}
