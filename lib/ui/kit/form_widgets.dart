import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'art.dart';
import 'icons.dart';

/// Поле имени (`NameField`, 358×64): белое, рамка border; ошибка — рамка 2 dp error,
/// фон errorSoft, под полем ✕ и текст (кадр 02 «ошибка»).
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    required this.error,
    required this.onChanged,
    this.maxLength = 24,
  });

  final TextEditingController controller;

  /// Текст ошибки или null.
  final String? error;
  final ValueChanged<String> onChanged;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final invalid = error != null;
    OutlineInputBorder border(Color color, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: w),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.nameLabel, style: t.secondary.copyWith(color: c.muted)),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('name-field'),
          controller: controller,
          onChanged: onChanged,
          style: t.body,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          decoration: InputDecoration(
            hintText: l.nameLabel,
            hintStyle: t.body.copyWith(color: c.muted),
            filled: true,
            fillColor: invalid ? c.errorSoft : c.white,
            contentPadding: const EdgeInsets.all(20),
            enabledBorder: border(invalid ? c.error : c.border, invalid ? 2 : 1),
            focusedBorder: border(invalid ? c.error : c.sky, 2),
            border: border(c.border, 1),
          ),
        ),
        if (invalid) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                BIconView(BIcon.cross, size: 16, color: c.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(error!, style: t.caption.copyWith(color: c.error)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Выбор аватара (`AvatarPicker`): пять плиток 64 dp; выбранная — skySoft и рамка sky 2 dp.
class AvatarPicker extends StatelessWidget {
  const AvatarPicker({super.key, required this.selected, required this.onChanged});

  final Avatar selected;
  final ValueChanged<Avatar> onChanged;

  static String label(Avatar a, L10n l) => switch (a) {
    Avatar.horse => l.avatarHorse,
    Avatar.sheep => l.avatarSheep,
    Avatar.yurt => l.avatarYurt,
    Avatar.bowl => l.avatarBowl,
    Avatar.star => l.avatarStar,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L10n.of(context);
    return Row(
      children: [
        for (final a in Avatar.values) ...[
          if (a != Avatar.values.first) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: a == selected,
              label: label(a, l),
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('avatar-${a.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(a),
                child: Container(
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: a == selected ? c.skySoft : c.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: a == selected ? c.sky : c.border, width: a == selected ? 2 : 1),
                  ),
                  child: AvatarArt(a),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Язык (`Language`): две кнопки 56 dp; выбранная — brand с белым текстом, другая — sand.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, required this.locale, required this.onChanged});

  final String locale;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      children: [
        Expanded(
          child: _LangButton(label: l.langKy, selected: locale == 'ky', onTap: () => onChanged('ky')),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _LangButton(label: l.langRu, selected: locale == 'ru', onTap: () => onChanged('ru')),
        ),
      ],
    );
  }
}

class _LangButton extends StatelessWidget {
  const _LangButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.brand : c.sand,
            borderRadius: BorderRadius.circular(16),
            border: selected ? null : Border.all(color: c.border),
          ),
          child: Text(label, style: context.type.button.copyWith(color: selected ? c.white : c.ink)),
        ),
      ),
    );
  }
}

/// Строка настройки с переключателем (`Switch`, 358×72): включено — sky, выключено — disabled.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: c.white,
            borderRadius: BorderRadius.circular(BShape.rGameCard),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.type.body)),
              const SizedBox(width: 16),
              _Toggle(value: value),
            ],
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: BMotion.press,
      width: 52,
      height: 32,
      decoration: BoxDecoration(
        color: value ? c.sky : c.disabled,
        borderRadius: BorderRadius.circular(BShape.rChip),
        border: Border.all(color: value ? c.sky : c.muted),
      ),
      child: AnimatedAlign(
        duration: BMotion.press,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.all(3),
          width: 24,
          height: 24,
          decoration: BoxDecoration(color: c.white, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
