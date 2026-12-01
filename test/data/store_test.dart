import 'dart:io';

import 'package:bilerman/data/database.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('bilerman_db');
    path = '${dir.path}/test.db';
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<(Database, GameStore)> open() async {
    final db = await openBilermanDatabase(factory: databaseFactoryFfi, path: path);
    return (db, GameStore(db, clock: () => DateTime.utc(2026, 10, 1, 12)));
  }

  /// Закрыть и открыть заново — имитация перезапуска приложения.
  Future<GameStore> reopen(Database db) async {
    await db.close();
    return (await open()).$2;
  }

  test('REQ-4.6-03 / REQ-4.6-16: схема v1 содержит все таблицы ТЗ 4.6', () async {
    final (db, _) = await open();
    final tables = {
      for (final r in await db.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'")) r['name'],
    };
    expect(
      tables,
      containsAll([
        'profile',
        'settings',
        'wallet',
        'ledger',
        'level_progress',
        'mistakes',
        'yurt_parts',
        'daily_state',
      ]),
    );
    final cols = {for (final r in await db.rawQuery('PRAGMA table_info(mistakes)')) r['name']};
    expect(cols, containsAll(['question_id', 'mistakes_count', 'correct_streak', 'last_answer_at']));
    expect(await db.getVersion(), schemaVersion);
    await db.close();
  });

  test('REQ-4.2-02: профиль (имя, аватар) хранится локально и переживает перезапуск', () async {
    final (db, store) = await open();
    expect(await store.loadProfile(), isNull);
    await store.saveProfile(const Profile(name: 'Айбек', avatar: 'horse'));
    final again = await reopen(db);
    final p = await again.loadProfile();
    expect((p!.name, p.avatar), ('Айбек', 'horse'));
  });

  test('REQ-4.2-23: настройки сохраняются', () async {
    final (db, store) = await open();
    await store.saveSettings(const AppSettings(locale: 'ru', sound: false, simpleGraphics: true));
    final s = await (await reopen(db)).loadSettings();
    expect((s.locale, s.sound, s.simpleGraphics), ('ru', false, true));
  });

  group('баланс', () {
    test('REQ-4.4-05 / REQ-4.2-10: начисление за ответ сохраняется сразу и переживает перезапуск', () async {
      final (db, store) = await open();
      expect(
        await store.commitAnswer(roundId: 'r1', game: GameId.tuugandar, level: 1, slot: 0, points: 15, speedBonus: 5),
        20,
      );
      expect(await (await reopen(db)).balance(), 20);
    });

    test('повтор того же ответа не начисляет второй раз', () async {
      final (_, store) = await open();
      await store.commitAnswer(roundId: 'r1', game: GameId.malchy, level: 1, slot: 3, points: 10);
      await store.commitAnswer(roundId: 'r1', game: GameId.malchy, level: 1, slot: 3, points: 10);
      expect(await store.balance(), 10);
    });

    test('REQ-4.4-06 / REQ-4.2-11: подсказка списывается один раз — повторный вызов не списывает', () async {
      final (_, store) = await open();
      await store.commitAnswer(roundId: 'r0', game: GameId.chechen, level: 1, slot: 0, points: 50);
      final first = await store.chargeHint(roundId: 'r1', slot: 2, price: 20, game: GameId.chechen, level: 1);
      final second = await store.chargeHint(roundId: 'r1', slot: 2, price: 20, game: GameId.chechen, level: 1);
      expect((first.charged, first.balance), (true, 30));
      expect((second.charged, second.balance), (false, 30));
      expect(await store.hintPurchases(), hasLength(1));
    });

    test('REQ-4.2-17: подсказка при нехватке очков отклоняется, баланс не уходит в минус', () async {
      final (_, store) = await open();
      await store.commitAnswer(roundId: 'r0', game: GameId.chechen, level: 1, slot: 0, points: 10);
      await expectLater(
        store.chargeHint(roundId: 'r1', slot: 0, price: 20, game: GameId.chechen, level: 1),
        throwsA(isA<InsufficientBalance>()),
      );
      expect(await store.balance(), 10);
      expect(await store.hintPurchases(), isEmpty);
    });

    test('REQ-4.4-06: сбой посреди покупки подсказки — очки не теряются', () async {
      final (db, store) = await open();
      await store.commitAnswer(roundId: 'r0', game: GameId.tuugandar, level: 1, slot: 0, points: 40);
      store.faultInjector = (point) async {
        if (point == 'hint') throw const FileSystemException('сбой');
      };
      await expectLater(
        store.chargeHint(roundId: 'r1', slot: 1, price: 20, game: GameId.tuugandar, level: 1),
        throwsA(isA<FileSystemException>()),
      );
      final again = await reopen(db);
      expect(await again.balance(), 40);
      expect(await again.hintPurchases(), isEmpty);
    });

    test('REQ-4.2-17: CHECK в БД не даёт балансу стать отрицательным даже в обход кода', () async {
      final (db, _) = await open();
      await expectLater(db.update('wallet', {'balance': -1}), throwsA(isA<DatabaseException>()));
    });
  });

  group('уровни и бонусы', () {
    test('REQ-4.2-09: бонус за уровень начисляется один раз даже при повторном вызове', () async {
      final (db, store) = await open();
      const rec = LevelRecord(
        game: GameId.jylkychy,
        level: 2,
        passed: true,
        bonusAwarded: true,
        bestCorrect: 8,
        plays: 1,
      );
      expect(await store.commitRoundEnd(record: rec, levelBonus: 100), 100);
      expect(await store.commitRoundEnd(record: rec, levelBonus: 100), 100);
      final again = await reopen(db);
      expect((await again.loadLevels()).single, rec);
    });

    test('REQ-4.2-21: части юрты сохраняются', () async {
      final (db, store) = await open();
      const rec = LevelRecord(game: GameId.tuugandar, level: 3, passed: true, bonusAwarded: true);
      await store.commitRoundEnd(record: rec, levelBonus: 150, newParts: {YurtPart.kerege});
      expect(await (await reopen(db)).loadYurt(), {YurtPart.kerege});
    });

    test('REQ-4.4-02: сбой в конце раунда — ни уровня, ни бонуса (транзакция откатывается)', () async {
      final (_, store) = await open();
      store.faultInjector = (p) async {
        if (p == 'round_end') throw StateError('kill');
      };
      const rec = LevelRecord(game: GameId.malchy, level: 1, passed: true, bonusAwarded: true);
      await expectLater(store.commitRoundEnd(record: rec, levelBonus: 50), throwsStateError);
      expect(await store.loadLevels(), isEmpty);
      expect(await store.balance(), 0);
    });
  });

  group('список ошибок', () {
    final t = DateTime.utc(2026, 10, 1, 9);
    MistakeEntry e(String id, {int count = 1, int level = 1}) => MistakeEntry(
      questionId: id,
      game: GameId.tuugandar,
      level: level,
      mistakesCount: count,
      correctStreak: 0,
      lastAnswerAt: t,
    );

    test('REQ-4.4-07: ответ и ошибка сохраняются одной транзакцией и переживают перезапуск', () async {
      final (db, store) = await open();
      await store.commitAnswer(
        roundId: 'r1',
        game: GameId.tuugandar,
        level: 1,
        slot: 0,
        points: 0,
        mistake: MistakeUpsert(e('q1')),
      );
      final again = await reopen(db);
      expect(await again.loadMistakes(game: GameId.tuugandar, level: 1), [e('q1')]);
    });

    test('REQ-4.8-10: удаление из списка', () async {
      final (_, store) = await open();
      await store.applyMistake(MistakeUpsert(e('q1')));
      await store.applyMistake(const MistakeRemove('q1'));
      expect(await store.loadMistakes(), isEmpty);
    });

    test('выборка по игре и уровню', () async {
      final (_, store) = await open();
      await store.applyMistake(MistakeUpsert(e('q1')));
      await store.applyMistake(MistakeUpsert(e('q2', level: 2)));
      expect([for (final m in await store.loadMistakes(game: GameId.tuugandar, level: 2)) m.questionId], ['q2']);
    });
  });

  test('REQ-4.2-23: сброс прогресса обнуляет баланс, уровни, ошибки и юрту; профиль и настройки остаются', () async {
    final (db, store) = await open();
    await store.saveProfile(const Profile(name: 'Айбек', avatar: 'horse'));
    await store.saveSettings(const AppSettings(locale: 'ru'));
    await store.commitAnswer(roundId: 'r1', game: GameId.malchy, level: 1, slot: 0, points: 10);
    await store.commitRoundEnd(
      record: const LevelRecord(game: GameId.malchy, level: 1, passed: true, bonusAwarded: true),
      levelBonus: 50,
      newParts: {YurtPart.uuk},
    );
    await store.applyMistake(
      MistakeUpsert(
        MistakeEntry(
          questionId: 'q',
          game: GameId.malchy,
          level: 1,
          mistakesCount: 1,
          correctStreak: 0,
          lastAnswerAt: DateTime.utc(2026),
        ),
      ),
    );
    await store.resetProgress();
    final again = await reopen(db);
    expect(await again.balance(), 0);
    expect(await again.loadLevels(), isEmpty);
    expect(await again.loadMistakes(), isEmpty);
    expect(await again.loadYurt(), isEmpty);
    expect((await again.loadProfile())!.name, 'Айбек');
    expect((await again.loadSettings()).locale, 'ru');
    // После сброса бонус за уровень можно получить снова.
    await again.commitRoundEnd(
      record: const LevelRecord(game: GameId.malchy, level: 1, passed: true, bonusAwarded: true),
      levelBonus: 50,
    );
    expect(await again.balance(), 50);
  });

  test('миграция v1 → v2: прогресс и серия дней сохраняются, новые поля пустые', () async {
    // База первой версии приложения (до редизайна).
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          for (final sql in migrations.first) {
            await db.execute(sql);
          }
        },
      ),
    );
    await v1.insert('level_progress', {'game': 'malchy', 'level': 1, 'passed': 1, 'best_correct': 8, 'plays': 2});
    await v1.update('daily_state', {'last_date': '2026-09-30', 'streak_days': 4}, where: 'id = 1');
    await v1.close();

    final (db, store) = await open();
    expect(await db.getVersion(), schemaVersion);
    final r = (await store.loadLevels()).single;
    expect((r.passed, r.bestCorrect, r.plays, r.bestTotal), (true, 8, 2, 0));
    final d = await store.loadDaily();
    expect((d.lastDay, d.streakDays, d.rewardDay), ('2026-09-30', 4, null));
  });

  group('задание дня и испытание', () {
    test(
      'REQ-4.6-04 / D24: награда за день (+25 за 5/5) начисляется один раз, серия и день награды сохраняются',
      () async {
        final (db, store) = await open();
        final config = GameConfig.fromJsonString(File('assets/config/game_config.json').readAsStringSync());
        final done = completeDaily(
          config: config,
          state: await store.loadDaily(),
          day: '2026-10-01',
          correct: 5,
          total: 5,
        );
        expect(await store.completeDaily(day: '2026-10-01', completion: done), 25);
        expect(
          await store.completeDaily(day: '2026-10-01', completion: done),
          25,
          reason: 'UNIQUE журнала по дню',
        );
        final again = await reopen(db);
        final st = await again.loadDaily();
        expect((st.lastDay, st.streakDays, st.rewardDay), ('2026-10-01', 1, '2026-10-01'));
        // Повтор в тот же день: награды нет, серия та же.
        final repeat = completeDaily(config: config, state: st, day: '2026-10-01', correct: 5, total: 5);
        expect(await again.completeDaily(day: '2026-10-01', completion: repeat), 25);
        expect((await again.loadDaily()).streakDays, 1);
      },
    );

    test('D41: лучший результат хранит знаменатель (миграция v2)', () async {
      final (db, store) = await open();
      await store.commitRoundEnd(
        record: const LevelRecord(
          game: GameId.dastorkon,
          level: 2,
          passed: true,
          bestCorrect: 6,
          bestTotal: 8,
          plays: 1,
        ),
        levelBonus: 0,
      );
      final r = (await (await reopen(db)).loadLevels()).single;
      expect((r.bestCorrect, r.bestTotal), (6, 8));
    });

    test('REQ-4.8-30: сдача испытания даёт түндүк; попытки копятся', () async {
      final (_, store) = await open();
      await store.recordExam(correct: 9, passed: false);
      expect(await store.examEverPassed(), isFalse);
      await store.recordExam(correct: 13, passed: true, newParts: {YurtPart.tunduk});
      expect(await store.examEverPassed(), isTrue);
      expect(await store.loadYurt(), {YurtPart.tunduk});
    });
  });
}
