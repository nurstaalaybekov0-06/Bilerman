import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../ui/kit/game_visuals.dart';
import '../../ui/kit/icons.dart';
import '../../ui/kit/portrait_art.dart';
import '../../ui/theme/theme.dart';

/// Портрет узла дерева: по поколению, полу и роли узла.
String portraitFor(TreeNode n) {
  switch (n.id) {
    case 'tayake':
      return 'tayake';
    case 'kuyoo_bala' || 'eje_husband':
      return 'kuyoo_bala';
    // Супруг «Сен»: на зеркальном дереве (роль девушки/парня) он меняет пол — портрет по полу.
    case 'husband' || 'wife':
      return n.sex == Sex.male ? 'kuyoo_bala' : 'kelin';
    case 'kelin':
      return 'kelin';
  }
  if (n.isMe) return n.sex == Sex.male ? 'bala' : 'kelin';
  return switch (n.gen) {
    <= -2 => n.sex == Sex.male ? 'chong_ata' : 'chong_ene',
    -1 => n.sex == Sex.male ? 'ata' : 'ene',
    0 =>
      n.sex == Sex.male
          ? (n.id.startsWith('kuda') ? 'chong_ata' : 'tayake')
          : (n.id.startsWith('kuda') ? 'chong_ene' : 'kelin'),
    _ => n.sex == Sex.male ? 'bala' : 'kelin',
  };
}

enum NodeState { idle, selected, correct, wrong, revealedCorrect, eliminated }

/// Итог вопроса о дереве: от «Сен» до [to] пробегает свет по связям родства,
/// у загаданного раскрывается [term].
@immutable
class TreeReveal {
  const TreeReveal({required this.to, required this.correct, this.term});

  final String to;
  final bool correct;
  final String? term;

  @override
  bool operator ==(Object other) =>
      other is TreeReveal && other.to == to && other.correct == correct && other.term == term;

  @override
  int get hashCode => Object.hash(to, correct, term);
}

/// Семейное дерево как игровое поле: ярусы поколений, супруги на перемычке с ромбом-ою,
/// от перемычки к детям — ортогональные связи. Дерево «прорастает» от игрока, загаданный
/// человек светится золотым кольцом, после ответа по связям бежит свет — путь родства.
class TreeView extends StatefulWidget {
  const TreeView({
    super.key,
    required this.tree,
    required this.target,
    this.height = 244,
    this.compact = false,
    this.onTapNode,
    this.states = const {},
    this.wrapNode,
    this.captions = const {},
    this.reveal,
  });

  /// «Собери дерево»: обернуть узел-место (цель перетаскивания).
  final Widget Function(String nodeId, Widget node)? wrapNode;

  /// Подписи узлов вместо ролей (поставленные термины).
  final Map<String, String> captions;

  final FamilyTree tree;

  /// Загаданный человек; null — в обратном режиме никого не выделяем.
  final String? target;
  final double height;
  final bool compact;

  /// Обратный режим: узлы — кнопки ответа.
  final void Function(String nodeId)? onTapNode;

  /// Состояние узла: выбран, верно, неверно, убран подсказкой.
  final Map<String, NodeState> states;

  /// После ответа — путь и раскрытый термин.
  final TreeReveal? reveal;

  @override
  State<TreeView> createState() => _TreeViewState();
}

