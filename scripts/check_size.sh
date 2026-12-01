#!/usr/bin/env bash
# REQ-4.5-05: размер установки не более 150 МБ.
# Запуск после `flutter build apk --release` (и, по желанию, `--split-per-abi`).
# Размер APK — верхняя оценка скачиваемого; установленный размер на устройстве
# (APK + данные + скомпилированный ART-код) меряется вручную (TP-16).
set -euo pipefail
cd "$(dirname "$0")/.."

LIMIT_MB=150
LIMIT=$((LIMIT_MB * 1024 * 1024))
dir=build/app/outputs/flutter-apk
shopt -s nullglob
apks=("$dir"/app-*release.apk)
if [ ${#apks[@]} -eq 0 ]; then
  echo "нет release-APK в $dir — сначала flutter build apk --release" >&2
  exit 2
fi

status=0
for apk in "${apks[@]}"; do
  size=$(stat -f%z "$apk" 2>/dev/null || stat -c%s "$apk")
  mb=$(awk "BEGIN { printf \"%.1f\", $size / 1048576 }")
  if [ "$size" -le "$LIMIT" ]; then
    echo "✓ $(basename "$apk"): $mb МБ ≤ $LIMIT_MB МБ"
  else
    echo "✗ $(basename "$apk"): $mb МБ > $LIMIT_MB МБ"
    status=1
  fi
done

# Из чего состоит: ассеты приложения по папкам (в APK — сжатые).
for d in assets/*/; do
  echo "  $(du -sk "$d" | cut -f1) КБ  $d"
done
exit $status
