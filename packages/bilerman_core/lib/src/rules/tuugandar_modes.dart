import '../content/models.dart';
import '../game_id.dart';

/// Режимы «Туугандар» (ТЗ 4.8, ДОП): обычный, обратный, «Собери дерево».
enum TuugandarMode {
  who('who'),
  find('find'),
  build('build');

  const TuugandarMode(this.id);
  final String id;
}

/// Сколько людей в самом «широком» поколении дерева: в обратном режиме узлы — кнопки
/// ответа, и на 360 dp они должны оставаться ≥ 48 dp (ТЗ 4.7).
int widestGeneration(FamilyTree t) {
  final byGen = <int, int>{};
  for (final n in t.nodes) {
    byGen[n.gen] = (byGen[n.gen] ?? 0) + 1;
  }
  return byGen.values.fold(0, (a, b) => a > b ? a : b);
}

/// Обратный режим: показан термин, игрок нажимает на человека (ТЗ 4.8).
/// Строится из обычных вопросов: варианты — узлы дерева (кроме «Сен» и узлов с тем же
/// термином по контенту — чтобы верный ответ был один), верный — выделенный узел.
List<OptionQuestion> reverseQuestions({
  required List<OptionQuestion> base,
  required Map<String, FamilyTree> trees,
  int maxPerGeneration = 5,
}) {
  // Термин каждого узла, известный по контенту: (дерево, узел) → термин.
  final known = <(String, String), String>{};
  for (final q in base) {
    if (q.treeId != null && q.target != null) known[(q.treeId!, q.target!)] = q.correctOption;
  }
  final out = <OptionQuestion>[];
  for (final q in base) {
    final tree = trees[q.treeId];
    if (tree == null || q.target == null || widestGeneration(tree) > maxPerGeneration) continue;
    final term = q.correctOption;
    final candidates = [
      for (final n in tree.nodes)
        if (!n.isMe && (n.id == q.target || known[(tree.id, n.id)] != term)) n.id,
    ];
    out.add(
      OptionQuestion(
        id: '${q.id}-find',
        game: GameId.tuugandar,
        level: q.level,
        // Сам вопрос («Даракта «…» кайсы?») строит интерфейс через l10n; здесь — только термин.
        prompt: Bilingual(term, term),
        options: candidates,
        correct: candidates.indexOf(q.target!),
        explanation: q.explanation,
        review: q.review,
        treeId: q.treeId,
        target: q.target,
        answerLabel: term,
      ),
    );
  }
  return out;
}

/// Вопросы «Туугандар» глазами выбранной роли: зеркальные деревья и отобранные вопросы.
class RoleView {
  const RoleView({required this.questions, required this.trees});

  /// Вопросы в исходном порядке; у переадресованных `treeId` указывает на зеркальное дерево.
  final List<OptionQuestion> questions;

  /// Исходные деревья и их зеркальные варианты (`<id>@m`, `<id>@f`).
  final Map<String, FamilyTree> trees;
}

/// Точка зрения игрока (ТЗ 4.8, REQ-4.8-33): раунд задаётся от лица выбранной роли —
/// «Сен» на дереве того пола, что выбрал игрок.
///
/// - Вопрос, где «Сен» уже нужного пола, остаётся как есть.
/// - Вопрос с полем `perspective` (термин зависит от того, кто говорит: карындаш/сиңди,
///   балдыз, бажа, кайни, абысын) задан для другой роли — в раунд не попадает; исключение —
///   [keep] (заранее выбранные задания дня и финала): они показываются как написаны.
/// - Остальные вопросы ролью не зависят (термин одинаков для парня и девушки) — их дерево
///   зеркалится: «Сен» меняет пол, а если у «Сен» есть супруг, он тоже меняет пол, и подписи
///   и пояснения про супруга переворачиваются («Аялың» ↔ «Күйөөң», «отец жены» ↔ «отец мужа»).
///
/// Номера вопросов не меняются: ошибки, прогресс и задание дня считаются как раньше.
RoleView questionsForRole({
  required List<OptionQuestion> questions,
  required Map<String, FamilyTree> trees,
  required Sex role,
  Set<String> keep = const {},
}) {
  final all = Map<String, FamilyTree>.of(trees);
  final out = <OptionQuestion>[];
  for (final q in questions) {
    final tree = trees[q.treeId];
    if (tree == null || !tree.nodes.any((n) => n.isMe) || tree.me.sex == role) {
      out.add(q);
      continue;
    }
    if (q.perspective != null) {
      if (keep.contains(q.id)) out.add(q);
      continue;
    }
    final mirrored = all.putIfAbsent(mirroredTreeId(tree.id, role), () => mirrorTree(tree, role));
    final married = _spouseOfMe(tree) != null;
    out.add(
      OptionQuestion(
        id: q.id,
        game: q.game,
        level: q.level,
        prompt: q.prompt,
        options: q.options,
        correct: q.correct,
        explanation: married ? _swapSpouse(q.explanation) : q.explanation,
        review: q.review,
        image: q.image,
        treeId: mirrored.id,
        target: q.target,
        species: q.species,
        age: q.age,
        mode: q.mode,
        meaningRu: q.meaningRu,
        answerLabel: q.answerLabel,
        perspective: q.perspective,
        lines: q.lines,
        linesRu: q.linesRu,
        slots: q.slots,
        tiles: q.tiles,
      ),
    );
  }
  return RoleView(questions: out, trees: all);
}

