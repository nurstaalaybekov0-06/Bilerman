import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'content_test.dart' show encode, fixture, parse;

/// Схема «Неожиданный гость» (ТЗ 4.8): поля guest / guest_after у «Всё блюдо».
void main() {
  ContentBundle withGuest(Map<String, Object?> patch, {int item = 1}) {
    final f = fixture();
    f[ContentFiles.relatives]!.add({'id': 'bala', 'name_ky': 'bala', 'name_ru': 'bala', 'avatar': 'r/bala.webp'});
    final task = f[ContentFiles.forGame(GameId.dastorkon)]![item]..addAll(patch);
    // Гость занимает одно из мест уровня (D43): за столом на одного меньше.
    if (patch.containsKey('guest')) (task['seats']! as List<Object?>).remove('ene');
    return parse(encode(f));
  }

  List<ContentIssue> errors(ContentBundle b, String field) =>
      b.issues.where((i) => i.isError && i.path.endsWith(field)).toList();

  test('REQ-4.8-39 / REQ-4.6-18: гость разбирается; верным получателем может быть гость', () {
    final b = withGuest({
      'guest': 'bala',
      'guest_after': 2,
      'correct_recipients': [
        ['bala'],
        ['chong_ata', 'tayake'],
        ['ata'],
        ['kelin'],
      ],
    });
    expect(b.issues.where((i) => i.isError), isEmpty, reason: b.issues.join('\n'));
    final t = b.games[GameId.dastorkon]!.tasks[1] as DastorkonTask;
    expect((t.hasGuest, t.guest, t.guestAfter), (true, 'bala', 2));
    expect(t.accepts(0, 'bala'), isTrue);
  });

  test('REQ-4.8-39: гость уже за столом, неизвестный, у одиночного куска, guest_after вне блюда — ошибки', () {
    expect(errors(withGuest({'guest': 'ata', 'guest_after': 1}), 'guest'), isNotEmpty);
    expect(errors(withGuest({'guest': 'nobody', 'guest_after': 1}), 'guest'), isNotEmpty);
    expect(errors(withGuest({'guest': 'bala', 'guest_after': 1}, item: 0), 'guest'), isNotEmpty);
    expect(errors(withGuest({'guest': 'bala', 'guest_after': 4}), 'guest_after'), isNotEmpty);
  });

  test('справки кусков блюда (piece_notes) — строки сводного листа, кадр 27', () {
    final notes = {
      'piece_notes_ky': ['a *', 'b *', 'c *', 'd *'],
      'piece_notes_ru': ['a', 'b', 'c', 'd'],
    };
    final b = withGuest(notes);
    expect(b.issues.where((i) => i.isError), isEmpty, reason: b.issues.join('\n'));
    final t = b.games[GameId.dastorkon]!.tasks[1] as DastorkonTask;
    expect((t.noteFor(2).ky, t.noteFor(2).ru), ('c *', 'c'));
    final plain = withGuest({}).games[GameId.dastorkon]!.tasks[1] as DastorkonTask;
    expect(plain.noteFor(0), same(plain.explanation));
    expect(
      errors(
        withGuest({
          ...notes,
          'piece_notes_ru': ['a'],
        }),
        'piece_notes_ky',
      ),
      isNotEmpty,
      reason: 'по справке на каждый кусок',
    );
  });

  test('REQ-4.8-39: без гостя получатель не за столом — по-прежнему ошибка', () {
    final b = withGuest({
      'correct_recipients': [
        ['bala'],
        ['chong_ata'],
        ['ata'],
        ['kelin'],
      ],
    });
    expect(errors(b, 'correct_recipients'), isNotEmpty);
  });
}