class _TreeViewState extends State<TreeView> with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  late final AnimationController _ping = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _path = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _started = false;

  bool get _reduced => GameMotionScope.reduced(context);

  void _enter() {
    if (_reduced) {
      _grow.value = 1;
      _ping.value = 1;
      return;
    }
    _grow.forward(from: 0);
    if (widget.target != null && widget.reveal == null) {
      // Несколько «пингов» вокруг загаданного — и тишина.
      _ping.repeat(count: GameWorld.ambient ? 4 : 1);
    }
  }

  void _showPath() {
    _ping.stop();
    _ping.value = 1;
    if (_reduced) {
      _path.value = 1;
    } else {
      _path.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _enter();
      if (widget.reveal != null) _showPath();
    } else if (_reduced) {
      _grow.value = 1;
      _ping.value = 1;
      _path.value = widget.reveal == null ? 0 : 1;
    }
  }

  @override
  void didUpdateWidget(TreeView old) {
    super.didUpdateWidget(old);
    if (old.tree.id != widget.tree.id || old.target != widget.target) {
      _path.value = 0;
      _enter();
    }
    if (widget.reveal != null && old.reveal != widget.reveal) _showPath();
    if (widget.reveal == null && old.reveal != null) _path.value = 0;
  }

  @override
  void dispose() {
    _grow.dispose();
    _ping.dispose();
    _path.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _TreeLayout.of(
          widget.tree,
          Size(constraints.maxWidth, widget.height),
          compact: widget.compact,
          tappable: widget.onTapNode != null || widget.wrapNode != null,
        );
        final reveal = widget.reveal;
        final route = reveal == null ? const <Offset>[] : layout.route(reveal.to);
        return SizedBox(
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _LinksPainter(
                      layout: layout,
                      grow: _grow,
                      path: _path,
                      ping: _ping,
                      route: route,
                      routeColor: reveal == null || reveal.correct ? context.colors.gold : const Color(0xFFFFFFFF),
                      target: widget.reveal == null ? widget.target : null,
                    ),
                  ),
                ),
              ),
              for (final n in widget.tree.nodes)
                AnimatedBuilder(
                  key: ValueKey('node-${n.id}'),
                  animation: _grow,
                  builder: (context, child) {
                    final k = layout.appear(n.id, _grow.value);
                    final center = layout.center[n.id]!;
                    return Positioned(
                      left: center.dx - layout.boxW / 2,
                      top: center.dy - layout.p / 2,
                      width: layout.boxW,
                      height: layout.p + layout.tagH + 2,
                      child: Opacity(
                        opacity: k.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 0.4 + 0.6 * Curves.easeOutBack.transform(k),
                          alignment: const Alignment(0, -0.4),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: _wrap(
                    n.id,
                    _NodeCard(
                      node: n,
                      p: layout.p,
                      boxW: layout.boxW,
                      tagH: layout.tagH,
                      isTarget: n.id == widget.target,
                      state: widget.states[n.id] ?? NodeState.idle,
                      reveal: n.id == widget.target ? reveal : null,
                      onTap: widget.onTapNode == null || n.isMe ? null : () => widget.onTapNode!(n.id),
                      tag: n.isMe
                          ? l.treeYou
                          : (widget.captions[n.id] ??
                                (n.id == widget.target ? (reveal?.term ?? l.treeWho) : n.label?.ky)),
                      semantics: [
                        n.label?.of(lang) ?? (n.sex == Sex.male ? l.personMale : l.personFemale),
                        if (n.isMe) l.treeYou,
                        if (n.id == widget.target) l.treeWho,
                        ?widget.captions[n.id],
                      ].join(', '),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _wrap(String id, Widget node) => widget.wrapNode == null ? node : widget.wrapNode!(id, node);
}

/// Раскладка дерева: ярусы поколений сверху вниз, внутри яруса — по `col`.
/// Связи — ломаные со скруглениями: перемычка супругов, «ствол» вниз, перекладина
/// над детьми и спуски к каждому ребёнку. Путь родства — та же геометрия.
class _TreeLayout {
  _TreeLayout._(this.tree, this.size, {required bool compact, required bool tappable}) {
    final gens = {for (final n in tree.nodes) n.gen}.toList()..sort();
    final minCol = tree.nodes.map((n) => n.col).reduce(math.min);
    final maxCol = tree.nodes.map((n) => n.col).reduce(math.max);
    final span = maxCol - minCol;
    // Самый тесный ряд определяет размер портрета: не больше 58 и не меньше 30.
    var minGap = double.infinity;
    for (final g in gens) {
      final cols = tree.nodes.where((n) => n.gen == g).map((n) => n.col).toList()..sort();
      for (var i = 1; i < cols.length; i++) {
        minGap = math.min(minGap, cols[i] - cols[i - 1]);
      }
    }
    if (minGap == double.infinity) minGap = 1;
    const pad = 12.0;
    final unit = span == 0 ? 0.0 : (size.width - 2 * pad - 52) / span;
    var portrait = (unit * minGap * 0.86).clamp(compact ? 30.0 : 34.0, compact ? 42.0 : 58.0);
    if (tappable) portrait = math.max(portrait, 40);
    p = portrait;
    boxW = math.max(p + 18, tappable ? BShape.minTap : 0);
    tagH = compact ? 16 : 19;
    final rowH = (size.height - 16) / gens.length;
    final left = span == 0 ? size.width / 2 : pad + 26;
    for (final n in tree.nodes) {
      final row = gens.indexOf(n.gen);
      center[n.id] = Offset(span == 0 ? left : left + (n.col - minCol) * unit, 8 + rowH * row + (rowH - tagH) / 2);
    }
    _links();
    _distances();
  }

  static final _cache = <(String, Size, bool, bool), _TreeLayout>{};

  static _TreeLayout of(FamilyTree tree, Size size, {required bool compact, required bool tappable}) {
    if (_cache.length > 24) _cache.clear();
    return _cache.putIfAbsent((
      tree.id,
      size,
      compact,
      tappable,
    ), () => _TreeLayout._(tree, size, compact: compact, tappable: tappable));
  }

  final FamilyTree tree;
  final Size size;
  final center = <String, Offset>{};
  late final double p;
  late final double boxW;
  late final double tagH;

  /// Ломаные связей и для каждой — «когда» она прорастает (доля расстояния от игрока).
  final links = <(List<Offset>, double)>[];

  /// Ромбы-ою на перемычках супругов.
  final knots = <(Offset, double)>[];

  final _bondMid = <String, Offset>{};
  final _dist = <String, double>{};
  double _maxDist = 1;

  String _pairKey(String a, String b) => ([a, b]..sort()).join('+');

  double _top(String id) => center[id]!.dy - p / 2;

  /// Точка, из которой к детям идёт «ствол»: середина перемычки пары или низ подписи родителя.
  Offset _origin(List<String> parents) {
    if (parents.length == 2) {
      final mid = _bondMid[_pairKey(parents[0], parents[1])];
      if (mid != null) return mid;
      final a = center[parents[0]]!;
      final b = center[parents[1]]!;
      return Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    }
    final c = center[parents.first]!;
    return Offset(c.dx, c.dy + p / 2 + tagH);
  }

  double _barY(Offset origin, double childTop) => origin.dy + (childTop - origin.dy) * 0.55;

  void _links() {
    for (final (a, b) in tree.couples) {
      final ca = center[a];
      final cb = center[b];
      if (ca == null || cb == null) continue;
      final dir = cb.dx >= ca.dx ? 1.0 : -1.0;
      final start = ca + Offset(dir * p / 2, 0);
      final end = cb - Offset(dir * p / 2, 0);
      final mid = Offset((ca.dx + cb.dx) / 2, ca.dy);
      _bondMid[_pairKey(a, b)] = mid;
      links.add(([start, end], 0));
      knots.add((mid, 0));
    }
    final families = <String, List<String>>{};
    for (final e in tree.children.entries) {
      families.putIfAbsent(e.value.join('+'), () => []).add(e.key);
    }
    for (final e in families.entries) {
      final parents = e.key.split('+');
      if (parents.any((id) => center[id] == null)) continue;
      final origin = _origin(parents);
      for (final kid in e.value) {
        if (center[kid] == null) continue;
        final top = _top(kid);
        final bar = _barY(origin, top);
        final c = center[kid]!;
        links.add(([origin, Offset(origin.dx, bar), Offset(c.dx, bar), Offset(c.dx, top)], 0));
      }
    }
  }

  /// Расстояния по графу родства от игрока (родители, дети, супруги) — порядок роста дерева.
  void _distances() {
    final me = tree.nodes.where((n) => n.isMe).firstOrNull?.id ?? tree.nodes.first.id;
    final graph = _graph();
    final hops = <String, int>{me: 0};
    final queue = Queue<String>()..add(me);
    while (queue.isNotEmpty) {
      final u = queue.removeFirst();
      for (final v in graph[u] ?? const <String>{}) {
        if (hops.containsKey(v)) continue;
        hops[v] = hops[u]! + 1;
        queue.add(v);
      }
    }
    final far = hops.values.fold(1, math.max);
    for (final n in tree.nodes) {
      _dist[n.id] = (hops[n.id] ?? far + 1).toDouble();
    }
    _maxDist = math.max(1, _dist.values.fold(0.0, math.max));
    // Связь прорастает, когда «дотянулся» ближний к игроку конец.
    double nearest(List<Offset> ends) {
      var best = double.infinity;
      for (final n in tree.nodes) {
        final c = center[n.id]!;
        for (final e in ends) {
          if ((e - c).distance < p * 1.6) best = math.min(best, _dist[n.id]!);
        }
      }
      return best == double.infinity ? 0 : best;
    }

    for (var i = 0; i < links.length; i++) {
      final pts = links[i].$1;
      links[i] = (pts, nearest([pts.first, pts.last]) / (_maxDist + 1));
    }
    for (var i = 0; i < knots.length; i++) {
      final k = knots[i].$1;
      var best = double.infinity;
      for (final n in tree.nodes) {
        final c = center[n.id]!;
        if ((c.dy - k.dy).abs() < 1 && (c.dx - k.dx).abs() < size.width / 2) best = math.min(best, _dist[n.id]!);
      }
      knots[i] = (k, (best == double.infinity ? 0 : best) / (_maxDist + 1));
    }
  }

  Map<String, Set<String>> _graph() {
    final g = <String, Set<String>>{};
    void link(String a, String b) {
      g.putIfAbsent(a, () => {}).add(b);
      g.putIfAbsent(b, () => {}).add(a);
    }

    for (final e in tree.children.entries) {
      for (final parent in e.value) {
        link(e.key, parent);
      }
    }
    for (final (a, b) in tree.couples) {
      link(a, b);
    }
    return g;
  }

  /// Насколько проявлен узел при росте дерева (0…1).
  double appear(String id, double t) {
    final d = (_dist[id] ?? 0) / (_maxDist + 1);
    return ((t - d * 0.8) / 0.25).clamp(0.0, 1.0);
  }

  /// Путь родства от игрока до [to] — по тем же связям, что нарисованы.
  List<Offset> route(String to) {
    final me = tree.nodes.where((n) => n.isMe).firstOrNull?.id;
    if (me == null || center[to] == null) return const [];
    final graph = _graph();
    final prev = <String, String>{};
    final seen = {me};
    final queue = Queue<String>()..add(me);
    while (queue.isNotEmpty && !seen.contains(to)) {
      final u = queue.removeFirst();
      for (final v in graph[u] ?? const <String>{}) {
        if (seen.add(v)) {
          prev[v] = u;
          queue.add(v);
        }
      }
    }
    if (!seen.contains(to)) return const [];
    final chain = <String>[to];
    while (chain.last != me) {
      chain.add(prev[chain.last]!);
    }
    final ids = chain.reversed.toList();
    final pts = <Offset>[center[me]!];
    for (var i = 1; i < ids.length; i++) {
      pts.addAll(_hop(ids[i - 1], ids[i]));
    }
    final out = <Offset>[];
    for (final q in pts) {
      if (out.isEmpty || (out.last - q).distance > 0.5) out.add(q);
    }
    return out;
  }

  List<Offset> _hop(String from, String to) {
    final parentsOfFrom = tree.children[from] ?? const [];
    final parentsOfTo = tree.children[to] ?? const [];
    if (parentsOfFrom.contains(to)) return _up(from, parentsOfFrom, to);
    if (parentsOfTo.contains(from)) return [..._up(to, parentsOfTo, from).reversed.skip(1), center[to]!];
    // Супруги — по перемычке.
    return [center[to]!];
  }

  /// От ребёнка вверх к одному из родителей.
  List<Offset> _up(String child, List<String> parents, String parent) {
    final origin = _origin(parents);
    final c = center[child]!;
    final top = _top(child);
    final bar = _barY(origin, top);
    final pc = center[parent]!;
    return [
      Offset(c.dx, top),
      Offset(c.dx, bar),
      Offset(origin.dx, bar),
      origin,
      if (parents.length == 2) Offset(pc.dx, origin.dy) else Offset(pc.dx, pc.dy + p / 2 + tagH),
      pc,
    ];
  }
}

/// Скруглённая ломаная.
Path _rounded(List<Offset> pts, {double r = 9}) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    final cur = pts[i];
    if (i == pts.length - 1) {
      path.lineTo(cur.dx, cur.dy);
      break;
    }
    final prev = pts[i - 1];
    final next = pts[i + 1];
    final a = cur - prev;
    final b = next - cur;
    if (a.distance < 1 || b.distance < 1) {
      path.lineTo(cur.dx, cur.dy);
      continue;
    }
    final rr = math.min(r, math.min(a.distance, b.distance) / 2);
    final p1 = cur - a / a.distance * rr;
    final p2 = cur + b / b.distance * rr;
    path
      ..lineTo(p1.dx, p1.dy)
      ..quadraticBezierTo(cur.dx, cur.dy, p2.dx, p2.dy);
  }
  return path;
}

class _LinksPainter extends CustomPainter {
  _LinksPainter({
    required this.layout,
    required this.grow,
    required this.path,
    required this.ping,
    required this.route,
    required this.routeColor,
    required this.target,
  }) : super(repaint: Listenable.merge([grow, path, ping]));

  final _TreeLayout layout;
  final Animation<double> grow;
  final Animation<double> path;
  final Animation<double> ping;
  final List<Offset> route;
  final Color routeColor;
  final String? target;

  static const _gold = Color(0xFFF2B705);

  @override
  void paint(Canvas canvas, Size size) {
    // Мягкая тень-облако под деревом: связи читаются на любом кадре двора.
    final board = RRect.fromRectAndRadius((Offset.zero & size).deflate(8), const Radius.circular(40));
    canvas.drawRRect(
      board,
      Paint()
        ..color = const Color(0x80000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );

    final t = grow.value;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2
      ..color = const Color(0xB3FFFFFF);
    for (final (pts, at) in layout.links) {
      final k = ((t - at * 0.8) / 0.3).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final shape = _rounded(pts);
      if (k >= 1) {
        canvas.drawPath(shape, line);
      } else {
        for (final m in shape.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * Curves.easeOut.transform(k)), line);
        }
      }
    }
    // Ромбы-ою на перемычках супругов.
    for (final (k, at) in layout.knots) {
      final a = ((t - at * 0.8 - 0.1) / 0.25).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final s = 4.5 * Curves.easeOutBack.transform(a);
      final diamond = Path()
        ..moveTo(k.dx, k.dy - s)
        ..lineTo(k.dx + s, k.dy)
        ..lineTo(k.dx, k.dy + s)
        ..lineTo(k.dx - s, k.dy)
        ..close();
      canvas.drawPath(diamond, Paint()..color = _gold);
    }

    // Пинг вокруг загаданного.
    final tg = target;
    if (tg != null && ping.value > 0 && ping.value < 1 && t > 0.6) {
      final c = layout.center[tg]!;
      for (var i = 0; i < 2; i++) {
        final ph = (ping.value + i * 0.5) % 1;
        canvas.drawCircle(
          c,
          layout.p / 2 + 3 + ph * 22,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * (1 - ph)
            ..color = _gold.withValues(alpha: (1 - ph) * 0.9),
        );
      }
    }

    // Путь родства: свет бежит от игрока, за ним остаётся золотая нить.
    if (route.length > 1 && path.value > 0) {
      final shape = _rounded(route, r: 10);
      final metrics = shape.computeMetrics().toList();
      final total = metrics.fold<double>(0, (a, m) => a + m.length);
      final head = total * Curves.easeInOutCubic.transform(path.value.clamp(0.0, 1.0));
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 9
        ..color = routeColor.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final core = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 3.5
        ..color = routeColor;
      var left = head;
      Offset? tip;
      for (final m in metrics) {
        final len = math.min(left, m.length);
        if (len > 0) {
          final part = m.extractPath(0, len);
          canvas.drawPath(part, glow);
          canvas.drawPath(part, core);
          tip = m.getTangentForOffset(len)?.position;
        }
        left -= len;
      }
      if (tip != null && path.value < 1) {
        canvas.drawCircle(
          tip,
          10,
          Paint()..shader = ui.Gradient.radial(tip, 10, [const Color(0xFFFFFFFF), routeColor.withValues(alpha: 0)]),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinksPainter old) =>
      old.layout != layout || old.route != route || old.routeColor != routeColor || old.target != target;
}

class _NodeCard extends StatelessWidget {
  const _NodeCard({
    required this.node,
    required this.p,
    required this.boxW,
    required this.tagH,
    required this.isTarget,
    required this.tag,
    required this.semantics,
    this.state = NodeState.idle,
    this.reveal,
    this.onTap,
  });

  final TreeNode node;
  final double p;
  final double boxW;
  final double tagH;
  final bool isTarget;
  final String? tag;
  final String semantics;
  final NodeState state;
  final TreeReveal? reveal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = GameMotionScope.reduced(context);
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    final answered = reveal != null;
    final ring = switch (state) {
      NodeState.selected => white,
      NodeState.correct || NodeState.revealedCorrect => c.success,
      NodeState.wrong => c.error,
      NodeState.eliminated => const Color(0x66FFFFFF),
      NodeState.idle when answered => reveal!.correct ? c.success : c.gold,
      NodeState.idle => node.isMe ? c.brand : (isTarget ? c.gold : const Color(0xE6FFFFFF)),
    };
    final ringWidth = isTarget || node.isMe || state != NodeState.idle ? 3.0 : 1.8;
    final (tagBg, tagFg) = switch (state) {
      NodeState.correct || NodeState.revealedCorrect => (c.success, white),
      NodeState.wrong => (c.error, white),
      _ when node.isMe => (c.brand, white),
      _ when isTarget && answered => (reveal!.correct ? c.success : black, white),
      _ when isTarget => (c.gold, black),
      _ => (const Color(0x99000000), white),
    };
    final badge = switch (state) {
      NodeState.correct || NodeState.revealedCorrect => BIcon.check,
      NodeState.wrong => BIcon.cross,
      _ => null,
    };
    final portrait = FamilyPortrait(
      relative: portraitFor(node),
      size: p,
      ringColor: ring,
      ringWidth: ringWidth,
      opacity: state == NodeState.eliminated ? .35 : 1,
      trigger: (node.id, state, isTarget, answered),
      mood: switch (state) {
        NodeState.correct || NodeState.revealedCorrect => PortraitMood.pleased,
        NodeState.wrong => PortraitMood.unsure,
        NodeState.eliminated => PortraitMood.waiting,
        NodeState.selected => PortraitMood.welcoming,
        NodeState.idle when answered => reveal!.correct ? PortraitMood.pleased : PortraitMood.unsure,
        NodeState.idle => isTarget ? PortraitMood.welcoming : PortraitMood.neutral,
      },
    );
    final label = tag;
    final body = SizedBox(
      width: boxW,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedScale(
                scale: state == NodeState.selected ? 1.12 : 1,
                duration: reduced ? Duration.zero : BMotion.hint,
                curve: Curves.easeOutBack,
                child: portrait,
              ),
              if (badge != null)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: BIconView(badge, size: 12, color: white, strokeWidth: 3),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          if (label != null)
            SizedBox(
              height: tagH,
              child: AnimatedSwitcher(
                duration: reduced ? Duration.zero : const Duration(milliseconds: 420),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, a) => ScaleTransition(
                  scale: a,
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: FittedBox(
                  key: ValueKey('$label-$answered-$state'),
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(color: tagBg, borderRadius: BorderRadius.circular(BShape.rChip)),
                    child: Text(
                      label,
                      maxLines: 1,
                      style: context.type.captionTight.copyWith(
                        color: tagFg,
                        fontWeight: FontWeight.w600,
                        fontSize: tagH < 18 ? 10.5 : 12,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      onTap: onTap,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body),
    );
  }
}
