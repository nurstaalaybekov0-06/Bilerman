#!/usr/bin/env bash
# Создаёт базу Билерман в PostgreSQL: схема + контент из assets/content.
# Использование: db/postgres/setup.sh [имя_базы]   (по умолчанию bilerman)
# Подключение — стандартными переменными PGHOST, PGPORT, PGUSER, PGPASSWORD.
set -euo pipefail

DB="${1:-bilerman}"
DIR="$(cd "$(dirname "$0")" && pwd)"

python3 "$DIR/build_seed.py"

if ! psql -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$DB'" | grep -q 1; then
  createdb -E UTF8 "$DB"
fi

psql -v ON_ERROR_STOP=1 -q -d "$DB" -f "$DIR/schema.sql"
psql -v ON_ERROR_STOP=1 -q -d "$DB" -f "$DIR/seed_content.sql"
psql -d "$DB" -c "SELECT * FROM bilerman.content_volume ORDER BY game, level"
