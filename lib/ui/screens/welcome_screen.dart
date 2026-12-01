import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/store.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../kit/art.dart';
import '../kit/controls.dart';
import '../kit/form_widgets.dart';
import '../kit/game_visuals.dart';
import '../kit/tunduk.dart';
import '../theme/theme.dart';

/// Имя профиля: 1–24 символа после удаления пробелов по краям (D22).
const maxNameLength = 24;

String? validateName(String raw, L10n l) => raw.trim().isEmpty ? l.nameError : null;

/// Создание профиля (кадр 02): имя, аватар, язык. Без регистрации — всё на устройстве (ТЗ 4.2).
/// Пустое поле — кнопка неактивна; одни пробелы — ошибка под полем (состояние «error»).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _name = TextEditingController();
  Avatar _avatar = Avatar.horse;
  bool _showError = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final l = L10n.of(context);
    if (_saving) return;
    if (validateName(_name.text, l) != null) {
      setState(() => _showError = true);
      return;
    }
    setState(() => _saving = true);
    await ref.read(profileProvider.notifier).save(Profile(name: _name.text.trim(), avatar: _avatar.name));
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(BShape.gutter, 12, BShape.gutter, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const Align(alignment: Alignment.centerLeft, child: TundukIntro(size: 64)),
                    const SizedBox(height: 20),
                    GameEntrance(
                      delay: const Duration(milliseconds: 300),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(header: true, child: Text(l.welcomeTitle, style: t.hero)),
                          const SizedBox(height: 8),
                          Text(l.welcomeSubtitle, style: t.body.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    NameField(
                      controller: _name,
                      error: _showError ? validateName(_name.text, l) : null,
                      maxLength: maxNameLength,
                      onChanged: (_) => setState(() => _showError = _showError && validateName(_name.text, l) != null),
                    ),
                    const SizedBox(height: 16),
                    Text(l.avatarLabel, style: t.button),
                    const SizedBox(height: 12),
                    AvatarPicker(selected: _avatar, onChanged: (a) => setState(() => _avatar = a)),
                    const SizedBox(height: 16),
                    Text(l.languageLabel, style: t.button),
                    const SizedBox(height: 12),
                    LanguageToggle(
                      locale: settings.locale,
                      onChanged: (v) => ref.read(settingsProvider.notifier).update(settings.copyWith(locale: v)),
                    ),
                    const SizedBox(height: 16),
                    Text(l.welcomeNote, style: t.caption.copyWith(color: c.muted)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(BShape.gutter, 0, BShape.gutter, BShape.gutter),
              child: SizedBox(
                width: double.infinity,
                child: BButton(label: l.start, onPressed: _name.text.isEmpty || _saving ? null : _start),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
