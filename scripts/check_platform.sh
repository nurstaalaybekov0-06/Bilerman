#!/usr/bin/env bash
# REQ-4.5-01, REQ-4.5-02, REQ-4.5-04, REQ-4.4-01, REQ-6-01: платформа, ориентация, офлайн, без запрещённых пакетов.
set -u
fail=0
ok() { echo "✓ $1"; }
bad() { echo "✗ $1"; fail=1; }

grep -q 'minSdk = 26' android/app/build.gradle.kts && ok "Android minSdk = 26" || bad "minSdk 26 не задан явно"
# Минимальная iOS — 15.0: решение заказчика 2026-10-09 (в ТЗ — 13; docs/REDESIGN.md, «Расхождения»).
IOS_MIN=15.0
n=$(grep -c "IPHONEOS_DEPLOYMENT_TARGET = $IOS_MIN;" ios/Runner.xcodeproj/project.pbxproj)
other=$(grep 'IPHONEOS_DEPLOYMENT_TARGET' ios/Runner.xcodeproj/project.pbxproj | grep -vc "$IOS_MIN;")
[ "$n" -ge 3 ] && [ "$other" -eq 0 ] && ok "iOS deployment target $IOS_MIN" || bad "iOS deployment target не $IOS_MIN"
if [ -f ios/Podfile ]; then
  grep -q "^platform :ios, '$IOS_MIN'" ios/Podfile && ok "Podfile: platform :ios, '$IOS_MIN'" || bad "Podfile: нет platform :ios, '$IOS_MIN'"
fi
grep -q 'android:screenOrientation="portrait"' android/app/src/main/AndroidManifest.xml && ok "Android: только портрет" || bad "Android: ориентация не зафиксирована"
orient=$(sed -n '/<key>UISupportedInterfaceOrientations<\/key>/,/<\/array>/p' ios/Runner/Info.plist | grep -c '<string>')
[ "$orient" -eq 1 ] && grep -q UIInterfaceOrientationPortrait ios/Runner/Info.plist && ok "iOS: только портрет" || bad "iOS: лишние ориентации"
# INTERNET допустим только в debug/profile-манифестах (нужен для hot reload).
grep -q 'android.permission.INTERNET' android/app/src/main/AndroidManifest.xml && bad "INTERNET в основном манифесте" || ok "основной (release) манифест без INTERNET"
# Прямые зависимости: никаких сетевых, аналитических, рекламных SDK и покупок.
forbidden='^  (http|dio|firebase_[a-z_]*|google_mobile_ads|in_app_purchase|purchases_flutter|sentry[a-z_]*|amplitude[a-z_]*|mixpanel[a-z_]*|appmetrica[a-z_]*|connectivity_plus|google_fonts|cached_network_image|webview_flutter|url_launcher):'
found=$(sed -n '/^dependencies:/,/^dev_dependencies:/p' pubspec.yaml | grep -E "$forbidden" | tr -d ' :' | tr '\n' ' ')
[ -z "$found" ] && ok "прямые зависимости без сетевых, аналитических, рекламных пакетов" || bad "запрещённые пакеты: $found"
# Сетевые API в коде приложения (http транзитивно есть у audioplayers — ADR-002, но код его не вызывает).
net=$(grep -rnE "package:http/|HttpClient|UrlSource|NetworkImage|Image\.network|Socket\.connect" lib packages/bilerman_core/lib 2>/dev/null | grep -v '^lib/l10n/')
[ -z "$net" ] && ok "в коде нет сетевых вызовов" || bad "сетевые вызовы: $net"
exit $fail
