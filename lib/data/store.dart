import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

class Profile {
  const Profile({required this.name, required this.avatar});

  final String name;
  final String avatar;
}

class AppSettings {
  const AppSettings({
    this.locale = 'ky',
    this.sound = true,
    this.haptics = true,
    this.simpleGraphics = false,
    this.perfPromptShown = false,
    this.role = Sex.male,
  });

  final String locale;
  final bool sound;

  /// Вибрация при ответах и перетаскивании; выключается в настройках.
  final bool haptics;
  final bool simpleGraphics;
  final bool perfPromptShown;

  /// Роль игрока в «Туугандар» (кадр 29): от неё зависит точка зрения в терминах.
  /// По умолчанию — парень; выбор сохраняется перед раундом (D17).
  final Sex role;

  AppSettings copyWith({
    String? locale,
    bool? sound,
    bool? haptics,
    bool? simpleGraphics,
    bool? perfPromptShown,
    Sex? role,
  }) => AppSettings(
    locale: locale ?? this.locale,
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    simpleGraphics: simpleGraphics ?? this.simpleGraphics,
    perfPromptShown: perfPromptShown ?? this.perfPromptShown,
    role: role ?? this.role,
  );
}

/// Результат списания за подсказку.
class HintCharge {
  const HintCharge({required this.balance, required this.charged});

  final int balance;

  /// false — эта подсказка уже была оплачена (повторный вызов не списывает второй раз).
  final bool charged;
}

class HintPurchase {
  const HintPurchase({required this.ts, required this.price, required this.game, required this.level});

  final DateTime ts;
  final int price;
  final GameId? game;
  final int? level;
}

