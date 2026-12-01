import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'art.dart';
import 'icons.dart';
import 'vector_art.dart';
import 'game_visuals.dart';
import 'world_art.dart';
import 'yurt_line.dart';

/// Название игры и её русская подпись (кадр 03).
extension GameTitles on GameId {
  String title(L10n l) => switch (this) {
    GameId.tuugandar => l.gameTuugandar,
    GameId.jylkychy => l.gameJylkychy,
    GameId.malchy => l.gameMalchy,
    GameId.chechen => l.gameChechen,
    GameId.dastorkon => l.gameDastorkon,
  };

  String subtitle(L10n l) => switch (this) {
    GameId.tuugandar => l.gameTuugandarSubtitle,
    GameId.jylkychy => l.gameJylkychySubtitle,
    GameId.malchy => l.gameMalchySubtitle,
    GameId.chechen => l.gameChechenSubtitle,
    GameId.dastorkon => l.gameDastorkonSubtitle,
  };

  /// Игры с перетаскиванием считают «задания», а не «вопросы».
  bool get isDrag => this == GameId.jylkychy || this == GameId.dastorkon;
}

extension YurtPartTitles on YurtPart {
  String title(L10n l) => switch (this) {
    YurtPart.kerege => l.partKerege,
    YurtPart.uuk => l.partUuk,
    YurtPart.eshik => l.partEshik,
    YurtPart.tuurduk => l.partTuurduk,
    YurtPart.chiy => l.partChiy,
    YurtPart.tunduk => l.partTunduk,
  };

  String description(L10n l) => switch (this) {
    YurtPart.kerege => l.partKeregeDesc,
    YurtPart.uuk => l.partUukDesc,
    YurtPart.eshik => l.partEshikDesc,
    YurtPart.tuurduk => l.partTuurdukDesc,
    YurtPart.chiy => l.partChiyDesc,
    YurtPart.tunduk => l.partTundukDesc,
  };

  BIcon? get icon => switch (this) {
    YurtPart.kerege => BIcon.kerege,
    YurtPart.uuk => BIcon.uuk,
    YurtPart.eshik => BIcon.eshik,
    YurtPart.tuurduk => BIcon.tuurduk,
    YurtPart.chiy => BIcon.chiy,
    YurtPart.tunduk => null,
  };
}

/// Значок части юрты: линия для пяти частей, логотип-түндүк для финальной.
class YurtPartIcon extends StatelessWidget {
  const YurtPartIcon(this.part, {super.key, this.size = 24, this.color});

  final YurtPart part;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final icon = part.icon;
    if (icon == null) return LogoTunduk(size: size);
    return BIconView(icon, size: size, color: color ?? context.colors.ink);
  }
}

/// Строка игры на главной: миниатюра героя игры, название, подпись, точки уровней.
/// Нажатие — лёгкое сжатие строки.
class GameCard extends StatefulWidget {
  const GameCard({
    super.key,
    required this.game,
    required this.passedLevels,
    required this.levelCount,
    required this.available,
    required this.onTap,
    this.index = 0,
  });

  final GameId game;
  final int passedLevels;
  final int levelCount;

  /// false — контент игры повреждён (кадр 11): строка блёклая, по нажатию — объяснение.
  final bool available;
  final VoidCallback onTap;

  /// Порядок в списке — задержка волны появления.
  final int index;