/// Набор вопросов режима «Туугандар» для роли (REQ-4.8-33): обычный или обратный ([reverse]).
///
/// Сначала — вопросы роли ([questionsForRole]). Если на каком-то уровне их меньше, чем нужно
/// на полный раунд ([roundSize]), уровень дополняется вопросами другой роли как они написаны
/// («Сен» своего пола; в обратном режиме это видно по чипу роли над деревом). Так выбор роли
/// не отнимает уровней: в обратном режиме на дереве может быть не больше 5 человек в поколении,
/// и на L2 у парня без дополнения осталось бы 4 вопроса при минимуме 5.
RoleView tuugandarQuestions({
  required List<OptionQuestion> base,
  required Map<String, FamilyTree> trees,
  required Sex role,
  required int roundSize,
  bool reverse = false,
  Set<String> keep = const {},
}) {
  final view = questionsForRole(questions: base, trees: trees, role: role, keep: keep);
  final chosen = reverse ? reverseQuestions(base: view.questions, trees: view.trees) : view.questions;
  final spare = reverse ? reverseQuestions(base: base, trees: trees) : base;
  final ids = {for (final q in chosen) q.id};
  final perLevel = <int, int>{};
  for (final q in chosen) {
    perLevel[q.level] = (perLevel[q.level] ?? 0) + 1;
  }
  final out = [...chosen];
  for (final q in spare) {
    if (ids.contains(q.id) || (perLevel[q.level] ?? 0) >= roundSize) continue;
    out.add(q);
    ids.add(q.id);
    perLevel[q.level] = (perLevel[q.level] ?? 0) + 1;
  }
  return RoleView(questions: out, trees: view.trees);
}

/// Номер зеркального дерева для роли.
String mirroredTreeId(String treeId, Sex role) => '$treeId@${role == Sex.male ? 'm' : 'f'}';

String? _spouseOfMe(FamilyTree t) {
  final me = t.me.id;
  for (final (a, b) in t.couples) {
    if (a == me) return b;
    if (b == me) return a;
  }
  return null;
}

/// Дерево, где «Сен» — [role], а супруг «Сен» (если есть) — противоположного пола.
/// Пара записывается как (мужчина, женщина) — порядок модели [FamilyTree.couples].
FamilyTree mirrorTree(FamilyTree t, Sex role) {
  final me = t.me.id;
  final spouse = _spouseOfMe(t);
  final other = role == Sex.male ? Sex.female : Sex.male;
  return FamilyTree(
    id: mirroredTreeId(t.id, role),
    nodes: [
      for (final n in t.nodes)
        TreeNode(
          id: n.id,
          sex: n.id == me
              ? role
              : n.id == spouse
              ? other
              : n.sex,
          gen: n.gen,
          col: n.col,
          label: spouse == null || n.label == null ? n.label : _swapSpouseLabel(n.label!),
          isMe: n.isMe,
        ),
    ],
    couples: [
      for (final (a, b) in t.couples)
        if ((a == me && b == spouse) || (a == spouse && b == me))
          role == Sex.male ? (me, spouse!) : (spouse!, me)
        else
          (a, b),
    ],
    children: t.children,
  );
}

/// Подписи-ориентиры супруга: «Аялың / Жена» ↔ «Күйөөң / Муж» и производные.
Bilingual _swapSpouseLabel(Bilingual b) => Bilingual(_swapKy(b.ky), switch (b.ru) {
  'Жена' => 'Муж',
  'Муж' => 'Жена',
  final ru => _swapRu(ru),
});

Bilingual _swapSpouse(Bilingual b) => Bilingual(_swapKy(b.ky), _swapRu(b.ru));

/// Кыргызские формы «твой супруг»: только с притяжательным «-ң» (не «аялы», не «күйөө бала»).
final _ky = RegExp('Аялыңдын|Күйөөңдүн|Аялың|Күйөөң');
const _kyPairs = {'Аялыңдын': 'Күйөөңдүн', 'Күйөөңдүн': 'Аялыңдын', 'Аялың': 'Күйөөң', 'Күйөөң': 'Аялың'};

String _swapKy(String s) => s.replaceAllMapped(_ky, (m) => _kyPairs[m[0]]!);

/// Русские: «отец/мать/брат/сестра жены» ↔ «… мужа» и названия родителей супруга.
/// «Муж дочери», «жена сына» не трогаются — это не супруг игрока.
final _ruSpouse = RegExp('(Отец|Мать|брат|сестра) (жены|мужа)');
final _ruInLaws = RegExp('тесть|тёща|свёкор|свекровь');
const _ruInLawPairs = {'тесть': 'свёкор', 'свёкор': 'тесть', 'тёща': 'свекровь', 'свекровь': 'тёща'};

String _swapRu(String s) => s
    .replaceAllMapped(_ruSpouse, (m) => '${m[1]} ${m[2] == 'жены' ? 'мужа' : 'жены'}')
    .replaceAllMapped(_ruInLaws, (m) => _ruInLawPairs[m[0]]!);
