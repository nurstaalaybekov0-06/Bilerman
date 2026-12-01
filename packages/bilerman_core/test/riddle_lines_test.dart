import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'content_test.dart' show encode, fixture, parse;
import 'helpers.dart';

/// Загадка-фикстура (независима от настоящего контента).
Map<String, Object?> riddle({Object? lines = const ['Бир строка', 'Эки строка', 'Үч строка', 'Төрт строка']}) => {
  'id': 'ch-r1',
  'game': 'chechen',
  'level': 1,
  'mode': 'tabyshmak',
  'prompt_ky': 'Табышмак',
  'prompt_ru': 'Загадка',
  'meaning_ru': 'Отгадка — а',
  'options': ['а', 'б', 'в', 'г'],
  'correct': 0,
  'explanation_ky': '…',
  'explanation_ru': '…',
  'lines': ?lines,
};

void main() {
  final c = realConfig();

  test('REQ-4.8-37: очки по строкам — 20, 15, 10, дальше не меньше 10 (из конфига)', () {
    expect([for (var i = 1; i <= 5; i++) riddleLinePoints(c.chechenRiddleLines, i)], [20, 15, 10, 10, 10]);
  });

  test('REQ-4.8-37: строки открываются через равные промежутки внутри таймера 30 с', () {
    const limit = Duration(seconds: 30);
    int at(int ms) => riddleLinesShown(
      elapsed: Duration(milliseconds: ms),
      limit: limit,
      lines: 4,
    );
    expect(riddleLineInterval(limit: limit, lines: 4), const Duration(milliseconds: 7500));
    expect(
      [at(0), at(7499), at(7500), at(14999), at(15000), at(22500), at(29999), at(30000)],
      [1, 1, 2, 2, 3, 4, 4, 4],
    );
    expect(riddleLinesShown(elapsed: const Duration(seconds: 20), limit: limit, lines: 1), 1);
  });

  test('REQ-4.8-37 / D33: база 20/15/10 по строкам умножается на серию и заменяет бонус за скорость', () {
    final s = RoundSession(RoundRules.standard(c, timed: true));
    // Быстрый ответ (< 10 с) по первой строке: 20, без +5 за скорость.
    final r1 = s.answer(0, correct: true, elapsed: const Duration(seconds: 2), linesShown: 1);
    expect((r1.totalPoints, r1.basePoints, r1.speedBonus), (20, 20, 0), reason: 'без +5 за скорость');
    final r2 = s.answer(1, correct: true, elapsed: const Duration(seconds: 16), linesShown: 3);
    expect((r2.totalPoints, r2.speedBonus), (10, 0));
    // Третий верный подряд — ×1,5 ко всей базе строк: 15 × 1,5 = 23 (округление вверх, как у 10 × 1,5).
    final r3 = s.answer(2, correct: true, elapsed: const Duration(seconds: 9), linesShown: 2);
    expect((r3.multiplier, r3.basePoints, r3.speedBonus, r3.totalPoints), (1.5, 23, 0, 23));
    // Обычный вопрос того же раунда (без строк) — по-прежнему 10 + бонус за скорость.
    final r4 = s.answer(3, correct: true, elapsed: const Duration(seconds: 2));
    expect(r4.speedBonus, c.chechenSpeedBonus.points);
    // Время вышло — неверно, ноль очков.
    final r5 = s.answer(4, correct: true, elapsed: const Duration(seconds: 30), linesShown: 4);
    expect((r5.correct, r5.totalPoints), (false, 0));
  });

  test('REQ-4.8-37: смена чисел в конфиге меняет очки по строкам', () {
    final changed = configWith('chechen.riddle_lines', {'first_line_points': 30, 'step': 10, 'min_points': 5});
    expect([for (var i = 1; i <= 4; i++) riddleLinePoints(changed.chechenRiddleLines, i)], [30, 20, 10, 5]);
    final s = RoundSession(RoundRules.standard(changed, timed: true));
    expect(s.answer(0, correct: true, elapsed: Duration.zero, linesShown: 1).totalPoints, 30);
  });

  group('REQ-4.6-18: поле lines в контенте', () {
    ContentBundle withRiddle(Map<String, Object?> r) {
      final f = fixture();
      f[ContentFiles.forGame(GameId.chechen)]!.add(r);
      return parse(encode(f));
    }

    test('загадка со строками разбирается', () {
      final b = withRiddle(riddle());
      expect(b.issues.where((i) => i.isError), isEmpty, reason: b.issues.join('\n'));
      final q = b.games[GameId.chechen]!.tasks.whereType<OptionQuestion>().firstWhere((q) => q.id == 'ch-r1');
      expect((q.byLines, q.lines!.length), (true, 4));
    });

    test('одна строка или пустая строка — ошибка', () {
      expect(
        withRiddle(riddle(lines: ['одна'])).issues.where((i) => i.isError && i.path.endsWith('lines')),
        isNotEmpty,
      );
      expect(
        withRiddle(riddle(lines: ['а', ' '])).issues.where((i) => i.isError && i.path.endsWith('lines')),
        isNotEmpty,
      );
    });

    test('строки у пословицы — ошибка; загадка без строк — обычная', () {
      final makal = {...riddle(), 'mode': 'makal', 'prompt_ky': 'Эмгек ___.'};
      expect(withRiddle(makal).issues.where((i) => i.isError && i.path.endsWith('lines')), isNotEmpty);
      final plain = withRiddle(riddle(lines: null));
      final q = plain.games[GameId.chechen]!.tasks.whereType<OptionQuestion>().firstWhere((q) => q.id == 'ch-r1');
      expect(q.byLines, isFalse);
    });

    test('lines_ru — перевод строк для русского интерфейса (кадр 35)', () {
      final b = withRiddle({
        ...riddle(lines: ['Бир', 'Эки']),
        'lines_ru': ['Один', 'Два'],
      });
      expect(b.issues.where((i) => i.isError), isEmpty, reason: b.issues.join('\n'));
      final q = b.games[GameId.chechen]!.tasks.whereType<OptionQuestion>().firstWhere((q) => q.id == 'ch-r1');
      expect(q.linesOf('ru'), ['Один', 'Два']);
      expect(q.linesOf('ky'), ['Бир', 'Эки']);
      final untranslated = withRiddle(riddle(lines: ['Бир', 'Эки']));
      final plain = untranslated.games[GameId.chechen]!.tasks.whereType<OptionQuestion>().firstWhere(
        (q) => q.id == 'ch-r1',
      );
      expect(plain.linesOf('ru'), ['Бир', 'Эки']);
    });

    test('lines_ru другой длины или без lines — ошибка', () {
      bool bad(Map<String, Object?> r) => withRiddle(r).issues.any((i) => i.isError && i.path.endsWith('lines_ru'));
      expect(
        bad({
          ...riddle(lines: ['Бир', 'Эки']),
          'lines_ru': ['Один'],
        }),
        isTrue,
      );
      expect(
        bad({
          ...riddle(lines: null),
          'lines_ru': ['Один', 'Два'],
        }),
        isTrue,
      );
    });
  });
}