  @override
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    final game = widget.game;
    final reduced = GameMotionScope.reduced(context);
    return GameEntrance(
      delay: Duration(milliseconds: 60 + widget.index * 50),
      child: Semantics(
        button: true,
        label:
            '${game.title(l)}. ${game.subtitle(l)}. '
            '${widget.available ? l.levelsProgress(widget.passedLevels, widget.levelCount) : l.gameUnavailable}',
        onTap: widget.onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: AnimatedScale(
            scale: _down && !reduced ? 0.98 : 1,
            duration: reduced ? Duration.zero : BMotion.press,
            child: AnimatedContainer(
              duration: reduced ? Duration.zero : BMotion.press,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _down ? c.white : c.felt,
                borderRadius: BorderRadius.circular(BShape.rGameCard),
              ),
              child: Opacity(
                opacity: widget.available ? 1 : 0.45,
                child: Row(
                  children: [
                    GameThumb(game: game, size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(game.title(l), style: t.section, maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            widget.available ? game.subtitle(l) : l.gameUnavailable,
                            style: t.secondary.copyWith(color: c.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (widget.available)
                      LevelDots(passed: widget.passedLevels, total: widget.levelCount)
                    else
                      BIconView(BIcon.lock, size: 18, color: c.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Миниатюра игры: её герой на светлой подложке (портрет, лошадь, овца, юрта, устукан).
class GameThumb extends StatelessWidget {
  const GameThumb({super.key, required this.game, this.size = 64});

  final GameId game;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: context.colors.gameSoft(game), borderRadius: BorderRadius.circular(size * 0.28)),
    child: switch (game) {
      GameId.tuugandar => ArtImage(ArtPaths.relative('chong_ata'), width: size, height: size, fit: BoxFit.cover),
      GameId.chechen => const AtlasArt(WorldArt.stories),
      _ => Padding(
        padding: EdgeInsets.all(size * 0.08),
        child: GameIconArt(game, size: size * 0.84),
      ),
    },
  );
}

/// Пройденные уровни — три точки: залитые чернилами и пустые.
class LevelDots extends StatelessWidget {
  const LevelDots({super.key, required this.passed, required this.total, this.size = 8});

  final int passed;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              width: size,
              height: size,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
              decoration: BoxDecoration(
                color: i < passed ? c.brand : c.felt,
                shape: BoxShape.circle,
                border: Border.all(color: i < passed ? c.brand : c.border, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Юрта на главной: «Боз үй», счёт частей и юрта одной линией, которая
/// дорисовывается при появлении. Нажатие — к вкладке «Прогресс».
class YurtCard extends StatelessWidget {
  const YurtCard({super.key, required this.parts, required this.total, required this.note, required this.onTap});

  final Set<YurtPart> parts;
  final int total;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return Semantics(
      button: true,
      label: '${l.yurtCardTitle}. ${l.partsOf(parts.length, total)}. $note',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(color: c.white, borderRadius: BorderRadius.circular(BShape.rCard)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: Text(l.yurtCardTitle, style: t.section)),
                  Text(l.partsOf(parts.length, total), style: t.secondaryStrong.copyWith(color: c.muted)),
                ],
              ),
              const SizedBox(height: 8),
              Center(child: YurtLine(parts: parts, height: 132)),
              const SizedBox(height: 8),
              Text(
                note,
                style: t.secondary.copyWith(color: c.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Плитка «Задание дня» / «Финал» на главной: значок, название, статус.
class HomeFeatureCard extends StatelessWidget {
  const HomeFeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;

  /// Подложка плитки.
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(BShape.rGameCard)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(dimension: 28, child: Center(child: icon)),
              const SizedBox(height: 12),
              Text(title, style: t.button.copyWith(fontSize: 17)),
              const SizedBox(height: 2),
              Text(subtitle, style: t.caption.copyWith(color: c.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

enum LevelButtonState { passed, open, locked }

/// Кнопка уровня в карточке режима (`P2/Button/secondary`): «L1» с ✓ (пройден) или 🔒 (закрыт).
class LevelButton extends StatelessWidget {
  const LevelButton({
    super.key,
    required this.level,
    required this.state,
    required this.onTap,
    required this.semanticLabel,
  });

  final int level;
  final LevelButtonState state;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final locked = state == LevelButtonState.locked;
    return Semantics(
      button: true,
      enabled: !locked,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: locked ? null : onTap,
        child: Container(
          height: BShape.minTap,
          decoration: BoxDecoration(
            color: locked ? c.disabled : c.sand,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Stack(
            children: [
              Center(
                child: Text('L$level', style: context.type.button.copyWith(color: locked ? c.muted : c.ink)),
              ),
              if (state != LevelButtonState.open)
                Positioned(
                  left: 8,
                  top: 16,
                  child: BIconView(locked ? BIcon.lock : BIcon.check, size: 16, color: locked ? c.muted : c.success),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Карточка режима игры (`P2/ModeCard`): название и кнопки доступных уровней.
class ModeCard extends StatelessWidget {
  const ModeCard({super.key, required this.title, required this.buttons, required this.caption});

  final String title;
  final List<Widget> buttons;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.white,
        borderRadius: BorderRadius.circular(BShape.rGameCard),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: t.section)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: buttons[i]),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(caption, style: t.captionTight.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}

/// Выбор роли «Туугандар» (`P2/Role`, 175×88): портрет, «Девушка/Парень», «Выбрано/Выбери».
class RoleCard extends StatelessWidget {
  const RoleCard({super.key, required this.portrait, required this.label, required this.selected, required this.onTap});

  final String portrait;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l = L10n.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 88,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? c.skySoft : c.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? c.sky : c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Portrait(portrait),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(label, style: t.button, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const Spacer(),
              Text(selected ? l.roleSelected : l.roleChoose, style: t.captionTight.copyWith(color: c.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Нижняя навигация: белая панель с тонкой линией сверху; активная вкладка — чернилами
/// и короткой красной чертой, которая переезжает за выбором.
class BottomTabBar extends StatelessWidget {
  const BottomTabBar({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L10n.of(context);
    final reduced = GameMotionScope.reduced(context);
    final items = [
      (BIcon.home, l.tabHome),
      (BIcon.chart, l.tabProgress),
      (BIcon.profile, l.tabProfile),
      (BIcon.settings, l.tabSettings),
    ];
    return Container(
      decoration: BoxDecoration(
        color: c.felt,
        border: Border(top: BorderSide(color: c.border, width: 0.8)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: SizedBox(
        height: 64,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth / items.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: reduced ? Duration.zero : const Duration(milliseconds: 360),
                  curve: BMotion.emphasized,
                  left: w * index + w / 2 - 10,
                  top: 0,
                  child: Container(
                    width: 20,
                    height: 2.5,
                    decoration: BoxDecoration(color: c.brand, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == index,
                          label: items[i].$2,
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onTap(i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                BIconView(items[i].$1, color: i == index ? c.ink : c.muted),
                                const SizedBox(height: 4),
                                Text(
                                  items[i].$2,
                                  style: context.type.caption.copyWith(
                                    color: i == index ? c.ink : c.muted,
                                    fontWeight: i == index ? FontWeight.w600 : FontWeight.w400,
                                    fontSize: 11.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
