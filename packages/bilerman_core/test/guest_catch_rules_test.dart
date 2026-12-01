import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

DastorkonTask dish({String? guest, int after = 1}) => DastorkonTask(
  id: 'd',
  level: 2,
  ustukans: const ['bash', 'tosh', 'jambash', 'kuymulchak'],
  seats: const ['chong_ata', 'chong_ene', 'ata', 'ene', 'kelin', 'kuyoo_bala'],
  correctRecipients: const [
    {'tayake'},
    {'kuyoo_bala'},
    {'chong_ata'},
    {'ene'},
  ],
  explanation: const Bilingual('e', 'e'),
  review: ReviewStatus.needsExpert,
  guest: guest,
  guestAfter: after,
);

void main() {
  group('REQ-4.8-39: предварительная раздача (core)', () {
    test('гость садится после guest_after кусков; отдать ему раньше нельзя', () {
      final h = HeldDistribution(dish(guest: 'tayake', after: 2), const [0, 1, 2, 3]);
      expect(h.seats, isNot(contains('tayake')));
      expect(h.give(0, 'tayake'), isFalse);
      expect(h.give(0, 'chong_ata'), isTrue);
      expect(h.guestArrived, isFalse);
      expect(h.give(1, 'ene'), isTrue);
      expect((h.guestArrived, h.seats.last), (true, 'tayake'));
      // Переложить к гостю; повтор того же — не действие.
      expect(h.give(0, 'tayake'), isTrue);
      expect(h.give(0, 'tayake'), isFalse);
      expect(h.heldAt(0), 'tayake');
    });

    test('guest_after = 0 — гость сразу; подтвердить можно, когда разложено всё; чужой кусок — нельзя', () {
      final h = HeldDistribution(dish(guest: 'tayake', after: 0), const [4, 5, 6, 7]);
      expect(h.guestArrived, isTrue);
      expect(h.give(0, 'ata'), isFalse, reason: 'кусок не из этого блюда');
      for (final s in [4, 5, 6]) {
        h.give(s, 'ata');
      }
      expect(h.complete, isFalse);
      h.give(7, 'ata');
      expect(h.complete, isTrue);
    });
  });

  test('REQ-4.8-38: поимка лошади (core) — без брожения все пойманы; с брожением — после касания', () {
    final off = CatchState(active: false);
    expect(off.isCaught(3), isTrue);
    expect(off.catchHorse(3), isFalse);
    final on = CatchState(active: true);
    expect(on.isCaught(3), isFalse);
    expect(on.catchHorse(3), isTrue);
    expect(on.catchHorse(3), isFalse, reason: 'повторная поимка — не событие');
    expect((on.isCaught(3), on.isCaught(4)), (true, false));
  });
}
