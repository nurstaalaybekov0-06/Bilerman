import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

FamilyTree tree(String id, List<(String, int, bool)> nodes) => FamilyTree(
  id: id,
  nodes: [for (final (n, gen, me) in nodes) TreeNode(id: n, sex: Sex.male, gen: gen, col: 0, isMe: me)],
  couples: const [],
  children: const {},
);

OptionQuestion q(String id, String tree, String target, String term, List<String> other) => OptionQuestion(
  id: id,
  game: GameId.tuugandar,
  level: 1,
  prompt: const Bilingual('?', '?'),
  options: [term, ...other],
  correct: 0,
  explanation: const Bilingual('e', 'e'),
  review: ReviewStatus.needsExpert,
  treeId: tree,
  target: target,
);

void main() {
  final small = tree('t1', [('me', 0, true), ('a', -1, false), ('b', -1, false), ('c', 0, false)]);
  final wide = tree('t2', [for (var i = 0; i < 6; i++) ('n$i', 0, i == 0)]);

  test('REQ-4.8-31: обратный режим — варианты-узлы без «Сен», верный — выделенный человек', () {
    final r = reverseQuestions(
      base: [
        q('q1', 't1', 'a', 'Ата', ['Эне', 'Ага', 'Ини']),
      ],
      trees: {'t1': small},
    );
    expect(r.single.options, ['a', 'b', 'c']);
    expect(r.single.correctOption, 'a');
    // Фразу вопроса строит интерфейс через l10n (ревью Фазы 7); в данных — только термин.
    expect((r.single.prompt.ky, r.single.correctLabel), ('Ата', 'Ата'));
    expect(r.single.id, 'q1-find');
  });

  test('REQ-4.8-31: узел с тем же термином исключён — верный ответ один', () {
    final r = reverseQuestions(
      base: [
        q('q1', 't1', 'a', 'Таяке', ['Ага', 'Эже', 'Ини']),
        q('q2', 't1', 'b', 'Таяке', ['Ага', 'Эже', 'Ини']),
      ],
      trees: {'t1': small},
    );
    expect(r.first.options, ['a', 'c']);
  });

  test('REQ-4.7-02: широкие деревья (> 5 в поколении) в обратный режим не берутся — узлы ≥ 48 dp', () {
    expect(widestGeneration(wide), 6);
    expect(
      reverseQuestions(
        base: [
          q('q', 't2', 'n1', 'Ага', ['Эже', 'Ини', 'Уул']),
        ],
        trees: {'t2': wide},
      ),
      isEmpty,
    );
  });
}
