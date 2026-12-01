import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'placement_test.dart' show realContent;

void main() {
  final b = realContent();
  final base = b.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList();
  final byId = {for (final q in base) q.id: q};

  RoleView view(Sex role, {Set<String> keep = const {}}) =>
      questionsForRole(questions: base, trees: b.trees, role: role, keep: keep);

  for (final role in Sex.values) {
    group('роль ${role.name}', () {
      final v = view(role);

      test('REQ-4.8-33: «Сен» на каждом дереве раунда — выбранного пола', () {
        for (final q in v.questions) {
          expect(v.trees[q.treeId]!.me.sex, role, reason: '${q.id} → ${q.treeId}');
        }
      });

      test('REQ-4.8-33: вопросы, где термин зависит от того, кто говорит, — только своей роли', () {
        for (final q in base.where((q) => q.perspective != null)) {
          final kept = v.questions.any((x) => x.id == q.id);
          expect(kept, q.perspective == role, reason: q.id);
        }
      });

      test('Номера, варианты и верный ответ не меняются; уровни остаются играбельными', () {
        for (final q in v.questions) {
          final src = byId[q.id]!;
          expect((q.options, q.correct, q.target, q.level), (src.options, src.correct, src.target, src.level));
        }
        // Пулы уровней: 1 — 16, 2 — 13, 3 — 8 (раунд 10, минимум 5).
        final perLevel = {
          for (final lv in [1, 2, 3]) lv: v.questions.where((q) => q.level == lv).length,
        };
        expect(perLevel, {1: 16, 2: 13, 3: 8});
      });

      test('Зеркальное дерево: у «Сен» супруг противоположного пола, пара записана (мужчина, женщина)', () {
        for (final t in v.trees.values.where((t) => t.id.contains('@'))) {
          for (final (a, bb) in t.couples) {
            expect(t.node(a)!.sex, Sex.male, reason: '${t.id}: $a');
            expect(t.node(bb)!.sex, Sex.female, reason: '${t.id}: $bb');
          }
          // Структура не меняется: те же узлы, связи детей и родителей.
          final src = b.trees[t.id.split('@').first]!;
          expect([for (final n in t.nodes) n.id], [for (final n in src.nodes) n.id]);
          expect(t.children, src.children);
        }
      });

      test('Обратный режим строится из вопросов роли и находит людей на зеркальных деревьях', () {
        final r = reverseQuestions(base: v.questions, trees: v.trees);
        expect(r, isNotEmpty);
        for (final q in r) {
          expect(v.trees[q.treeId]!.me.sex, role);
          expect(q.options, contains(q.target));
        }
      });
    });
  }

  test('Семья супруга: подписи и пояснения переворачиваются так же, как в готовых вопросах контента', () {
    final f = view(Sex.female);
    // tg-023 «Отец жены — кайын ата (тесть)» у девушки — как tg-029 «Отец мужа — кайын ата (свёкор)».
    final q23 = f.questions.firstWhere((q) => q.id == 'tg-023');
    expect(q23.treeId, 'tree-wife-family@f');
    expect(q23.explanation.ky, byId['tg-029']!.explanation.ky);
    expect(q23.explanation.ru, byId['tg-029']!.explanation.ru);
    final q24 = f.questions.firstWhere((q) => q.id == 'tg-024');
    expect(q24.explanation.ru, byId['tg-030']!.explanation.ru);
    expect(f.questions.firstWhere((q) => q.id == 'tg-025').explanation.ru, 'Старший брат мужа — кайын ага.');
    final wifeNode = f.trees['tree-wife-family@f']!.node('wife')!;
    expect((wifeNode.sex, wifeNode.label!.ky, wifeNode.label!.ru), (Sex.male, 'Күйөөң', 'Муж'));

    final m = view(Sex.male);
    final q29 = m.questions.firstWhere((q) => q.id == 'tg-029');
    expect(q29.explanation.ru, byId['tg-023']!.explanation.ru);
    final aga = m.trees['tree-husband-family@m']!.node('husband_aga')!.label!;
    expect((aga.ky, aga.ru), ('Аялыңдын агасы', 'Старший брат жены'));
  });

  test('Пояснения про детей и родню не трогаются: «муж дочери» — не супруг игрока', () {
    final m = view(Sex.male);
    final q22 = m.questions.firstWhere((q) => q.id == 'tg-022');
    expect(q22.treeId, 'tree-children-f@m');
    expect(q22.explanation.ru, byId['tg-022']!.explanation.ru);
    expect(q22.explanation.ky, byId['tg-022']!.explanation.ky);
    final f = view(Sex.female);
    expect(f.questions.firstWhere((q) => q.id == 'tg-021').explanation.ru, byId['tg-021']!.explanation.ru);
  });

  test('Задание дня и финал: заранее выбранный вопрос другой роли остаётся, как написан', () {
    final v = view(Sex.female, keep: {'tg-011'});
    final q = v.questions.firstWhere((q) => q.id == 'tg-011');
    expect(q.treeId, 'tree-siblings-m');
    expect(view(Sex.female).questions.any((q) => q.id == 'tg-011'), isFalse);
  });

  test('Повторный вызов не плодит деревья и не портит исходный справочник', () {
    final v = view(Sex.female);
    final again = questionsForRole(questions: v.questions, trees: v.trees, role: Sex.female);
    expect(again.trees.length, v.trees.length);
    expect([for (final q in again.questions) q.treeId], [for (final q in v.questions) q.treeId]);
    expect(b.trees.keys.where((k) => k.contains('@')), isEmpty);
    expect(b.trees['tree-maternal']!.me.sex, Sex.male);
  });

  test('Обратный режим: роль не отнимает уровней — недостающие вопросы берутся у другой роли', () {
    String sizes(RoleView v) => [
      for (final lv in [1, 2, 3]) v.questions.where((q) => q.level == lv).length,
    ].join('/');
    final before = reverseQuestions(base: base, trees: b.trees);
    final beforeSizes = [
      for (final lv in [1, 2, 3]) before.where((q) => q.level == lv).length,
    ];
    for (final role in Sex.values) {
      final v = tuugandarQuestions(base: base, trees: b.trees, role: role, roundSize: 10, reverse: true);
      final now = [
        for (final lv in [1, 2, 3]) v.questions.where((q) => q.level == lv).length,
      ];
      for (var i = 0; i < 3; i++) {
        // Не меньше, чем было, и не меньше полного раунда, если вопросов хватало.
        expect(
          now[i],
          greaterThanOrEqualTo(beforeSizes[i] < 10 ? beforeSizes[i] : 10),
          reason: '${role.name} ${sizes(v)}',
        );
      }
      for (final q in v.questions) {
        expect(v.trees[q.treeId], isNotNull, reason: q.id);
        expect(q.options, contains(q.target));
      }
    }
    // У парня на L2 дополнено вопросами девушки (кайни, абысын) — с её деревом, как написаны.
    final m = tuugandarQuestions(base: base, trees: b.trees, role: Sex.male, roundSize: 10, reverse: true);
    final extra = m.questions.where((q) => m.trees[q.treeId]!.me.sex == Sex.female).map((q) => q.id).toSet();
    expect(extra, {'tg-031-find', 'tg-032-find'});
  });

  test('Обычный режим: своих вопросов хватает — чужие не подмешиваются', () {
    for (final role in Sex.values) {
      final v = tuugandarQuestions(base: base, trees: b.trees, role: role, roundSize: 10);
      for (final q in v.questions) {
        expect(v.trees[q.treeId]!.me.sex, role, reason: q.id);
      }
    }
  });
}
