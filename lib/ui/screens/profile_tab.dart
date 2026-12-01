import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/store.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/art.dart';
import '../kit/controls.dart';
import '../kit/form_widgets.dart';
import '../kit/icons.dart';
import '../theme/theme.dart';
import 'welcome_screen.dart' show maxNameLength, validateName;

/// Профиль (кадр 08, «просмотр»): аватар, имя, язык, напоминание о локальном хранении.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final profile = ref.watch(profileProvider);
    final settings = ref.watch(settingsProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
      children: [
        Semantics(header: true, child: Text(l.profileTitle, style: t.heading)),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.white, borderRadius: BorderRadius.circular(32)),
            child: AvatarArt(Avatar.parse(profile?.avatar), size: 72),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          profile?.name ?? '',
          style: t.display,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        Text(
          l.profileMotto,
          style: t.secondary.copyWith(color: c.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        BButton.secondary(label: l.editProfile, onPressed: () => context.push('/profile/edit')),
        const SizedBox(height: 16),
        Text(l.languageLabel, style: t.section),
        const SizedBox(height: 16),
        LanguageToggle(
          locale: settings.locale,
          onChanged: (v) => ref.read(settingsProvider.notifier).update(settings.copyWith(locale: v)),
        ),
        const SizedBox(height: 16),
        BCard(
          color: c.sand,
          borderColor: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BIconView(BIcon.lock, color: c.ink),
              const SizedBox(height: 8),
              Text(l.profileLocal, style: t.body),
            ],
          ),
        ),
      ],
    );
  }
}

/// Редактирование профиля (кадр 08, «редактирование»): имя, аватар, язык; «Сохранить» / «Отмена».
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  late final TextEditingController _name = TextEditingController(text: ref.read(profileProvider)?.name ?? '');
  late Avatar _avatar = Avatar.parse(ref.read(profileProvider)?.avatar);
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (validateName(_name.text, L10n.of(context)) != null) {
      setState(() => _showError = true);
      return;
    }
    await ref.read(profileProvider.notifier).save(Profile(name: _name.text.trim(), avatar: _avatar.name));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final l = L10n.of(context);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, BShape.gutter),
                children: [
                  Row(
                    children: [
                      BackTile(onTap: () => context.pop()),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(header: true, child: Text(l.editProfile, style: t.heading)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  NameField(
                    controller: _name,
                    maxLength: maxNameLength,
                    error: _showError ? validateName(_name.text, l) : null,
                    onChanged: (_) => setState(() => _showError = _showError && validateName(_name.text, l) != null),
                  ),
                  const SizedBox(height: 16),
                  Text(l.avatarTitle, style: t.section),
                  const SizedBox(height: 16),
                  AvatarPicker(selected: _avatar, onChanged: (a) => setState(() => _avatar = a)),
                  const SizedBox(height: 16),
                  Text(l.languageLabel, style: t.section),
                  const SizedBox(height: 16),
                  LanguageToggle(
                    locale: settings.locale,
                    onChanged: (v) => ref.read(settingsProvider.notifier).update(settings.copyWith(locale: v)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BButton(label: l.save, onPressed: _save),
                  const SizedBox(height: 8),
                  BButton.secondary(label: l.cancel, onPressed: () => context.pop()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
