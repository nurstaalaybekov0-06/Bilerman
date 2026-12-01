import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

import 'vector_art.dart';
import 'world_art.dart';

/// Offline artwork. Content IDs resolve to shared realistic sprite atlases;
/// remaining standalone assets decode at their displayed size.
class ArtImage extends StatelessWidget {
  const ArtImage(
    this.asset, {
    super.key,
    required this.width,
    required this.height,
    this.fit = BoxFit.contain,
    this.opacity = 1,
    this.semanticLabel,
  });

  final String asset;
  final double width;
  final double height;
  final BoxFit fit;
  final double opacity;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final region = WorldArt.replacement(asset);
    if (region != null) {
      final picture = SizedBox(
        width: width,
        height: height,
        child: AtlasArt(
          region,
          fit: fit,
          alignment: asset.contains('/relatives/') ? Alignment.topCenter : Alignment.center,
        ),
      );
      return Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: opacity >= 1 ? picture : Opacity(opacity: opacity, child: picture),
      );
    }
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2;
    final image = Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: (width * dpr).ceil(),
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      // В тестах и при сбое ассета — пустое место нужного размера, без падения.
      errorBuilder: (context, error, stack) => SizedBox(width: width, height: height),
    );
    return opacity >= 1 ? image : Opacity(opacity: opacity, child: image);
  }
}

/// Пути к арту по id справочников контента.
abstract final class ArtPaths {
  static String relative(String id) => 'assets/images/relatives/$id.webp';
  static String animal(String speciesId) => 'assets/images/animals/$speciesId.webp';
  static String horse(String coatId) => 'assets/images/horses/$coatId.webp';
  static String ustukan(String id) => 'assets/images/ustukans/$id.webp';
  static const yurt = 'assets/images/yurt/boz_uy.webp';
  static const iconHorse = 'assets/images/icons/horse.webp';
  static const iconSheep = 'assets/images/icons/sheep.webp';
  static const iconYurt = 'assets/images/icons/yurt.webp';
}

/// Портрет родственника (Person/*), круг 160×160 в исходнике.
class Portrait extends StatelessWidget {
  const Portrait(this.relativeId, {super.key, this.size = 40, this.opacity = 1});

  final String relativeId;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: ArtImage(ArtPaths.relative(relativeId), width: size, height: size, opacity: opacity, fit: BoxFit.cover),
  );
}

/// Compact game emblems use the same artwork as the full game scenes.
class GameIconArt extends StatelessWidget {
  const GameIconArt(this.game, {super.key, this.size = 36});

  final GameId game;
  final double size;

  @override
  Widget build(BuildContext context) => switch (game) {
    GameId.tuugandar => Portrait('chong_ata', size: size),
    GameId.jylkychy => ArtImage(ArtPaths.horse('toru'), width: size, height: size),
    GameId.malchy => ArtImage(ArtPaths.animal('koy'), width: size, height: size),
    GameId.chechen => SizedBox.square(
      dimension: size,
      child: ClipOval(child: const AtlasArt(WorldArt.stories)),
    ),
    GameId.dastorkon => ArtImage(ArtPaths.ustukan('kabyrga'), width: size, height: size),
  };
}

/// Аватар профиля (кадр 02): лошадь, овца, юрта, пиала, звезда.
enum Avatar {
  horse,
  sheep,
  yurt,

  /// Пиала; id `bowl` сохранён ради профилей, созданных до редизайна.
  bowl,
  star;

  static Avatar parse(String? id) => values.firstWhere((a) => a.name == id, orElse: () => horse);
}

class AvatarArt extends StatelessWidget {
  const AvatarArt(this.avatar, {super.key, this.size = 36});

  final Avatar avatar;
  final double size;

  @override
  Widget build(BuildContext context) => switch (avatar) {
    Avatar.horse => ArtImage(ArtPaths.horse('toru'), width: size, height: size),
    Avatar.sheep => ArtImage(ArtPaths.animal('koy'), width: size, height: size),
    Avatar.yurt => SizedBox.square(
      dimension: size,
      child: ClipOval(child: const AtlasArt(WorldArt.yurt)),
    ),
    Avatar.bowl => TeaMark(size: size),
    Avatar.star => StarMark(size: size),
  };
}
