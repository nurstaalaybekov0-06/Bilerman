import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

/// One decoded texture serves many objects. Coordinates are normalized so the
/// artwork can be recompressed without changing the layout or game content IDs.
@immutable
class ArtRegion {
  const ArtRegion(this.asset, {this.columns = 1, this.rows = 1, this.index = 0});

  final String asset;
  final int columns;
  final int rows;
  final int index;

  Rect source(Size size) => Rect.fromLTWH(
    index % columns * size.width / columns,
    index ~/ columns * size.height / rows,
    size.width / columns,
    size.height / rows,
  );
}

abstract final class WorldArt {
  static const meadow = ArtRegion('assets/images/worlds/jailoo.webp');
  static const paddock = ArtRegion('assets/images/worlds/paddock.webp');
  static const courtyard = ArtRegion('assets/images/worlds/places.webp', columns: 2, rows: 2);
  static const table = ArtRegion('assets/images/worlds/places.webp', columns: 2, rows: 2, index: 1);
  static const stories = ArtRegion('assets/images/worlds/places.webp', columns: 2, rows: 2, index: 2);
  static const yurt = ArtRegion('assets/images/worlds/places.webp', columns: 2, rows: 2, index: 3);

  static ArtRegion scene(GameId game) => switch (game) {
    GameId.tuugandar => courtyard,
    GameId.jylkychy || GameId.malchy => meadow,
    GameId.chechen => stories,
    GameId.dastorkon => table,
  };

  static const horses = ['ker', 'chabdar', 'kuron', 'toru', 'boz', 'chaar'];
  static const relatives = ['chong_ata', 'chong_ene', 'ata', 'ene', 'tayake', 'kelin', 'kuyoo_bala', 'bala'];
  static const animals = ['koy', 'uy', 'echki', 'too'];
  static const portions = [
    'bash',
    'jambash',
    'kuyruk',
    'daly',
    'karjilik',
    'jotojilik',
    'tosh',
    'kashkajilik',
    'kabyrga',
    'moyun',
  ];

  /// Preserve the content bank's stable paths while upgrading every rendering,
  /// including drag feedback, glossary images and preloading, to the new art.
  static ArtRegion? replacement(String path) {
    final id = path.split('/').last.split('.').first;
    if (path == 'assets/images/icons/yurt.webp' || path == 'assets/images/yurt/boz_uy.webp') return yurt;
    if (path.contains('/horses/') && horses.contains(id)) {
      return ArtRegion('assets/images/worlds/horses.webp', columns: 3, rows: 2, index: horses.indexOf(id));
    }
    if (path.contains('/relatives/') && relatives.contains(id)) {
      return ArtRegion('assets/images/worlds/family.webp', columns: 4, rows: 2, index: relatives.indexOf(id));
    }
    if (path.contains('/animals/')) {
      if (id == 'jylky') return replacement('assets/images/horses/toru.webp');
      if (animals.contains(id)) {
        return ArtRegion('assets/images/worlds/livestock.webp', columns: 2, rows: 2, index: animals.indexOf(id));
      }
    }
    if (path.contains('/ustukans/') && portions.contains(id)) {
      return ArtRegion('assets/images/worlds/feast.webp', columns: 5, rows: 2, index: portions.indexOf(id));
    }
    return null;
  }
}

/// Draws only the selected cell; adjacent sprites cannot bleed into the scene.
/// ImageStream uses Flutter's shared image cache and releases listeners on exit.
class AtlasArt extends StatefulWidget {
  const AtlasArt(this.region, {super.key, this.fit = BoxFit.cover, this.alignment = Alignment.center, this.warp});

  final ArtRegion region;
  final BoxFit fit;
  final Alignment alignment;

  /// Normalized, continuous skin deformation; texture coordinates stay fixed.
  final Offset Function(Offset point)? warp;

  @override
  State<AtlasArt> createState() => _AtlasArtState();
}

class _AtlasArtState extends State<AtlasArt> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final ImageStreamListener _listener = ImageStreamListener(_loaded, onError: _failed);

  void _loaded(ImageInfo info, bool synchronousCall) {
    final previous = _info;
    setState(() => _info = info);
    previous?.dispose();
  }

  void _failed(Object error, StackTrace? stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'Bilerman artwork'));
  }

  void _resolve() {
    final stream = AssetImage(widget.region.asset).resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    _stream?.removeListener(_listener);
    _info?.dispose();
    _info = null;
    _stream = stream;
    stream.addListener(_listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(AtlasArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.region.asset != widget.region.asset) _resolve();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _AtlasPainter(_info?.image, widget.region, widget.fit, widget.alignment, widget.warp),
      child: const SizedBox.expand(),
    ),
  );
}

class _AtlasPainter extends CustomPainter {
  const _AtlasPainter(this.image, this.region, this.fit, this.alignment, this.warp);
  final ui.Image? image;
  final ArtRegion region;
  final BoxFit fit;
  final Alignment alignment;
  final Offset Function(Offset point)? warp;

