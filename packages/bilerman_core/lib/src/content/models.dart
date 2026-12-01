import '../game_id.dart';

/// Текст на двух языках. Пара ky/ru обязательна везде, где её требует ТЗ.
class Bilingual {
  const Bilingual(this.ky, this.ru);

  final String ky;
  final String ru;

  String of(String languageCode) => languageCode == 'ru' ? ru : ky;
}

/// Статус проверки экспертом (CONTENT_REVIEW.md).
enum ReviewStatus {
  needsExpert('needs_expert'),
  approved('approved');

  const ReviewStatus(this.id);
  final String id;
}

/// Общие поля любой записи задания.
abstract class TaskRecord {
  String get id;
  GameId get game;
  int get level;
  Bilingual get explanation;
  ReviewStatus get review;
}

/// Вопрос с вариантами (ТЗ 4.6, «Структура записи вопроса»): Туугандар, Малчы, Чечен.
class OptionQuestion implements TaskRecord {
  const OptionQuestion({
    required this.id,
    required this.game,
    required this.level,
    required this.prompt,
    required this.options,
    required this.correct,
    required this.explanation,
    required this.review,
    this.image,
    this.treeId,
    this.target,
    this.species,
    this.age,
    this.mode,
    this.meaningRu,
    this.answerLabel,
    this.perspective,
    this.lines,
    this.linesRu,
    this.slots,
    this.tiles,
  });

  /// «Туугандар»: места дерева для «Собери дерево» (ТЗ 4.6 `slots`); не задано — выводятся из вопросов.
  final List<String>? slots;

  /// «Чечен», «Макал»: плашки сборки пословицы по порядку (ТЗ 4.6 `tiles`); не задано — слова пословицы.
  final List<String>? tiles;

  /// «Чечен», «Табышмак»: строки загадки (ТЗ 4.6 `lines`) — открываются по одной (ТЗ 4.8).
  final List<String>? lines;

  /// Перевод строк загадки (`lines_ru`): в русском интерфейсе строки открываются по-русски (кадр 35).
  final List<String>? linesRu;

  /// Строки загадки на языке интерфейса; нет перевода — кыргызские.
  List<String>? linesOf(String languageCode) => languageCode == 'ru' ? (linesRu ?? lines) : lines;

  /// Загадка показывается по строчкам, если строк хотя бы две.
  bool get byLines => (lines?.length ?? 0) >= 2;

  /// «Туугандар»: точка зрения игрока (ТЗ 4.6 `perspective`) — от неё зависит термин.
  final Sex? perspective;

  @override
  final String id;
  @override
  final GameId game;
  @override
  final int level;
  final Bilingual prompt;
  final String? image;
  final List<String> options;
  final int correct;
  @override
  final Bilingual explanation;
  @override
  final ReviewStatus review;

  /// Туугандар: дерево из справочника и выделенный узел (Q1).
  final String? treeId;
  final String? target;

  /// Малчы: вид скота и показанный возраст.
  final String? species;
  final Bilingual? age;

  /// Чечен: подрежим и смысл на русском (ТЗ 4.3).
  final ChechenMode? mode;
  final String? meaningRu;

  String get correctOption => options[correct];

  /// Подпись верного ответа, если варианты — не текст (обратный режим: варианты — узлы дерева).
  final String? answerLabel;
  String get correctLabel => answerLabel ?? correctOption;
}

enum ChechenMode {
  makal('makal'),
  tabyshmak('tabyshmak');

  const ChechenMode(this.id);
  final String id;
}

/// Задание «Жылкычы» (ТЗ 4.6): одна лошадь. Табуны собираются из этих записей (A-25).
class HorseTask implements TaskRecord {
  const HorseTask({
    required this.id,
    required this.level,
    required this.image,
    required this.horseColor,
    required this.pens,
    required this.explanation,
    required this.review,
  });

  @override
  final String id;
  @override
  GameId get game => GameId.jylkychy;
  @override
  final int level;
  final String image;
  final String horseColor;
  final List<String> pens;
  @override
  final Bilingual explanation;
  @override
  final ReviewStatus review;
}

