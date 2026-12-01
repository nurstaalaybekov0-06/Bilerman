import 'package:flutter/material.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../juice/juice_layer.dart';
import '../../juice/juice_sounds.dart';
import '../../juice/juice_motion.dart';
import '../../state/app_state.dart';

import '../../l10n/app_localizations.dart';
import '../../ui/kit/feedback.dart';
import '../../ui/kit/icons.dart';
import '../../ui/kit/game_visuals.dart';
import '../../ui/theme/theme.dart';

/// Каркас раунда с перетаскиванием (кадры 19–28, 31–37): шапка с HUD сверху, игровое поле
/// без прокрутки, карточка пояснения снизу. Логика — в контроллере игры.
class DragRoundScaffold extends ConsumerWidget {
  const DragRoundScaffold({
    super.key,
    required this.header,
    required this.body,
    required this.onExit,
    this.game = GameId.jylkychy,
    this.simple = false,
  });

  final Widget header;
  final Widget body;
  final VoidCallback onExit;
  final GameId game;
  final bool simple;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(settingsProvider.select((s) => s.haptics));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onExit();
      },
      child: Scaffold(
        // Слой эффектов Flame — поверх всего экрана: «+N» летит от поля к балансу в шапке.
        body: JuiceLayer(
          reduced: simple,
          haptics: haptics,
          onCue: juiceSounds(ref),
          child: GameBackdrop(
            game: game,
            simple: simple,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(BShape.gutter, 8, BShape.gutter, 0), child: header),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(BShape.gutter, 8, BShape.gutter, BShape.gutter),
                      child: RoundBodySwitcher(child: body),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Смена поля раунда (игра → пояснение → следующее задание) без рывка: новое содержимое
/// проявляется с небольшим подъёмом. Прежнее убирается сразу — два поля с одними и теми же
/// целями одновременно в дереве не живут. Содержимое различается по ключу виджета.
class RoundBodySwitcher extends StatelessWidget {
  const RoundBodySwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: GameMotionScope.reduced(context) ? Duration.zero : JuiceMotion.swap,
    switchInCurve: Curves.easeOutCubic,
    layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Строка-подсказка под полем (`horseInstruction`, `tableInstruction`): 16/24 жирным, muted.
class InstructionLine extends StatelessWidget {
  const InstructionLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xF2FFFFFF), borderRadius: BorderRadius.circular(BShape.rChip)),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: context.type.secondaryStrong.copyWith(color: const Color(0xFF000000)),
      ),
    ),
  );
}

/// Строка сводного листа (Табун, блюдо): ✓/✕, термин, перевод, очки и короткая справка.
class SummaryRow {
  const SummaryRow({required this.correct, required this.term, this.translation, required this.gain, this.note});

  final bool correct;
  final String term;
  final String? translation;
  final int gain;
  final String? note;
}

/// Сводный лист после табуна / блюда (`Horse/Summary`, `DishSummary`, D11).
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.title,
    required this.rows,
    required this.buttonLabel,
    required this.onNext,
    this.status,
  });

  final String title;
  final List<SummaryRow> rows;

  /// «Идеально · +20 · Уважение 100».
  final String? status;
  final String buttonLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return FeedbackCard(
      kind: FeedbackKind.correct,
      title: title,
      answer: '',
      explanation: '',
      buttonLabel: buttonLabel,
      onNext: onNext,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in rows) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                BIconView(r.correct ? BIcon.check : BIcon.cross, size: 16, color: r.correct ? c.success : c.error),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(r.term, style: t.secondaryStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (r.translation != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      r.translation!,
                      style: t.captionTight.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                Text('+${r.gain}', style: t.captionTight.copyWith(color: r.correct ? c.success : c.muted)),
              ],
            ),
            if (r.note != null) Text(r.note!, style: t.captionTight),
          ],
          if (status != null) ...[
            const SizedBox(height: 8),
            Text(status!, style: t.captionTight.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }
}

/// Диалог выхода из раунда (`Quiz/ExitDialog`): «Продолжить» — основное, «Выйти» — вторичное.
/// Таймер не останавливается (D13, D44). true — выйти.
Future<bool> confirmExitRound(BuildContext context) async {
  final l = L10n.of(context);
  final stay = await showBDialog(
    context,
    title: l.exitRoundTitle,
    body: l.exitRoundBody,
    primary: l.stay,
    secondary: l.exitRound,
  );
  return stay == false;
}

/// Для тестов: экран раунда отдаёт контроллер и счётчик своих перестроек (перерисовка
/// во время перетаскивания, ТЗ 4.9).
abstract interface class RoundDebug {
  Object? get debugController;
  int get debugBuilds;
}
