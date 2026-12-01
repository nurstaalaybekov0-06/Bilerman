import 'dart:math' as math;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../l10n/app_localizations.dart';
import '../ui/kit/game_visuals.dart';
import '../ui/kit/horse_art.dart';
import '../ui/kit/hud.dart';
import '../ui/kit/icons.dart';
import '../ui/kit/art.dart';
import '../ui/theme/theme.dart';

/// «Малчы»: животное стоит прямо в кадре луга — с тенью у копыт и табличкой
/// «вид · возраст» на стекле. [small] — после ответа и на 360×640 — мельче.
class AnimalCard extends StatelessWidget {
  const AnimalCard({super.key, required this.speciesId, required this.title, required this.age, this.small = false});

  final String speciesId;

  /// «Жылкы · лошадь».
  final String title;

  /// «2 жашта · 2 года».
  final String age;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final w = small ? 170.0 : 300.0;
    final h = small ? 112.0 : 210.0;
    return Semantics(
      label: '$title, $age',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  bottom: h * 0.02,
                  child: GroundShadow(width: w * 0.72),
                ),
                _AnimalArt(speciesId: speciesId, width: w, height: h, trigger: age),
              ],
            ),
          ),
          SizedBox(height: small ? 6 : 10),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: small ? 5 : 8),
            decoration: BoxDecoration(color: const Color(0xF2FFFFFF), borderRadius: BorderRadius.circular(18)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: t.section.copyWith(color: const Color(0xFF000000), fontSize: small ? 16 : 18),
                  textAlign: TextAlign.center,
                ),
                Text(
                  age,
                  style: t.secondary.copyWith(color: c.game(GameId.malchy)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Мягкая тень предмета на земле — «приземляет» вырезанный спрайт в фото.
class GroundShadow extends StatelessWidget {
  const GroundShadow({super.key, required this.width, this.opacity = 0.55});

  final double width;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: width,
      height: width * 0.16,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.elliptical(width / 2, width * 0.08)),
        gradient: RadialGradient(colors: [Color.fromRGBO(10, 8, 4, opacity), const Color(0x000A0804)]),
      ),
    ),
  );
}

/// Realistic livestock sprites with a finite greeting when a question or growth
/// stage changes. A tap repeats the gesture; reduced motion stays still.
class _AnimalArt extends StatefulWidget {
  const _AnimalArt({
    required this.speciesId,
    required this.width,
    required this.height,
    this.trigger,
    this.animate = true,
  });

  final String speciesId;
  final double width;
  final double height;
  final Object? trigger;
  final bool animate;

  @override
  State<_AnimalArt> createState() => _AnimalArtState();
}

class _AnimalArtState extends State<_AnimalArt> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );
  bool _initialized = false;

  void _greet() {
    if (!widget.animate || GameMotionScope.reduced(context)) {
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
      _greet();
    } else if (!widget.animate || GameMotionScope.reduced(context)) {
      _motion.value = 1;
    }
  }

  @override
  void didUpdateWidget(_AnimalArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speciesId != widget.speciesId || oldWidget.trigger != widget.trigger) _greet();
    if (!widget.animate) _motion.value = 1;
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.speciesId == 'jylky') {
      return HorseArt(
        key: ValueKey(widget.trigger),
        coat: 'toru',
        width: widget.width,
        height: widget.height,
        animate: widget.animate,
      );
    }
    return GestureDetector(
      onTap: _greet,
      excludeFromSemantics: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _motion,
          // Между приветствиями животное дышит — стоит живое, а не картинкой.
          child: IdleBreath(
            seed: widget.speciesId.hashCode & 0x3f,
            child: ArtImage(ArtPaths.animal(widget.speciesId), width: widget.width, height: widget.height),
          ),
          // Животное входит в кадр шагом: подходит справа, покачиваясь на каждом шаге,
          // и останавливается; повторное касание — короткий кивок на месте.
          builder: (context, child) {
            final v = _motion.value;
            final walk = Curves.easeOutCubic.transform((v / 0.75).clamp(0.0, 1.0));
            final steps = (1 - walk) * math.sin(v * math.pi * 10).abs() * 5;
            return Transform.translate(
              offset: Offset((1 - walk) * 70, -steps - math.sin(v * math.pi) * 2),
              child: Opacity(opacity: (v * 4).clamp(0.0, 1.0), child: child),
            );
          },
        ),
      ),
    );
  }
}

