import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/controls.dart';
import '../kit/feedback.dart';
import '../kit/form_widgets.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';

/// Настройки (кадр 09): звук, вибрация, язык, упрощённая графика, сброс прогресса с подтверждением.
/// Сброс обнуляет уровни, юрту, ошибки и баланс; имя, аватар и настройки остаются (D15).
class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final settings = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
      children: [
        Semantics(header: true, child: Text(l.settingsTitle, style: t.heading)),
        const SizedBox(height: 16),
        SwitchRow(
          label: l.soundTitle,
          value: settings.sound,
          onChanged: (v) => n.update(settings.copyWith(sound: v)),
        ),
        const SizedBox(height: 16),
        SwitchRow(
          label: l.hapticsTitle,
          value: settings.haptics,
          onChanged: (v) => n.update(settings.copyWith(haptics: v)),
        ),
        const SizedBox(height: 16),
        Text(l.languageLabel, style: t.section),
        const SizedBox(height: 16),
        LanguageToggle(
          locale: settings.locale,
          onChanged: (v) => n.update(settings.copyWith(locale: v)),
        ),
        const SizedBox(height: 16),
        SwitchRow(
          label: l.simpleGraphicsTitle,
          value: settings.simpleGraphics,
          onChanged: (v) => n.update(settings.copyWith(simpleGraphics: v)),
        ),
        const SizedBox(height: 16),
        Text(l.simpleGraphicsSubtitle, style: t.caption.copyWith(color: c.muted)),
        const SizedBox(height: 24),
        BButton.ghost(label: l.resetTitle, icon: BIcon.repeat, onPressed: () => confirmReset(context, ref)),
        const SizedBox(height: 16),
        Text(l.resetSubtitle, style: t.caption.copyWith(color: c.muted)),
      ],
    );
  }
}

/// Диалог сброса (кадр 09 «диалог сброса»): отмена — безопасное первое действие.
Future<void> confirmReset(BuildContext context, WidgetRef ref) async {
  final l = L10n.of(context);
  final ok = await showBDialog(
    context,
    title: l.resetConfirmTitle,
    body: l.resetConfirmBody,
    primary: l.resetConfirm,
    secondary: l.cancel,
    icon: BIcon.repeat,
    largeTitle: true,
    secondaryFirst: true,
  );
  if (ok != true) return;
  await resetProgress(ref);
  if (context.mounted) showBToast(context, l.resetDone, icon: BIcon.check);
}
