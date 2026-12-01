import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/home_widgets.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';
import '../glossary.dart';

/// Подпись записи списка ошибок: термин и «перевод · игра» (кадр 14).
class MistakeLabel {
  const MistakeLabel(this.term, this.subtitle);

  final String term;
  final String subtitle;
}

/// Задание по ключу ошибки. Ключи производных режимов — id задания с суффиксом
/// (`-find`, `-build`), у сборок дерева и шкалы — свой префикс (`build-`, `scale-`).
TaskRecord? taskForMistake(ContentBundle content, MistakeEntry m) {
  final tasks = content.games[m.game]?.tasks ?? const <TaskRecord>[];
  final base = m.questionId.replaceAll(RegExp(r'-(find|build)$'), '');
  for (final t in tasks) {
    if (t.id == base) return t;
  }
  return null;
}

MistakeLabel describeMistake(ContentBundle content, MistakeEntry m, L10n l, String lang) {
  final game = m.game.title(l);
  final t = taskForMistake(content, m);
  switch (t) {
    case OptionQuestion():
      final term = t.correctLabel;
      final hint = m.game == GameId.chechen ? t.prompt.ky : translationOf(content, term, lang);
      return MistakeLabel(term, hint == null ? game : '$hint · $game');
    case HorseTask():
      final coat = content.horseColors[t.horseColor];
      return MistakeLabel(coat?.name.ky ?? t.horseColor, coat == null ? game : '${coat.name.ru} · $game');
    case DastorkonTask():
      final names = [for (final u in t.ustukans) content.ustukans[u]?.name.ky ?? u];
      return MistakeLabel(names.join(' · '), game);
    default:
      return MistakeLabel(game, l.levelN(m.level));
  }
}

/// Ошибки и повторение (кадр 14): список, «убрано после 2/2», пустое состояние.
/// [removed] — термины, ушедшие из списка в последнем раунде (баннер «убран из списка»).
class MistakesScreen extends ConsumerStatefulWidget {
  const MistakesScreen({super.key, this.removed = const []});

  final List<String> removed;

  @override
  ConsumerState<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends ConsumerState<MistakesScreen> {
  late final Future<List<MistakeEntry>> _load = ref.read(storeProvider).loadMistakes();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final content = ref.watch(contentProvider);
    final config = ref.watch(configProvider);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<MistakeEntry>>(
          future: _load,
          builder: (context, snap) {
            final all = [...?snap.data]
              ..sort((a, b) {
                final byCount = b.mistakesCount.compareTo(a.mistakesCount);
                return byCount != 0 ? byCount : a.lastAnswerAt.compareTo(b.lastAnswerAt);
              });
            final first = all.firstOrNull;
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                    children: [
                      ScreenHeader(title: l.mistakesScreenTitle, onBack: () => context.pop()),
                      const SizedBox(height: 16),
                      Text(l.mistakesIntro, style: t.body.copyWith(color: c.muted)),
                      for (final term in widget.removed) ...[
                        const SizedBox(height: 16),
                        BCard(
                          radius: 16,
                          color: c.successSoft,
                          borderColor: Colors.transparent,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  BIconView(BIcon.check, size: 20, color: c.success),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(l.mistakeRemoved(term), style: t.button.copyWith(color: c.success)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l.mistakeRemovedNote(config.mistakesRemoveAfterCorrectStreak),
                                style: t.caption.copyWith(color: c.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (snap.hasData && all.isEmpty && widget.removed.isEmpty) ...[
                        const SizedBox(height: 16),
                        BCard(
                          radius: BShape.rCard,
                          color: c.successSoft,
                          borderColor: Colors.transparent,
                          child: Column(
                            children: [
                              BIconView(BIcon.check, size: 40, color: c.success),
                              const SizedBox(height: 16),
                              Text(l.mistakesEmptyTitle, style: t.heading, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              Text(
                                l.mistakesEmptyBody,
                                style: t.body.copyWith(color: c.muted),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                      for (final m in all) ...[
                        const SizedBox(height: 16),
                        _MistakeCard(
                          label: describeMistake(content, m, l, lang),
                          streak: m.correctStreak,
                          need: config.mistakesRemoveAfterCorrectStreak,
                          onTap: () => context.push('/game/${m.game.id}/play/${m.level}'),
                        ),
                      ],
                      if (all.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(l.mistakesFooter(config.mistakesMaxPerRound), style: t.caption.copyWith(color: c.muted)),
                        const SizedBox(height: 16),
                        Text(l.expertNoteSentence, style: t.caption.copyWith(color: c.muted)),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
                  child: SizedBox(
                    width: double.infinity,
                    child: first == null
                        ? BButton(label: l.toGames, onPressed: () => context.go('/home'))
                        : BButton(
                            label: l.startReview,
                            onPressed: () => context.push('/game/${first.game.id}/play/${first.level}'),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.label, required this.streak, required this.need, required this.onTap});

  final MistakeLabel label;
  final int streak;
  final int need;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return BCard(
      onTap: onTap,
      semanticLabel: '${label.term}. ${label.subtitle}. ${l.repeatChip} $streak/$need',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: c.skySoft, borderRadius: BorderRadius.circular(BShape.rChip)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BIconView(BIcon.repeat, size: 16, color: c.game(GameId.chechen)),
                      const SizedBox(width: 4),
                      Text(l.repeatChip, style: t.caption.copyWith(color: c.game(GameId.chechen))),
                    ],
                  ),
                ),
                const Spacer(),
                Text('$streak/$need', style: t.caption.copyWith(color: c.muted)),
              ],
            ),
            const SizedBox(height: 8),
            Text(label.term, style: t.section),
            const SizedBox(height: 8),
            Text(label.subtitle, style: t.secondary.copyWith(color: c.muted)),
          ],
        ),
      ),
    );
  }
}
