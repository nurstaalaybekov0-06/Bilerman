# База данных Билерман на PostgreSQL

Серверная версия локальной SQLite-схемы (`lib/data/database.dart`, v2) и всего контента
из `assets/content/`. Всё лежит в схеме `bilerman`.

## Установка

```sh
# Postgres.app: добавить его bin в PATH
export PATH="/Applications/Postgres.app/Contents/Versions/latest/bin:$PATH"
db/postgres/setup.sh            # создаст базу bilerman (или: setup.sh <имя_базы>)
```

Скрипт пересобирает `seed_content.sql` из JSON, затем пересоздаёт схему `bilerman` (старые данные
в ней удаляются) и загружает контент. После правки контента достаточно запустить его ещё раз.

## Файлы

| Файл | Что внутри |
|---|---|
| `schema.sql` | таблицы, ограничения, функции, представления |
| `build_seed.py` | генератор `seed_content.sql` из `assets/content/*.json`, `game_config.json`, l10n |
| `seed_content.sql` | сгенерированный контент (не править вручную) |
| `setup.sh` | создание базы и загрузка |

## Таблицы

**Контент.** `games`, `yurt_parts`; справочники `kinship_terms`, `glossary`, `family_trees` →
`tree_nodes`, `tree_couples`, `tree_parents`; `horse_colors` → `horse_color_images`; `relatives`,
`ustukans`; `species` → `age_names`, `species_stages`.
Задания: `questions` → `question_options`, `question_lines` (Туугандар, Малчы, Чечен);
`horse_tasks` → `horse_task_pens` (Жылкычы); `dastorkon_tasks` → `dastorkon_seats`,
`dastorkon_pieces` → `dastorkon_recipients` (Дасторкон); `assemble_tasks` → `assemble_slots`,
`assemble_tiles` (сборки).

**Игроки.** В SQLite профиль один (`id = 1`), здесь — много игроков: `players`, и всё остальное
привязано к `player_id`: `player_settings`, `wallets`, `ledger`, `level_progress`, `mistakes`,
`player_yurt_parts`, `daily_state`, `exam_attempts`. Настройки, кошелёк и состояние задания дня
создаются триггером при добавлении игрока.

## Правила, перенесённые из приложения

- Баланс меняется только через `apply_ledger(...)`: запись в журнал и изменение `wallets` в одной транзакции.
  Повтор той же операции (`UNIQUE(player_id, reason, round_id, ref)`) возвращает `false` и не начисляет второй раз.
- `CHECK (balance >= 0)`: если очков на подсказку не хватает, `charge_hint(...)` завершается ошибкой.
- `reset_progress(player_id)` сбрасывает прогресс, профиль и настройки остаются.
- `wallet_mismatch`: строки появляются, только если кэш баланса разошёлся с журналом.
- `player_summary`: сводка по игроку; `content_volume`: число заданий по играм и уровням.

```sql
SET search_path = bilerman;
INSERT INTO players(name, avatar) VALUES ('Айбек', 'a1') RETURNING id;      -- 1
SELECT apply_ledger(1, 'answer', 10, 'round-1', 'slot:0', 'malchy', 1::smallint);
SELECT * FROM charge_hint(1, 'round-1', 1, 20, 'malchy', 1::smallint);      -- ошибка: 10 < 20
SELECT * FROM player_summary;
```