  /// Плотность сетки — по размеру на экране: крупной лошади 36×36 ячеек, мелкой в табуне
  /// и в загоне хватает 12–16 (в 5–9 раз меньше вершин на кадр при той же картинке).
  static int _segmentsFor(Size size) => (size.longestSide / 7).round().clamp(12, 36);

  static final Map<int, List<int>> _indexCache = {};

  static List<int> _indicesFor(int segments) => _indexCache.putIfAbsent(
    segments,
    () => [
      for (var y = 0; y < segments; y++)
        for (var x = 0; x < segments; x++) ...[
          y * (segments + 1) + x,
          (y + 1) * (segments + 1) + x,
          y * (segments + 1) + x + 1,
          y * (segments + 1) + x + 1,
          (y + 1) * (segments + 1) + x,
          (y + 1) * (segments + 1) + x + 1,
        ],
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final texture = image;
    if (texture == null || size.isEmpty) return;
    final cell = region.source(Size(texture.width.toDouble(), texture.height.toDouble()));
    final fitted = applyBoxFit(fit, cell.size, size);
    final source = alignment.inscribe(fitted.source, cell);
    final destination = alignment.inscribe(fitted.destination, Offset.zero & size);
    final deform = warp;
    if (deform == null) {
      canvas.drawImageRect(texture, source, destination, Paint()..filterQuality = FilterQuality.medium);
      return;
    }
    final segments = _segmentsFor(destination.size);
    final positions = <Offset>[];
    final coordinates = <Offset>[];
    for (var y = 0; y <= segments; y++) {
      for (var x = 0; x <= segments; x++) {
        final uv = Offset(x / segments, y / segments);
        final point = deform(uv);
        positions.add(
          Offset(destination.left + point.dx * destination.width, destination.top + point.dy * destination.height),
        );
        coordinates.add(Offset(source.left + uv.dx * source.width, source.top + uv.dy * source.height));
      }
    }
    final mesh = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: coordinates,
      indices: _indicesFor(segments),
    );
    final shader = ui.ImageShader(
      texture,
      TileMode.clamp,
      TileMode.clamp,
      Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
    );
    canvas.drawVertices(
      mesh,
      BlendMode.srcOver,
      Paint()
        ..shader = shader
        ..filterQuality = FilterQuality.medium,
    );
    mesh.dispose();
    shader.dispose();
  }

  @override
  bool shouldRepaint(_AtlasPainter old) =>
      old.image != image || old.region != region || old.fit != fit || old.alignment != alignment || old.warp != warp;
}

/// Поле игры поверх кадра её мира: мир уже нарисован позади всего экрана, поэтому
/// здесь только скругление и, при необходимости, светлая вуаль под мелкие подписи.
/// Декорация касаний не принимает; раскладка и координаты перетаскивания не меняются.
class SceneSurface extends StatelessWidget {
  const SceneSurface({super.key, required this.art, required this.child, this.wash, this.radius = 20});

  /// Кадр мира, к которому относится поле (сам кадр рисует фон экрана).
  final ArtRegion art;
  final Widget child;
  final Color? wash;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        if (wash != null)
          Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: wash!)),
          ),
        child,
      ],
    ),
  );
}

/// Composed chapter art shared by the home gallery and each game's menu.
class GameCover extends StatelessWidget {
  const GameCover({super.key, required this.game});
  final GameId game;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      fit: StackFit.expand,
      children: [
        AtlasArt(WorldArt.scene(game)),
        if (game == GameId.jylkychy || game == GameId.malchy)
          Positioned(
            right: -box.maxWidth * 0.03,
            bottom: 0,
            width: box.maxWidth * 0.56,
            height: box.maxHeight * 0.95,
            child: AtlasArt(
              WorldArt.replacement(
                game == GameId.jylkychy ? 'assets/images/horses/chabdar.webp' : 'assets/images/animals/koy.webp',
              )!,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
            ),
          ),
        if (game == GameId.tuugandar)
          Positioned(
            right: 14,
            bottom: 14,
            width: box.maxWidth * 0.35,
            height: box.maxHeight * 0.78,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(80),
              child: AtlasArt(
                WorldArt.replacement('assets/images/relatives/chong_ata.webp')!,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
        if (game == GameId.dastorkon)
          Positioned(
            right: 12,
            bottom: 22,
            width: box.maxWidth * 0.35,
            height: box.maxHeight * 0.65,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8CD),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFBA9C69), width: 4),
                boxShadow: const [BoxShadow(color: Color(0x60322110), blurRadius: 16, offset: Offset(0, 8))],
              ),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: AtlasArt(WorldArt.replacement('assets/images/ustukans/kabyrga.webp')!, fit: BoxFit.contain),
              ),
            ),
          ),
      ],
    ),
  );
}
