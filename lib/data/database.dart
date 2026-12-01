import 'package:sqflite/sqflite.dart';

/// Миграции схемы: индекс + 1 = номер версии. Только добавлять в конец,
/// уже выпущенные шаги не менять (ARCHITECTURE.md, ADR-001).
const List<List<String>> migrations = [
  // v1
  [
    '''CREATE TABLE profile(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      name TEXT NOT NULL,
      avatar TEXT NOT NULL,
      created_at TEXT NOT NULL)''',
    '''CREATE TABLE settings(
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL)''',
    // Баланс — кэш суммы ledger; CHECK — вторая линия защиты от минуса (ТЗ 4.2).
    '''CREATE TABLE wallet(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      balance INTEGER NOT NULL CHECK (balance >= 0))''',
    'INSERT INTO wallet(id, balance) VALUES (1, 0)',
    // Журнал всех начислений и списаний; UNIQUE делает операции идемпотентными:
    // повтор той же покупки подсказки или того же бонуса не проходит (ТЗ 4.4).
    '''CREATE TABLE ledger(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ts TEXT NOT NULL,
      delta INTEGER NOT NULL,
      reason TEXT NOT NULL,
      game TEXT,
      level INTEGER,
      round_id TEXT NOT NULL,
      ref TEXT NOT NULL,
      UNIQUE(reason, round_id, ref))''',
    '''CREATE TABLE level_progress(
      game TEXT NOT NULL,
      level INTEGER NOT NULL,
      passed INTEGER NOT NULL DEFAULT 0,
      bonus_awarded INTEGER NOT NULL DEFAULT 0,
      best_correct INTEGER NOT NULL DEFAULT 0,
      best_score INTEGER NOT NULL DEFAULT 0,
      plays INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (game, level))''',
    // ТЗ 4.6: question_id, mistakes_count, correct_streak, last_answer_at (+ игра и уровень для выборки).
    '''CREATE TABLE mistakes(
      question_id TEXT PRIMARY KEY,
      game TEXT NOT NULL,
      level INTEGER NOT NULL,
      mistakes_count INTEGER NOT NULL,
      correct_streak INTEGER NOT NULL,
      last_answer_at TEXT NOT NULL)''',
    'CREATE INDEX mistakes_by_level ON mistakes(game, level)',
    '''CREATE TABLE yurt_parts(
      part TEXT PRIMARY KEY,
      earned_at TEXT NOT NULL)''',
    // Задание дня (ДОП): дата последнего выполнения и серия дней.
    '''CREATE TABLE daily_state(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      last_date TEXT,
      streak_days INTEGER NOT NULL DEFAULT 0)''',
    'INSERT INTO daily_state(id, streak_days) VALUES (1, 0)',
    '''CREATE TABLE exam_attempts(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ts TEXT NOT NULL,
      correct INTEGER NOT NULL,
      passed INTEGER NOT NULL)''',
  ],
  // v2 — редизайн по макету: знаменатель лучшего результата (D41) и день награды за 5/5 (D24).
  [
    'ALTER TABLE level_progress ADD COLUMN best_total INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE daily_state ADD COLUMN reward_date TEXT',
  ],
];

int get schemaVersion => migrations.length;

Future<void> _migrate(Database db, int from, int to) async {
  final batch = db.batch();
  for (var v = from; v < to; v++) {
    for (final sql in migrations[v]) {
      batch.execute(sql);
    }
  }
  await batch.commit(noResult: true);
}

/// Открывает базу; [factory] подменяется в тестах (sqflite_common_ffi).
Future<Database> openBilermanDatabase({required DatabaseFactory factory, required String path}) {
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) => _migrate(db, 0, version),
      onUpgrade: (db, from, to) => _migrate(db, from, to),
    ),
  );
}
