-- Билерман — схема PostgreSQL.
-- Перенос локальной SQLite-схемы (lib/data/database.dart, v2) на сервер:
--   * прогресс хранится по игрокам (players) вместо одиночной строки id = 1;
--   * контент из assets/content/*.json разложен по таблицам (seed_content.sql).
-- Правила те же, что в приложении: баланс — кэш суммы журнала, CHECK не даёт уйти
-- в минус, UNIQUE(reason, round_id, ref) делает начисления идемпотентными (ТЗ 4.2, 4.4).

SET client_min_messages = warning;
DROP SCHEMA IF EXISTS bilerman CASCADE;
CREATE SCHEMA bilerman;
SET search_path = bilerman;

-- ── Перечисления ──────────────────────────────────────────────────────────────

CREATE TYPE review_status   AS ENUM ('needs_expert', 'approved');
CREATE TYPE sex             AS ENUM ('male', 'female');
CREATE TYPE kinship_category AS ENUM ('blood', 'marriage', 'inter_family');
CREATE TYPE chechen_mode    AS ENUM ('makal', 'tabyshmak');
CREATE TYPE assemble_kind   AS ENUM ('tree', 'proverb');
CREATE TYPE ledger_reason   AS ENUM
  ('answer', 'speed_bonus', 'dish_bonus', 'level_bonus', 'hint', 'daily', 'exam');

-- ── Справочник игр и юрты ─────────────────────────────────────────────────────

-- Части юрты в порядке сборки (game_config.json → yurt).
CREATE TABLE yurt_parts (
  id         TEXT PRIMARY KEY,
  sort_order SMALLINT NOT NULL UNIQUE
);

CREATE TABLE games (
  id          TEXT PRIMARY KEY,
  sort_order  SMALLINT NOT NULL UNIQUE,
  name        TEXT NOT NULL,             -- название одинаково на обоих языках
  subtitle_ky TEXT NOT NULL,
  subtitle_ru TEXT NOT NULL,
  yurt_part   TEXT NOT NULL UNIQUE REFERENCES yurt_parts(id)
);

-- ── Контент: справочники ──────────────────────────────────────────────────────

CREATE TABLE kinship_terms (
  id       TEXT PRIMARY KEY,
  name_ky  TEXT NOT NULL,
  name_ru  TEXT NOT NULL,
  category kinship_category NOT NULL,
  review   review_status NOT NULL DEFAULT 'needs_expert'
);

CREATE TABLE glossary (
  id      SERIAL PRIMARY KEY,
  term_ky TEXT NOT NULL,
  term_ru TEXT NOT NULL,
  UNIQUE (term_ky, term_ru)
);

-- Родословные деревья «Туугандар»: узлы, супружеские пары, связи ребёнок → родитель.
CREATE TABLE family_trees (
  id TEXT PRIMARY KEY
);

CREATE TABLE tree_nodes (
  tree_id  TEXT NOT NULL REFERENCES family_trees(id) ON DELETE CASCADE,
  node_id  TEXT NOT NULL,
  sex      sex NOT NULL,
  gen      SMALLINT NOT NULL,          -- 0 — поколение игрока, −1 — родители…
  col      NUMERIC(4, 1) NOT NULL,     -- колонка для раскладки
  label_ky TEXT,
  label_ru TEXT,
  is_me    BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (tree_id, node_id),
  CHECK ((label_ky IS NULL) = (label_ru IS NULL))
);
-- В каждом дереве ровно один «я» (уникальность; наличие проверяет seed).
CREATE UNIQUE INDEX tree_nodes_one_me ON tree_nodes(tree_id) WHERE is_me;

CREATE TABLE tree_couples (
  tree_id    TEXT NOT NULL,
  husband_id TEXT NOT NULL,
  wife_id    TEXT NOT NULL,
  PRIMARY KEY (tree_id, husband_id, wife_id),
  FOREIGN KEY (tree_id, husband_id) REFERENCES tree_nodes(tree_id, node_id) ON DELETE CASCADE,
  FOREIGN KEY (tree_id, wife_id)    REFERENCES tree_nodes(tree_id, node_id) ON DELETE CASCADE
);

CREATE TABLE tree_parents (
  tree_id   TEXT NOT NULL,
  child_id  TEXT NOT NULL,
  parent_id TEXT NOT NULL,
  PRIMARY KEY (tree_id, child_id, parent_id),
  FOREIGN KEY (tree_id, child_id)  REFERENCES tree_nodes(tree_id, node_id) ON DELETE CASCADE,
  FOREIGN KEY (tree_id, parent_id) REFERENCES tree_nodes(tree_id, node_id) ON DELETE CASCADE,
  CHECK (child_id <> parent_id)
);

CREATE TABLE horse_colors (
  id           TEXT PRIMARY KEY,
  name_ky      TEXT NOT NULL,
  name_ru      TEXT NOT NULL,
  sample_image TEXT NOT NULL,
  review       review_status NOT NULL DEFAULT 'needs_expert'
);

CREATE TABLE horse_color_images (
  color_id TEXT NOT NULL REFERENCES horse_colors(id) ON DELETE CASCADE,
  pos      SMALLINT NOT NULL,
  image    TEXT NOT NULL,
  PRIMARY KEY (color_id, pos)
);

CREATE TABLE relatives (
  id      TEXT PRIMARY KEY,
  name_ky TEXT NOT NULL,
  name_ru TEXT NOT NULL,
  avatar  TEXT NOT NULL,
  review  review_status NOT NULL DEFAULT 'needs_expert'
);

CREATE TABLE ustukans (
  id      TEXT PRIMARY KEY,
  name_ky TEXT NOT NULL,
  name_ru TEXT NOT NULL,
  image   TEXT NOT NULL,
  review  review_status NOT NULL DEFAULT 'needs_expert'
);

-- Скот «Малчы»: виды, возрастные названия и порядок стадий роста.
CREATE TABLE species (
  id      TEXT PRIMARY KEY,
  name_ky TEXT NOT NULL,
  name_ru TEXT NOT NULL
);

CREATE TABLE age_names (
  id         TEXT PRIMARY KEY,
  species_id TEXT NOT NULL REFERENCES species(id) ON DELETE CASCADE,
  name_ky    TEXT NOT NULL,
  name_ru    TEXT NOT NULL,
  age_ky     TEXT NOT NULL,
  age_ru     TEXT NOT NULL,
  review     review_status NOT NULL DEFAULT 'needs_expert',
  UNIQUE (species_id, id)
);

CREATE TABLE species_stages (
  species_id  TEXT NOT NULL REFERENCES species(id) ON DELETE CASCADE,
  pos         SMALLINT NOT NULL,
  age_name_id TEXT NOT NULL,
  PRIMARY KEY (species_id, pos),
  UNIQUE (species_id, age_name_id),
  FOREIGN KEY (species_id, age_name_id) REFERENCES age_names(species_id, id)
);

-- ── Контент: задания ──────────────────────────────────────────────────────────

-- Вопросы с вариантами: Туугандар, Малчы, Чечен (ТЗ 4.6). Поля конкретной игры —
-- nullable, их согласованность с game проверяют CHECK.
CREATE TABLE questions (
  id             TEXT PRIMARY KEY,
  game           TEXT NOT NULL REFERENCES games(id),
  level          SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  prompt_ky      TEXT NOT NULL,
  prompt_ru      TEXT NOT NULL,
  correct_pos    SMALLINT NOT NULL,
  explanation_ky TEXT NOT NULL,
  explanation_ru TEXT NOT NULL,
  review         review_status NOT NULL DEFAULT 'needs_expert',
  -- Туугандар
  tree_id        TEXT,
  target_node    TEXT,
  perspective    sex,
  -- Малчы
  species_id     TEXT REFERENCES species(id),
  age_ky         TEXT,
  age_ru         TEXT,
  -- Чечен
  chechen_mode   chechen_mode,
  meaning_ru     TEXT,
  FOREIGN KEY (tree_id, target_node) REFERENCES tree_nodes(tree_id, node_id),
  CHECK (game IN ('tuugandar', 'malchy', 'chechen')),
  CHECK ((game = 'tuugandar') = (tree_id IS NOT NULL)),
  CHECK ((game = 'malchy')    = (species_id IS NOT NULL)),
  CHECK ((game = 'chechen')   = (chechen_mode IS NOT NULL))
);
CREATE INDEX questions_by_level ON questions(game, level);

CREATE TABLE question_options (
  question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  pos         SMALLINT NOT NULL,
  text        TEXT NOT NULL,
  PRIMARY KEY (question_id, pos)
);

-- Верный вариант должен существовать: отложенная проверка в конце транзакции,
-- чтобы вопрос и его варианты можно было вставлять в любом порядке.
CREATE FUNCTION check_question_correct() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM question_options o
                 WHERE o.question_id = NEW.id AND o.pos = NEW.correct_pos) THEN
    RAISE EXCEPTION 'question %: correct option % is missing', NEW.id, NEW.correct_pos;
  END IF;
  RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER questions_correct_exists
  AFTER INSERT OR UPDATE ON questions DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION check_question_correct();

-- Строки загадки «Табышмак»: открываются по одной (ТЗ 4.8).
CREATE TABLE question_lines (
  question_id TEXT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  pos         SMALLINT NOT NULL,
  line_ky     TEXT NOT NULL,
  line_ru     TEXT,
  PRIMARY KEY (question_id, pos)
);

-- «Жылкычы»: одна лошадь и загоны-варианты (масти).
CREATE TABLE horse_tasks (
  id             TEXT PRIMARY KEY,
  level          SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  image          TEXT NOT NULL,
  horse_color    TEXT NOT NULL REFERENCES horse_colors(id),
  explanation_ky TEXT NOT NULL,
  explanation_ru TEXT NOT NULL,
  review         review_status NOT NULL DEFAULT 'needs_expert'
);

CREATE TABLE horse_task_pens (
  task_id  TEXT NOT NULL REFERENCES horse_tasks(id) ON DELETE CASCADE,
  pos      SMALLINT NOT NULL,
  color_id TEXT NOT NULL REFERENCES horse_colors(id),
  PRIMARY KEY (task_id, pos),
  UNIQUE (task_id, color_id)
);

-- «Дасторкон»: места за столом, куски блюда и верные получатели каждого куска.
CREATE TABLE dastorkon_tasks (
  id             TEXT PRIMARY KEY,
  level          SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  situation_ky   TEXT,
  situation_ru   TEXT,
  region         TEXT,
  guest          TEXT REFERENCES relatives(id),   -- «Неожиданный гость» (ТЗ 4.8)
  guest_after    SMALLINT NOT NULL DEFAULT 0 CHECK (guest_after >= 0),
  explanation_ky TEXT NOT NULL,
  explanation_ru TEXT NOT NULL,
  review         review_status NOT NULL DEFAULT 'needs_expert'
);

CREATE TABLE dastorkon_seats (
  task_id     TEXT NOT NULL REFERENCES dastorkon_tasks(id) ON DELETE CASCADE,
  pos         SMALLINT NOT NULL,
  relative_id TEXT NOT NULL REFERENCES relatives(id),
  PRIMARY KEY (task_id, pos),
  UNIQUE (task_id, relative_id)
);

CREATE TABLE dastorkon_pieces (
  task_id    TEXT NOT NULL REFERENCES dastorkon_tasks(id) ON DELETE CASCADE,
  pos        SMALLINT NOT NULL,
  ustukan_id TEXT NOT NULL REFERENCES ustukans(id),
  note_ky    TEXT,
  note_ru    TEXT,
  PRIMARY KEY (task_id, pos)
);

CREATE TABLE dastorkon_recipients (
  task_id     TEXT NOT NULL,
  piece_pos   SMALLINT NOT NULL,
  relative_id TEXT NOT NULL REFERENCES relatives(id),
  PRIMARY KEY (task_id, piece_pos, relative_id),
  FOREIGN KEY (task_id, piece_pos) REFERENCES dastorkon_pieces(task_id, pos) ON DELETE CASCADE
);

-- Сборки («Собери дерево», «Собери пословицу»).
CREATE TABLE assemble_tasks (
  id             TEXT PRIMARY KEY,
  kind           assemble_kind NOT NULL,
  level          SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  prompt_ky      TEXT NOT NULL,
  prompt_ru      TEXT NOT NULL,
  explanation_ky TEXT NOT NULL,
  explanation_ru TEXT NOT NULL,
  note_ky        TEXT,
  note_ru        TEXT
);

CREATE TABLE assemble_slots (
  task_id  TEXT NOT NULL REFERENCES assemble_tasks(id) ON DELETE CASCADE,
  pos      SMALLINT NOT NULL,
  label_ky TEXT NOT NULL,
  label_ru TEXT NOT NULL,
  portrait TEXT,
  solution TEXT NOT NULL,      -- плашка, которая должна оказаться в этом месте
  PRIMARY KEY (task_id, pos)
);

CREATE TABLE assemble_tiles (
  task_id TEXT NOT NULL REFERENCES assemble_tasks(id) ON DELETE CASCADE,
  pos     SMALLINT NOT NULL,
  text_ky TEXT NOT NULL,
  text_ru TEXT NOT NULL,
  PRIMARY KEY (task_id, pos)
);

-- ── Игроки и прогресс ─────────────────────────────────────────────────────────

CREATE TABLE players (
  id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name       TEXT NOT NULL CHECK (length(btrim(name)) > 0),
  avatar     TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Настройки — отдельными колонками вместо key/value: типы и значения по умолчанию
-- те же, что у AppSettings.
CREATE TABLE player_settings (
  player_id          BIGINT PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  locale             TEXT NOT NULL DEFAULT 'ky' CHECK (locale IN ('ky', 'ru')),
  sound              BOOLEAN NOT NULL DEFAULT TRUE,
  simple_graphics    BOOLEAN NOT NULL DEFAULT FALSE,
  perf_prompt_shown  BOOLEAN NOT NULL DEFAULT FALSE,
  role               sex NOT NULL DEFAULT 'male'
);

-- Баланс — кэш суммы ledger; CHECK — вторая линия защиты от минуса (ТЗ 4.2).
CREATE TABLE wallets (
  player_id BIGINT PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  balance   INTEGER NOT NULL DEFAULT 0 CHECK (balance >= 0)
);

-- Журнал всех начислений и списаний; UNIQUE делает операции идемпотентными:
-- повтор той же покупки подсказки или того же бонуса не проходит (ТЗ 4.4).
CREATE TABLE ledger (
  id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  player_id BIGINT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  ts        TIMESTAMPTZ NOT NULL DEFAULT now(),
  delta     INTEGER NOT NULL CHECK (delta <> 0),
  reason    ledger_reason NOT NULL,
  game      TEXT REFERENCES games(id),
  level     SMALLINT CHECK (level BETWEEN 1 AND 3),
  round_id  TEXT NOT NULL,
  ref       TEXT NOT NULL,
  UNIQUE (player_id, reason, round_id, ref),
  CHECK ((reason = 'hint') = (delta < 0))
);
CREATE INDEX ledger_by_player ON ledger(player_id, ts);

CREATE TABLE level_progress (
  player_id     BIGINT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  game          TEXT NOT NULL REFERENCES games(id),
  level         SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  passed        BOOLEAN NOT NULL DEFAULT FALSE,
  bonus_awarded BOOLEAN NOT NULL DEFAULT FALSE,
  best_correct  INTEGER NOT NULL DEFAULT 0 CHECK (best_correct >= 0),
  best_total    INTEGER NOT NULL DEFAULT 0 CHECK (best_total >= best_correct),
  best_score    INTEGER NOT NULL DEFAULT 0 CHECK (best_score >= 0),
  plays         INTEGER NOT NULL DEFAULT 0 CHECK (plays >= 0),
  PRIMARY KEY (player_id, game, level)
);

-- ТЗ 4.6: question_id, mistakes_count, correct_streak, last_answer_at (+ игра и уровень для выборки).
-- question_id без внешнего ключа: ошибки бывают по заданиям разных таблиц (вопрос, лошадь, блюдо).
CREATE TABLE mistakes (
  player_id      BIGINT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  question_id    TEXT NOT NULL,
  game           TEXT NOT NULL REFERENCES games(id),
  level          SMALLINT NOT NULL CHECK (level BETWEEN 1 AND 3),
  mistakes_count INTEGER NOT NULL CHECK (mistakes_count >= 0),
  correct_streak INTEGER NOT NULL CHECK (correct_streak >= 0),
  last_answer_at TIMESTAMPTZ NOT NULL,
  PRIMARY KEY (player_id, question_id)
);
CREATE INDEX mistakes_by_level ON mistakes(player_id, game, level);

CREATE TABLE player_yurt_parts (
  player_id BIGINT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  part      TEXT NOT NULL REFERENCES yurt_parts(id),
  earned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (player_id, part)
);

-- Задание дня (ДОП): дата последнего выполнения, серия дней, день награды за 5/5 (D24).
CREATE TABLE daily_state (
  player_id   BIGINT PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  last_date   DATE,
  streak_days INTEGER NOT NULL DEFAULT 0 CHECK (streak_days >= 0),
  reward_date DATE
);

CREATE TABLE exam_attempts (
  id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  player_id BIGINT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  ts        TIMESTAMPTZ NOT NULL DEFAULT now(),
  correct   INTEGER NOT NULL CHECK (correct >= 0),
  passed    BOOLEAN NOT NULL
);
CREATE INDEX exam_attempts_by_player ON exam_attempts(player_id, ts);

-- ── Логика ────────────────────────────────────────────────────────────────────

-- Новый игрок сразу получает настройки, кошелёк и состояние задания дня
-- (в SQLite это делали INSERT-ы миграции v1).
CREATE FUNCTION init_player() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO player_settings(player_id) VALUES (NEW.id);
  INSERT INTO wallets(player_id)         VALUES (NEW.id);
  INSERT INTO daily_state(player_id)     VALUES (NEW.id);
  RETURN NEW;
END $$;

CREATE TRIGGER players_init AFTER INSERT ON players
  FOR EACH ROW EXECUTE FUNCTION init_player();

-- Аналог GameStore._ledger: записывает операцию, если такой ещё не было, и меняет
-- баланс в той же транзакции. false — повтор; нехватка очков — ошибка CHECK.
CREATE FUNCTION apply_ledger(
  p_player BIGINT, p_reason ledger_reason, p_delta INTEGER,
  p_round TEXT, p_ref TEXT, p_game TEXT DEFAULT NULL, p_level SMALLINT DEFAULT NULL
) RETURNS BOOLEAN LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO ledger(player_id, reason, delta, round_id, ref, game, level)
  VALUES (p_player, p_reason, p_delta, p_round, p_ref, p_game, p_level)
  ON CONFLICT (player_id, reason, round_id, ref) DO NOTHING;
  IF NOT FOUND THEN RETURN FALSE; END IF;
  UPDATE wallets SET balance = balance + p_delta WHERE player_id = p_player;
  RETURN TRUE;
END $$;

-- Списание за подсказку: один раз на (раунд, слот). Возвращает новый баланс и
-- признак списания (false — эта подсказка уже оплачена).
CREATE FUNCTION charge_hint(
  p_player BIGINT, p_round TEXT, p_slot INTEGER, p_price INTEGER, p_game TEXT, p_level SMALLINT,
  OUT balance INTEGER, OUT charged BOOLEAN
) LANGUAGE plpgsql AS $$
BEGIN
  charged := apply_ledger(p_player, 'hint', -p_price, p_round, 'slot:' || p_slot, p_game, p_level);
  SELECT w.balance INTO balance FROM wallets w WHERE w.player_id = p_player;
END $$;

-- Сброс прогресса (ТЗ 4.2, A-09): профиль и настройки остаются.
CREATE FUNCTION reset_progress(p_player BIGINT) RETURNS VOID LANGUAGE sql AS $$
  DELETE FROM ledger            WHERE player_id = p_player;
  DELETE FROM level_progress    WHERE player_id = p_player;
  DELETE FROM mistakes          WHERE player_id = p_player;
  DELETE FROM player_yurt_parts WHERE player_id = p_player;
  DELETE FROM exam_attempts     WHERE player_id = p_player;
  UPDATE wallets SET balance = 0 WHERE player_id = p_player;
  UPDATE daily_state SET last_date = NULL, streak_days = 0, reward_date = NULL WHERE player_id = p_player;
$$;

-- ── Представления ─────────────────────────────────────────────────────────────

-- Сводка по игроку: баланс, пройденные уровни, части юрты, серия дней.
CREATE VIEW player_summary AS
SELECT p.id, p.name, p.avatar, w.balance,
       (SELECT count(*) FROM level_progress lp WHERE lp.player_id = p.id AND lp.passed) AS levels_passed,
       (SELECT count(*) FROM player_yurt_parts y WHERE y.player_id = p.id)              AS yurt_parts,
       (SELECT count(*) FROM mistakes m WHERE m.player_id = p.id)                       AS open_mistakes,
       d.streak_days,
       EXISTS (SELECT 1 FROM exam_attempts e WHERE e.player_id = p.id AND e.passed)     AS exam_passed
FROM players p
JOIN wallets w     ON w.player_id = p.id
JOIN daily_state d ON d.player_id = p.id;

-- Сверка кэша баланса с журналом: строк быть не должно.
CREATE VIEW wallet_mismatch AS
SELECT w.player_id, w.balance, COALESCE(sum(l.delta), 0) AS ledger_sum
FROM wallets w LEFT JOIN ledger l ON l.player_id = w.player_id
GROUP BY w.player_id, w.balance
HAVING w.balance <> COALESCE(sum(l.delta), 0);

-- Объём контента по играм и уровням (как отчёт validate_content).
CREATE VIEW content_volume AS
SELECT game, level, count(*) AS tasks FROM questions GROUP BY game, level
UNION ALL SELECT 'jylkychy', level, count(*) FROM horse_tasks GROUP BY level
UNION ALL SELECT 'dastorkon', level, count(*) FROM dastorkon_tasks GROUP BY level;