/// Задание «Дасторкон» (ТЗ 4.6). Один устукан — `ustukans.length == 1`;
/// «Всё блюдо» — несколько, у каждого свой список верных получателей.
class DastorkonTask implements TaskRecord {
  const DastorkonTask({
    required this.id,
    required this.level,
    required this.ustukans,
    required this.seats,
    required this.correctRecipients,
    required this.explanation,
    required this.review,
    this.situation,
    this.region,
    this.guest,
    this.guestAfter = 0,
    this.pieceNotes,
  });

  /// Справка к каждому куску блюда (`piece_notes_ky/ru`) — строки сводного листа (кадр 27);
  /// нет — у всех кусков общее [explanation].
  final List<Bilingual>? pieceNotes;

  Bilingual noteFor(int piece) => pieceNotes?[piece] ?? explanation;

  /// «Неожиданный гость» (ТЗ 4.8): родственник, который садится за стол во время раздачи,
  /// и сколько кусков раздано до его прихода. Набор гостей и правила — от эксперта (CR-15).
  final String? guest;
  final int guestAfter;
  bool get hasGuest => guest != null;

  @override
  final String id;
  @override
  GameId get game => GameId.dastorkon;
  @override
  final int level;
  final List<String> ustukans;
  final List<String> seats;
  final List<Set<String>> correctRecipients;
  final Bilingual? situation;
  final String? region;
  @override
  final Bilingual explanation;
  @override
  final ReviewStatus review;

  bool get isWholeDish => ustukans.length > 1;

  /// Принимает ли родственник [relative] кусок [piece] (ТЗ 4.3: допускается несколько верных).
  bool accepts(int piece, String relative) => correctRecipients[piece].contains(relative);
}

// ── Справочники ───────────────────────────────────────────────────────────────

enum KinshipCategory {
  blood('blood'),
  marriage('marriage'),
  interFamily('inter_family');

  const KinshipCategory(this.id);
  final String id;
}

class KinshipTerm {
  const KinshipTerm({required this.id, required this.name, required this.category, required this.review});

  final String id;
  final Bilingual name;
  final KinshipCategory category;
  final ReviewStatus review;
}

enum Sex { male, female }

/// Узел дерева: поколение (0 — поколение игрока, −1 родители…) и колонка для раскладки.
class TreeNode {
  const TreeNode({
    required this.id,
    required this.sex,
    required this.gen,
    required this.col,
    this.label,
    this.isMe = false,
  });

  final String id;
  final Sex sex;
  final int gen;
  final double col;

  /// Подпись-роль для ориентира («Атаң», «Апаң»); null — подписи нет.
  final Bilingual? label;
  final bool isMe;
}

class FamilyTree {
  const FamilyTree({required this.id, required this.nodes, required this.couples, required this.children});

  final String id;
  final List<TreeNode> nodes;

  /// Супружеские пары: [мужчина/женщина, …].
  final List<(String, String)> couples;

  /// Ребёнок → родители (одна пара или один родитель).
  final Map<String, List<String>> children;

  TreeNode? node(String id) {
    for (final n in nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  TreeNode get me => nodes.firstWhere((n) => n.isMe);
}

class HorseColor {
  const HorseColor({
    required this.id,
    required this.name,
    required this.sampleImage,
    required this.images,
    required this.review,
  });

  final String id;
  final Bilingual name;
  final String sampleImage;
  final List<String> images;
  final ReviewStatus review;
}

class Relative {
  const Relative({required this.id, required this.name, required this.avatar, required this.review});

  final String id;
  final Bilingual name;
  final String avatar;
  final ReviewStatus review;
}

class Ustukan {
  const Ustukan({required this.id, required this.name, required this.image, required this.review});

  final String id;
  final Bilingual name;
  final String image;
  final ReviewStatus review;
}

class AgeName {
  const AgeName({required this.id, required this.name, required this.age, required this.review});

  final String id;
  final Bilingual name;
  final Bilingual age;
  final ReviewStatus review;
}

class Species {
  const Species({required this.id, required this.name, required this.ages, this.stages = const []});

  final String id;
  final Bilingual name;
  final List<AgeName> ages;

  /// Стадии роста по порядку (id возрастных названий) — «Вырасти животное», шкала (ТЗ 4.6 `stages`).
  final List<String> stages;
}