/// «Чечен»: пословица или загадка на войлочном «свитке» — курсив сказителя, золотые
/// кавычки-ою. После ответа пропуск «…» заполняется верным словом.
class ProverbCard extends StatelessWidget {
  const ProverbCard({
    super.key,
    required this.text,
    required this.translation,
    this.answer,
    this.revealed = false,
    this.compact = false,
  });

  /// Пословица с пропуском `___` или строки загадки.
  final String text;
  final String? translation;
  final String? answer;
  final bool revealed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('___');
    // Варианты — с заглавной («Ырыс»); внутри строки ответ вставляется со строчной.
    final fill = answer == null || answer!.isEmpty || parts.first.trim().isEmpty
        ? answer
        : answer!.substring(0, 1).toLowerCase() + answer!.substring(1);
    return Builder(
      builder: (context) {
        final c = context.colors;
        final t = context.type;
        final style = t.proverb.copyWith(fontSize: compact ? 19 : 25, height: compact ? 26 / 19 : 34 / 25);
        return AnimatedContainer(
          duration: GameMotionScope.reduced(context) ? Duration.zero : BMotion.sheet,
          padding: EdgeInsets.fromLTRB(22, compact ? 12 : 18, 22, compact ? 14 : 22),
          decoration: BoxDecoration(
            color: c.felt,
            borderRadius: BorderRadius.circular(BShape.rCard),
            border: Border.all(color: revealed ? c.success : c.felt, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                _QuoteOrnament(size: compact ? 22 : 30),
                SizedBox(height: compact ? 6 : 10),
                Semantics(
                  liveRegion: revealed,
                  child: InkReveal(
                    trigger: text,
                    child: Text.rich(
                      TextSpan(
                        style: style,
                        children: [
                          TextSpan(text: parts.first),
                          if (parts.length > 1) ...[
                            revealed && fill != null
                                ? TextSpan(
                                    text: fill,
                                    style: style.copyWith(
                                      color: c.success,
                                      fontStyle: FontStyle.normal,
                                      fontWeight: FontWeight.w800,
                                      decoration: TextDecoration.underline,
                                      decorationColor: c.success.withValues(alpha: 0.35),
                                      decorationThickness: 2,
                                    ),
                                  )
                                : TextSpan(
                                    text: '  …  ',
                                    style: style.copyWith(
                                      color: c.brand,
                                      decoration: TextDecoration.underline,
                                      decorationColor: c.brand,
                                      decorationThickness: 2.5,
                                    ),
                                  ),
                            TextSpan(text: parts.sublist(1).join('…')),
                          ],
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                if (translation != null && translation!.isNotEmpty && !revealed) ...[
                  SizedBox(height: compact ? 8 : 12),
                  Text(
                    translation!,
                    style: (compact ? t.secondary : t.body).copyWith(color: c.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Текст «пишется»: проявляется слева направо мягкой кромкой, как чернила на бумаге.
class InkReveal extends StatefulWidget {
  const InkReveal({super.key, required this.child, this.trigger});

  final Widget child;
  final Object? trigger;

  @override
  State<InkReveal> createState() => _InkRevealState();
}

class _InkRevealState extends State<InkReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _started = false;

  void _play() {
    if (GameMotionScope.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    } else if (GameMotionScope.reduced(context)) {
      _c.value = 1;
    }
  }

  @override
  void didUpdateWidget(InkReveal old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _play();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final v = Curves.easeInOutCubic.transform(_c.value);
      if (v >= 1) return child!;
      return ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          colors: const [Color(0xFF000000), Color(0x00000000)],
          stops: [(v * 1.25 - 0.25).clamp(0.0, 1.0), (v * 1.25).clamp(0.0, 1.0)],
        ).createShader(rect),
        child: child,
      );
    },
  );
}

/// Кавычки-рога (мотив «кочкор мүйүз») над текстом сказителя.
class _QuoteOrnament extends StatelessWidget {
  const _QuoteOrnament({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 28, height: 1.2, color: c.border),
          const SizedBox(width: 10),
          Transform.rotate(
            angle: 0.785398,
            child: Container(width: size * 0.32, height: size * 0.32, color: c.brand),
          ),
          const SizedBox(width: 10),
          Container(width: 28, height: 1.2, color: c.border),
        ],
      ),
    );
  }
}

/// Переключатель подрежима «Чечен» в раунде (`Quiz/Mode`): Макал / Табышмак.
/// Сменить можно до первого ответа и подсказки — отсчёт времени сохраняется (D13, D32).
class ChechenModeToggle extends StatelessWidget {
  const ChechenModeToggle({super.key, required this.mode, required this.onChanged});

  final ChechenMode mode;

  /// null — переключать уже нельзя (раунд начался).
  final ValueChanged<ChechenMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget item(ChechenMode m, String term, String ru) {
      final t = context.type;
      final active = m == mode;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          enabled: onChanged != null,
          label: '$term · $ru',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: active || onChanged == null ? null : () => onChanged!(m),
            child: AnimatedContainer(
              duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 220),
              height: 48,
              decoration: BoxDecoration(
                color: active ? const Color(0xFF000000) : const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Opacity(
                opacity: onChanged == null && !active ? 0.55 : 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      term,
                      style: t.button.copyWith(
                        height: 20 / 16,
                        color: active ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
                      ),
                    ),
                    Text(
                      ru,
                      style: t.captionTight.copyWith(color: active ? const Color(0xB3FFFFFF) : const Color(0xFF6E6B65)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        item(ChechenMode.makal, l.modeMakal, l.modeMakalRu),
        const SizedBox(width: 8),
        item(ChechenMode.tabyshmak, l.modeTabyshmak, l.modeTabyshmakRu),
      ],
    );
  }
}

/// Таймер «Чечен» с тикером: перестраивается раз в 100 мс и только пока идёт (ТЗ 4.9).
/// [note] — подпись справа: «Быстро +5 / +5 закрыт» или очки загадки по строчкам.
class QuizTimer extends StatefulWidget {
  const QuizTimer({
    super.key,
    required this.timer,
    required this.onExpired,
    required this.note,
    this.color,
    this.noteColor,
  });

  final RoundTimer timer;
  final VoidCallback onExpired;
  final (String, bool)? Function(Duration elapsed) note;

  /// Полоса и подпись: по умолчанию — «Чечен»; табун — цвет «Жылкычы» и тёмная подпись.
  final Color? color;
  final Color? noteColor;

  @override
  State<QuizTimer> createState() => _QuizTimerState();
}

class _QuizTimerState extends State<QuizTimer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  int _shown = -1;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(QuizTimer old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.timer.isRunning && !_ticker.isActive) _ticker.start();
    if (!widget.timer.isRunning && _ticker.isActive) _ticker.stop();
  }

  void _tick(Duration _) {
    final t = widget.timer;
    if (t.expired && t.isRunning && !_fired) {
      _fired = true;
      widget.onExpired();
    }
    if (!t.expired) _fired = false;
    final tenth = t.elapsed.inMilliseconds ~/ 100;
    if (tenth != _shown) setState(() => _shown = tenth);
    if (!t.isRunning) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.timer;
    final secs = (t.remaining.inMilliseconds / 1000).ceil();
    final note = widget.note(t.elapsed);
    return RepaintBoundary(
      child: TimerStrip(
        secondsLeft: secs,
        fraction: t.remaining.inMilliseconds / t.limit.inMilliseconds,
        note: note?.$1,
        noteActive: note?.$2 ?? false,
        color: widget.color,
        noteColor: widget.noteColor,
      ),
    );
  }
}

/// «Вырасти животное» (кадр 32): животное растёт со стадией (рост 350 мс), подпись возраста,
/// полоска стадий цвета игры.
class GrowCard extends StatelessWidget {
  const GrowCard({
    super.key,
    required this.speciesId,
    required this.age,
    required this.stage,
    required this.stages,
    this.simple = false,
    this.compact = false,
  });

  final String speciesId;
  final String age;
  final int stage;
  final int stages;
  final bool simple;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    // Масштаб от ½ до полного размера: форма общая, растёт только размер (D31).
    final k = stages <= 1 ? 1.0 : 0.5 + 0.5 * stage / (stages - 1);
    final full = compact ? 120.0 : 168.0;
    return Semantics(
      label: age,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: compact ? 150 : 200,
            width: full * 1.4,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Тень растёт вместе с животным.
                TweenAnimationBuilder<double>(
                  tween: Tween(end: k),
                  duration: simple || GameMotionScope.reduced(context) ? Duration.zero : BMotion.grow,
                  curve: BMotion.out,
                  builder: (context, v, _) => GroundShadow(width: full * 0.9 * v),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: k),
                  duration: simple || GameMotionScope.reduced(context) ? Duration.zero : BMotion.grow,
                  curve: Curves.easeOutBack,
                  child: SizedBox(
                    key: ValueKey('growing-animal-$speciesId'),
                    width: full,
                    height: full * .8,
                    child: _AnimalArt(
                      speciesId: speciesId,
                      width: full,
                      height: full * .8,
                      trigger: stage,
                      animate: !simple,
                    ),
                  ),
                  builder: (context, v, child) =>
                      Transform.scale(scale: v, alignment: Alignment.bottomCenter, child: child),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            decoration: BoxDecoration(color: const Color(0xF2FFFFFF), borderRadius: BorderRadius.circular(14)),
            child: Text(
              age,
              style: t.button.copyWith(color: const Color(0xFF000000)),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 220,
            child: Row(
              children: [
                for (var i = 0; i < stages; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: AnimatedContainer(
                      duration: simple || GameMotionScope.reduced(context) ? Duration.zero : BMotion.grow,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= stage ? const Color(0xFFFFFFFF) : const Color(0x59FFFFFF),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Загадка по строчкам» (кадр 35): шкала наград 20 / 15 / 10 и строки — открытые и «позже».
/// Свой тикер: перестройка только при открытии новой строки (ТЗ 4.9).
class RiddleLinesView extends StatefulWidget {
  const RiddleLinesView({
    super.key,
    required this.lines,
    required this.timer,
    required this.revealed,
    required this.rewards,
  });

  final List<String> lines;
  final RoundTimer timer;
  final bool revealed;

  /// Очки за отгадку по числу открытых строк: [20, 15, 10].
  final List<int> rewards;

  @override
  State<RiddleLinesView> createState() => _RiddleLinesViewState();
}

class _RiddleLinesViewState extends State<RiddleLinesView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late int _shown = _compute();

  int _compute() => widget.revealed
      ? widget.lines.length
      : riddleLinesShown(elapsed: widget.timer.elapsed, limit: widget.timer.limit, lines: widget.lines.length);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RiddleLinesView old) {
    super.didUpdateWidget(old);
    _shown = _compute();
    _sync();
  }

  void _sync() {
    final run = widget.timer.isRunning && !widget.revealed && _shown < widget.lines.length;
    if (run && !_ticker.isActive) _ticker.start();
    if (!run && _ticker.isActive) _ticker.stop();
  }

  void _tick(Duration _) {
    final n = _compute();
    if (n != _shown) setState(() => _shown = n);
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < widget.rewards.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: AnimatedContainer(
                  duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 280),
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: i == _shown - 1 ? const Color(0xFF000000) : const Color(0xE6FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${widget.rewards[i]}',
                        style: t.button.copyWith(
                          color: i == _shown - 1 ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
                        ),
                      ),
                      Text(
                        l.riddleLineN(i + 1),
                        style: t.captionTight.copyWith(
                          color: i == _shown - 1 ? const Color(0xB3FFFFFF) : const Color(0xFF6E6B65),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.lines.length; i++) ...[
          if (i > 0) const SizedBox(height: 4),
          AnimatedContainer(
            key: ValueKey(i < _shown ? 'riddle-line-$i' : 'riddle-hidden-$i'),
            duration: GameMotionScope.reduced(context) ? Duration.zero : const Duration(milliseconds: 320),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: i < _shown ? c.felt : const Color(0x59FFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkReveal(
              trigger: i < _shown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: i < _shown ? c.white : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: i < _shown
                            ? Text(
                                '${i + 1}',
                                style: t.captionTight.copyWith(color: c.brand, fontWeight: FontWeight.w700),
                              )
                            : const BIconView(BIcon.lock, size: 14, color: Color(0xFFFFFFFF)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      i < _shown ? widget.lines[i] : l.riddleLineLater(i + 1),
                      style: i < _shown
                          ? t.proverb.copyWith(fontSize: 19, height: 26 / 19)
                          : t.body.copyWith(color: const Color(0xFFFFFFFF)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