/// Локальное хранилище прогресса (SQLite). Каждая операция, меняющая баланс,
/// — одна транзакция «журнал + баланс» (ТЗ 4.4: сохраняется сразу, без потерь при сбое).
class GameStore {
  GameStore(this._db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _now;

  /// Точка для тестов: вызывается внутри транзакции перед фиксацией — бросок
  /// исключения имитирует сбой (убийство процесса) посреди операции.
  @visibleForTesting
  Future<void> Function(String point)? faultInjector;

  String _ts() => _now().toUtc().toIso8601String();

  Future<void> _fault(String point) async {
    final f = faultInjector;
    if (f != null) await f(point);
  }

  // ── профиль и настройки ─────────────────────────────────────────────────

  Future<Profile?> loadProfile() async {
    final rows = await _db.query('profile', where: 'id = 1');
    if (rows.isEmpty) return null;
    return Profile(name: rows.first['name']! as String, avatar: rows.first['avatar']! as String);
  }

  Future<void> saveProfile(Profile p) => _db.insert('profile', {
    'id': 1,
    'name': p.name,
    'avatar': p.avatar,
    'created_at': _ts(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<AppSettings> loadSettings() async {
    final rows = await _db.query('settings');
    final m = {for (final r in rows) r['key']! as String: r['value']! as String};
    const d = AppSettings();
    return AppSettings(
      locale: m['locale'] ?? d.locale,
      sound: (m['sound'] ?? '1') == '1',
      haptics: (m['haptics'] ?? '1') == '1',
      simpleGraphics: (m['simple_graphics'] ?? '0') == '1',
      perfPromptShown: (m['perf_prompt_shown'] ?? '0') == '1',
      role: m['role'] == 'f' ? Sex.female : Sex.male,
    );
  }

  Future<void> saveSettings(AppSettings s) async {
    final batch = _db.batch();
    for (final e in {
      'locale': s.locale,
      'sound': s.sound ? '1' : '0',
      'haptics': s.haptics ? '1' : '0',
      'simple_graphics': s.simpleGraphics ? '1' : '0',
      'perf_prompt_shown': s.perfPromptShown ? '1' : '0',
      'role': s.role == Sex.female ? 'f' : 'm',
    }.entries) {
      batch.insert('settings', {'key': e.key, 'value': e.value}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  // ── кошелёк ─────────────────────────────────────────────────────────────

  Future<int> balance() async => _balance(_db);

  Future<int> _balance(DatabaseExecutor ex) async {
    final rows = await ex.query('wallet', columns: ['balance'], where: 'id = 1');
    return rows.first['balance']! as int;
  }

  /// Записывает операцию, если такой ещё не было; возвращает false для повтора.
  Future<bool> _ledger(
    DatabaseExecutor ex, {
    required LedgerReason reason,
    required int delta,
    required String roundId,
    required String ref,
    GameId? game,
    int? level,
  }) async {
    final existing = await ex.query(
      'ledger',
      columns: ['id'],
      where: 'reason = ? AND round_id = ? AND ref = ?',
      whereArgs: [reason.id, roundId, ref],
    );
    if (existing.isNotEmpty) return false;
    final current = await _balance(ex);
    final next = applyToBalance(current, delta);
    await ex.insert('ledger', {
      'ts': _ts(),
      'delta': delta,
      'reason': reason.id,
      'game': game?.id,
      'level': level,
      'round_id': roundId,
      'ref': ref,
    });
    await ex.update('wallet', {'balance': next}, where: 'id = 1');
    return true;
  }

  /// Списание за подсказку: один раз на (раунд, слот), только если хватает очков.
  /// Вызывается после того, как подсказка показана (ASSUMPTIONS A-04).
  Future<HintCharge> chargeHint({
    required String roundId,
    required int slot,
    required int price,
    required GameId game,
    required int level,
  }) {
    return _db.transaction((txn) async {
      final charged = await _ledger(
        txn,
        reason: LedgerReason.hint,
        delta: -price,
        roundId: roundId,
        ref: 'slot:$slot',
        game: game,
        level: level,
      );
      await _fault('hint');
      return HintCharge(balance: await _balance(txn), charged: charged);
    });
  }

  Future<List<HintPurchase>> hintPurchases() async {
    final rows = await _db.query('ledger', where: 'reason = ?', whereArgs: [LedgerReason.hint.id], orderBy: 'id');
    return [
      for (final r in rows)
        HintPurchase(
          ts: DateTime.parse(r['ts']! as String),
          price: -(r['delta']! as int),
          game: GameId.tryParse(r['game'] as String?),
          level: r['level'] as int?,
        ),
    ];
  }

  // ── ответы и раунды ─────────────────────────────────────────────────────

  /// Всё, что меняется после одного ответа, — одной транзакцией: очки, бонус
  /// скорости, запись в списке ошибок (ТЗ 4.4: «после каждого ответа»).
  Future<int> commitAnswer({
    required String roundId,
    required GameId game,
    required int level,
    required int slot,
    required int points,
    int speedBonus = 0,
    MistakeChange mistake = const MistakeNoop(),
  }) {
    return _db.transaction((txn) async {
      if (points > 0) {
        await _ledger(
          txn,
          reason: LedgerReason.answer,
          delta: points,
          roundId: roundId,
          ref: 'slot:$slot',
          game: game,
          level: level,
        );
      }
      if (speedBonus > 0) {
        await _ledger(
          txn,
          reason: LedgerReason.speedBonus,
          delta: speedBonus,
          roundId: roundId,
          ref: 'slot:$slot',
          game: game,
          level: level,
        );
      }
      await _applyMistake(txn, mistake);
      await _fault('answer');
      return _balance(txn);
    });
  }

  /// Бонус внутри раунда (полностью верное блюдо).
  Future<int> creditDishBonus({
    required String roundId,
    required int dishIndex,
    required int points,
    required GameId game,
    required int level,
  }) {
    return _db.transaction((txn) async {
      await _ledger(
        txn,
        reason: LedgerReason.dishBonus,
        delta: points,
        roundId: roundId,
        ref: 'dish:$dishIndex',
        game: game,
        level: level,
      );
      return _balance(txn);
    });
  }

  /// Отдельная запись ошибки (например, блюдо целиком по A-14).
  Future<void> applyMistake(MistakeChange change) => _db.transaction((txn) => _applyMistake(txn, change));

  Future<void> _applyMistake(DatabaseExecutor ex, MistakeChange change) async {
    switch (change) {
      case MistakeUpsert(:final entry):
        await ex.insert('mistakes', {
          'question_id': entry.questionId,
          'game': entry.game.id,
          'level': entry.level,
          'mistakes_count': entry.mistakesCount,
          'correct_streak': entry.correctStreak,
          'last_answer_at': entry.lastAnswerAt.toUtc().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      case MistakeRemove(:final questionId):
        await ex.delete('mistakes', where: 'question_id = ?', whereArgs: [questionId]);
      case MistakeNoop():
        break;
    }
  }

  Future<List<MistakeEntry>> loadMistakes({GameId? game, int? level}) async {
    final where = <String>[];
    final args = <Object>[];
    if (game != null) {
      where.add('game = ?');
      args.add(game.id);
    }
    if (level != null) {
      where.add('level = ?');
      args.add(level);
    }
    final rows = await _db.query('mistakes', where: where.isEmpty ? null : where.join(' AND '), whereArgs: args);
    return [
      for (final r in rows)
        if (GameId.tryParse(r['game'] as String?) case final g?)
          MistakeEntry(
            questionId: r['question_id']! as String,
            game: g,
            level: r['level']! as int,
            mistakesCount: r['mistakes_count']! as int,
            correctStreak: r['correct_streak']! as int,
            lastAnswerAt: DateTime.parse(r['last_answer_at']! as String),
          ),
    ];
  }

  Future<List<LevelRecord>> loadLevels() async {
    final rows = await _db.query('level_progress');
    return [
      for (final r in rows)
        if (GameId.tryParse(r['game'] as String?) case final g?)
          LevelRecord(
            game: g,
            level: r['level']! as int,
            passed: r['passed'] == 1,
            bonusAwarded: r['bonus_awarded'] == 1,
            bestCorrect: r['best_correct']! as int,
            bestScore: r['best_score']! as int,
            plays: r['plays']! as int,
            bestTotal: r['best_total']! as int,
          ),
    ];
  }

  /// Конец раунда: запись уровня, бонус за первое прохождение и новые части юрты —
  /// одной транзакцией. Бонус идемпотентен по (игра, уровень): дважды не начислится (ТЗ 4.2).
  Future<int> commitRoundEnd({
    required LevelRecord record,
    required int levelBonus,
    Set<YurtPart> newParts = const {},
  }) {
    return _db.transaction((txn) async {
      await txn.insert('level_progress', {
        'game': record.game.id,
        'level': record.level,
        'passed': record.passed ? 1 : 0,
        'bonus_awarded': record.bonusAwarded ? 1 : 0,
        'best_correct': record.bestCorrect,
        'best_score': record.bestScore,
        'plays': record.plays,
        'best_total': record.bestTotal,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (levelBonus > 0) {
        await _ledger(
          txn,
          reason: LedgerReason.levelBonus,
          delta: levelBonus,
          roundId: 'level',
          ref: '${record.game.id}#${record.level}',
          game: record.game,
          level: record.level,
        );
      }
      for (final p in newParts) {
        await txn.insert('yurt_parts', {'part': p.id, 'earned_at': _ts()}, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await _fault('round_end');
      return _balance(txn);
    });
  }

  Future<Set<YurtPart>> loadYurt() async {
    final rows = await _db.query('yurt_parts');
    return {for (final r in rows) ?YurtPart.tryParse(r['part'] as String?)};
  }

  // ── задание дня и испытание (ДОП) ──────────────────────────────────────

  Future<DailyState> loadDaily() async {
    final r = (await _db.query('daily_state', where: 'id = 1')).first;
    return DailyState(
      lastDay: r['last_date'] as String?,
      streakDays: r['streak_days']! as int,
      rewardDay: r['reward_date'] as String?,
    );
  }

  /// Итог задания дня: награда (+25 за 5/5, D24) и серия — одной транзакцией. Награда
  /// идемпотентна по дню (UNIQUE журнала): дважды за день не начислится (ТЗ 4.8).
  Future<int> completeDaily({required String day, required DailyCompletion completion}) {
    return _db.transaction((txn) async {
      if (completion.total > 0) {
        await _ledger(txn, reason: LedgerReason.daily, delta: completion.total, roundId: 'daily', ref: day);
      }
      await txn.update('daily_state', {
        'last_date': completion.state.lastDay,
        'streak_days': completion.state.streakDays,
        'reward_date': completion.state.rewardDay,
      }, where: 'id = 1');
      return _balance(txn);
    });
  }

  /// Попытка испытания; при сдаче — түндүк (ТЗ 4.8). Пересдача не ограничена.
  Future<void> recordExam({required int correct, required bool passed, Set<YurtPart> newParts = const {}}) {
    return _db.transaction((txn) async {
      await txn.insert('exam_attempts', {'ts': _ts(), 'correct': correct, 'passed': passed ? 1 : 0});
      for (final p in newParts) {
        await txn.insert('yurt_parts', {'part': p.id, 'earned_at': _ts()}, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<bool> examEverPassed() async => (await _db.query('exam_attempts', where: 'passed = 1', limit: 1)).isNotEmpty;

  /// Сброс прогресса (ТЗ 4.2, A-09): баланс, журнал, уровни, ошибки, юрта, задание дня,
  /// экзамен. Профиль и настройки остаются.
  Future<void> resetProgress() => _db.transaction((txn) async {
    for (final t in ['ledger', 'level_progress', 'mistakes', 'yurt_parts', 'exam_attempts']) {
      await txn.delete(t);
    }
    await txn.update('wallet', {'balance': 0}, where: 'id = 1');
    await txn.update('daily_state', {'last_date': null, 'streak_days': 0, 'reward_date': null}, where: 'id = 1');
  });
}
