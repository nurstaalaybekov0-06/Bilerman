#!/usr/bin/env bash
# Полная проверка шага (промпт §6.3). Красный verify — не коммитить (кроме правок только в docs).
set -uo pipefail
cd "$(dirname "$0")/.."

# Игры, контент которых ещё в работе (ASSUMPTIONS A-27). Список сокращается по фазам.
IN_PROGRESS="${IN_PROGRESS-}"

PY=.venv/bin/python
[ -x "$PY" ] || { python3 -m venv .venv && .venv/bin/pip install -q -r scripts/requirements.txt; }

results=()
run() {
  local name="$1"; shift
  echo; echo "━━ $name"
  if "$@"; then results+=("✓ $name"); else results+=("✗ $name"); fi
}


run "формат (dart format)"        bash -c 'dart format --output=none --set-exit-if-changed $(find lib test integration_test packages/bilerman_core -name "*.dart" -not -path "*/.dart_tool/*" -not -name "app_localizations*.dart" 2>/dev/null)'
run "l10n: генерация"             flutter gen-l10n
run "анализ (flutter analyze)"    flutter analyze --no-pub
run "анализ core (dart analyze)"  bash -c 'cd packages/bilerman_core && dart analyze --fatal-infos'
run "тесты core"                  bash -c 'cd packages/bilerman_core && dart test --reporter=failures-only'
# Фотосессия для сверки с макетом (тег review, test/design_review) — не проверка, а снимки: исключена.
run "тесты приложения"            flutter test --no-pub --reporter=failures-only --exclude-tags review
run "валидатор контента"          dart run bilerman_core:validate_content --allow-unavailable "$IN_PROGRESS"
run "бюджет изображений"          "$PY" scripts/check_assets.py
run "шрифты: ң ө ү"               "$PY" scripts/check_fonts.py
run "l10n: паритет ky/ru"         "$PY" scripts/check_l10n.py
run "платформа и офлайн"          bash scripts/check_platform.sh
run "трассировка (trace_check)"   dart run bilerman_core:trace_check --write

echo; echo "━━ ИТОГ"
fail=0
for r in "${results[@]}"; do echo "$r"; [[ $r == ✗* ]] && fail=1; done
[ $fail -eq 0 ] && echo "VERIFY: ЗЕЛЁНЫЙ" || echo "VERIFY: КРАСНЫЙ"
exit $fail
