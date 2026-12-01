import '../config/game_config.dart';
import '../game_id.dart';
import 'models.dart';
import 'parser.dart';

/// Строка отчёта об объёме: сколько есть против требования ТЗ.
class VolumeLine {
  const VolumeLine(this.game, this.what, this.have, this.need, {this.source = 'ТЗ 4.3'});

  final GameId? game;
  final String what;
  final int have;
  final int need;
  final String source;

  bool get ok => have >= need;
}

/// Норма, где по решению пользователя взят макет, а не ТЗ (docs/REDESIGN.md, «Расхождения»).
const _design = 'макет, решение 2026-10-09';

/// Объёмы контента против п. 4.3 и минимального пула на уровень (A-25).
List<VolumeLine> volumeReport(ContentBundle b, GameConfig c) {
  final lines = <VolumeLine>[];
  List<TaskRecord> tasks(GameId g) => b.games[g]?.tasks ?? const [];
  int count(GameId g, bool Function(TaskRecord t) f) => tasks(g).where(f).length;

  // Туугандар: 20 терминов, 60 вопросов.
  lines.add(VolumeLine(GameId.tuugandar, 'терминов родства', b.kinshipTerms.length, 20));
  lines.add(VolumeLine(GameId.tuugandar, 'вопросов', tasks(GameId.tuugandar).length, 60));

  // Жылкычы: 6 мастей; по одному изображению на масть — по макету (решение 2026-10-09, в ТЗ 4.3 — 3).
  const colorIds = ['ker', 'chabdar', 'kuron', 'toru', 'boz', 'chaar'];
  lines.add(
    VolumeLine(
      GameId.jylkychy,
      'мастей (кер, чабдар, күрөң, тору, боз, чаар)',
      colorIds.where(b.horseColors.containsKey).length,
      6,
    ),
  );
  for (final id in colorIds) {
    lines.add(
      VolumeLine(GameId.jylkychy, 'изображений масти $id', b.horseColors[id]?.images.length ?? 0, 1, source: _design),
    );
  }

  // Малчы: 5 видов, все возрастные названия встречаются как верный ответ.
  const speciesIds = ['koy', 'echki', 'uy', 'jylky', 'too'];
  lines.add(
    VolumeLine(
      GameId.malchy,
      'видов скота (кой, эчки, уй, жылкы, төө)',
      speciesIds.where(b.species.containsKey).length,
      5,
    ),
  );
  final malchy = tasks(GameId.malchy).whereType<OptionQuestion>().toList();
  for (final s in b.species.values) {
    final used = {
      for (final q in malchy)
        if (q.species == s.id) q.correctOption,
    };
    lines.add(
      VolumeLine(
        GameId.malchy,
        'возрастных названий «${s.name.ky}» в вопросах',
        s.ages.where((a) => used.contains(a.name.ky)).length,
        s.ages.length,
      ),
    );
  }

  // Чечен: 50 пословиц, 30 загадок.
  bool isMode(TaskRecord t, ChechenMode m) => t is OptionQuestion && t.mode == m;
  lines.add(VolumeLine(GameId.chechen, 'пословиц', count(GameId.chechen, (t) => isMode(t, ChechenMode.makal)), 50));
  lines.add(VolumeLine(GameId.chechen, 'загадок', count(GameId.chechen, (t) => isMode(t, ChechenMode.tabyshmak)), 30));

  // Дасторкон: 10 устуканов макета (решение 2026-10-09, в ТЗ 4.3 — 12), 8 родственников, 40 заданий.
  lines.add(VolumeLine(GameId.dastorkon, 'устуканов', b.ustukans.length, 10, source: _design));
  lines.add(VolumeLine(GameId.dastorkon, 'родственников', b.relatives.length, 8));
  lines.add(VolumeLine(GameId.dastorkon, 'заданий', tasks(GameId.dastorkon).length, 40));

  // Пул на уровень: хватает ли на полный раунд.
  for (final g in GameId.values) {
    for (var level = 1; level <= c.levelCount; level++) {
      final n = count(g, (t) => t.level == level);
      final pieces = c.dishPieces[level] ?? 1;
      final need = g == GameId.dastorkon && pieces > 1 ? c.dishesPerRound : c.roundSize;
      lines.add(VolumeLine(g, 'заданий уровня $level (на один раунд)', n, need, source: 'ТЗ 4.2'));
    }
  }
  return lines;
}

/// Сколько записей ещё ждут эксперта.
int needsExpertCount(ContentBundle b) {
  var n = 0;
  for (final g in b.games.values) {
    n += g.tasks.where((t) => t.review == ReviewStatus.needsExpert).length;
  }
  n += b.kinshipTerms.values.where((t) => t.review == ReviewStatus.needsExpert).length;
  n += b.horseColors.values.where((t) => t.review == ReviewStatus.needsExpert).length;
  n += b.relatives.values.where((t) => t.review == ReviewStatus.needsExpert).length;
  n += b.ustukans.values.where((t) => t.review == ReviewStatus.needsExpert).length;
  for (final s in b.species.values) {
    n += s.ages.where((a) => a.review == ReviewStatus.needsExpert).length;
  }
  return n;
}
