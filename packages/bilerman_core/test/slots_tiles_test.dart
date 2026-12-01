import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'content_test.dart' show encode, fixture, parse;
import 'helpers.dart';
import 'placement_test.dart' show realContent;

OptionQuestion withExtra(OptionQuestion q, {List<String>? slots, List<String>? tiles}) => OptionQuestion(
  id: q.id,
  game: q.game,
  level: q.level,
  prompt: q.prompt,
  options: q.options,
  correct: q.correct,
  explanation: q.explanation,
  review: q.review,
  treeId: q.treeId,
  target: q.target,
  mode: q.mode,
  meaningRu: q.meaningRu,
  slots: slots,
  tiles: tiles,
);

void main() {
  group('REQ-4.6-18: поле slots («Туугандар»)', () {
    ContentBundle withSlots(Object slots) {
      final f = fixture();
      f[ContentFiles.forGame(GameId.tuugandar)]!.first['slots'] = slots;
      return parse(encode(f));
    }

    test('узлы дерева разбираются; «Сен», чужой узел, повтор — ошибки', () {
      final ok = withSlots(['uncle', 'mom']);
      expect(ok.issues.where((i) => i.isError), isEmpty, reason: ok.issues.join('\n'));
      expect((ok.games[GameId.tuugandar]!.tasks.single as OptionQuestion).slots, ['uncle', 'mom']);
      for (final bad in [
        ['me'],
        ['nobody'],
        ['uncle', 'uncle'],
      ]) {
        expect(withSlots(bad).issues.where((i) => i.isError && i.path.endsWith('slots')), isNotEmpty, reason: '$bad');
      }
    });

    test('REQ-4.8-32: slots ограничивают места «Собери дерево»', () {
      final b = realContent();
      final qs = b.games[GameId.tuugandar]!.tasks.whereType<OptionQuestion>().toList();
      // На L3 у деревьев по 3 места — для проверки ограничения порог мест снижен до 2.
      final base = (buildTreeTasks(
        questions: qs,
        trees: b.trees,
        level: 3,
        rng: rng(),
        minSlots: 2,
      )..sort((a, b) => b.slots.length.compareTo(a.slots.length))).first;
      expect(base.slots.length, greaterThanOrEqualTo(3));
      final keep = base.slots.take(base.slots.length - 1).toList();
      final i = qs.indexWhere((q) => q.level == 3 && q.treeId == base.treeId);
      qs[i] = withExtra(qs[i], slots: keep);
      final limited = buildTreeTasks(
        questions: qs,
        trees: b.trees,
        level: 3,
        rng: rng(),
      ).firstWhere((t) => t.treeId == base.treeId);
      expect(limited.slots.toSet(), keep.toSet());
      expect(limited.tiles.length, keep.length);
    });
  });

  group('REQ-4.6-18: поле tiles («Чечен»)', () {
    ContentBundle withTiles(Object tiles, {String mode = 'makal'}) {
      final f = fixture();
      final q = f[ContentFiles.forGame(GameId.chechen)]!.first;
      q['prompt_ky'] = 'Эмгек түбү — ___ бар.';
      q['tiles'] = tiles;
      q['mode'] = mode;
      return parse(encode(f));
    }

    test('плашки должны составлять пословицу целиком, их ≥ 3, только у «Макал»', () {
      final ok = withTiles(['Эмгек түбү', '—', 'береке бар.']);
      expect(ok.issues.where((i) => i.isError), isEmpty, reason: ok.issues.join('\n'));
      bool bad(ContentBundle b) => b.issues.any((i) => i.isError && i.path.endsWith('tiles'));
      expect(bad(withTiles(['Эмгек', 'түбү', 'алтын бар.'])), isTrue, reason: 'не та пословица');
      expect(bad(withTiles(['Эмгек түбү —', 'береке бар.'])), isTrue, reason: 'меньше 3');
    });

    test('REQ-4.8-36: tiles задают плашки сборки', () {
      final q = OptionQuestion(
        id: 'p',
        game: GameId.chechen,
        level: 3,
        prompt: const Bilingual('Жети өлчөп, бир ___.', 'x'),
        options: const ['кес', 'ук', 'жат', 'ой'],
        correct: 0,
        explanation: const Bilingual('e', 'e'),
        review: ReviewStatus.needsExpert,
        mode: ChechenMode.makal,
        tiles: const ['Жети өлчөп,', 'бир', 'кес.'],
      );
      final t = proverbTasks(questions: [q], level: 3, rng: rng()).single;
      expect([for (final s in t.slots) t.answer[s]], ['Жети өлчөп,', 'бир', 'кес.']);
    });
  });
}
