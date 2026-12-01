# Трассировка требований

Обновляется на каждом шаге; в Фазе 1 таблицу будет проверять `scripts/trace_check` (ищет ID требований в именах тестов).
Статус: `—` не начато · `⏳` в работе · `✅` проверено (доказательство в колонке) · `⚠️` частично · `❌` не выполнено · `🖐` только ручная проверка (`TEST_PROTOCOL.md`).

| ID | Пр. | Фаза | Доказательство (тест / файл:строка / скрипт) | Статус |
|---|---|---|---|---|
| REQ-4.1-01 | ОСН | 1–2 | тесты: screens_golden_test.dart | ✅ |
| REQ-4.1-02 | ОСН | 1–2 | тесты: acceptance_test.dart, option_round_test.dart, round_flow_test.dart ; все 5 игр — с главного экрана; все уровни проходятся, за 3 уровня — часть юрты (acceptance_test); исключение — «Чечен» L3 без контента | ✅ |
| REQ-4.2-01 | ОСН | 1–2 | тесты: screens_golden_test.dart | ✅ |
| REQ-4.2-02 | ОСН | 1–2 | тесты: store_test.dart, screens_golden_test.dart | ✅ |
| REQ-4.2-03 | ОСН | 1–2 | тесты: screens_golden_test.dart, round_flow_test.dart; скрипт: check_l10n.py | ✅ |
| REQ-4.2-04 | ОСН | 1–2 | тесты: progress_test.dart, screens_golden_test.dart | ✅ |
| REQ-4.2-05 | ОСН | 1–2 | тесты: round_session_test.dart, option_round_test.dart | ✅ |
| REQ-4.2-06 | ОСН | 1–2 | тесты: round_session_test.dart, option_round_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-07 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.2-08 | ОСН | 1–2 | тесты: progress_test.dart | ✅ |
| REQ-4.2-09 | ОСН | 1–2 | тесты: progress_test.dart, store_test.dart, option_round_test.dart | ✅ |
| REQ-4.2-10 | ОСН | 1–2 | тесты: store_test.dart | ✅ |
| REQ-4.2-11 | ОСН | 1–2 | тесты: store_test.dart | ✅ |
| REQ-4.2-12 | ОСН | 1–2 | тесты: hints_rng_test.dart | ✅ |
| REQ-4.2-13 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.2-14 | ОСН | 1–2 | тесты: round_session_test.dart, option_round_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-15 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.2-16 | ОСН | 1–2 | тесты: round_session_test.dart, option_round_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-17 | ОСН | 1–2 | тесты: progress_test.dart, store_test.dart, option_round_test.dart | ✅ |
| REQ-4.2-18 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.2-19 | ОСН | 1–2 | тесты: screens_golden_test.dart, drag_games_test.dart, round_flow_test.dart ; игры с вариантами — пояснение после ответа; «Жылкычы»/«Дасторкон» — пояснение / итог табуна и блюда | ✅ |
| REQ-4.2-20 | ОСН | 1–2 | тесты: round_session_test.dart, screens_golden_test.dart | ✅ |
| REQ-4.2-21 | ОСН | 1–2 | тесты: config_test.dart, progress_test.dart, store_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-22 | ОСН | 1–2 | тесты: progress_test.dart | ✅ |
| REQ-4.2-23 | ОСН | 1–2 | тесты: store_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-24 | ОСН | 1–2 | тесты: hints_rng_test.dart, round_flow_test.dart | ✅ |
| REQ-4.2-25 | ДОП | 5 | тесты: phase5_modes_test.dart | ✅ |
| REQ-4.2-26 | ОСН | 1–2 | тесты: hints_rng_test.dart, phase3_test.dart | ✅ |
| REQ-4.2-27 | ОСН | 4 | тесты: hints_rng_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.2-28 | ОСН | 4 | тесты: hints_rng_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.2-29 | ДОП | 5 | тесты: hints_rng_test.dart, placement_round_test.dart | ✅ |
| REQ-4.2-30 | ОСН | 1–2 | тесты: config_test.dart, option_round_test.dart | ✅ |
| REQ-4.3-01 | ОСН | 1–2 | тесты: screens_golden_test.dart | ✅ |
| REQ-4.3-02 | ОСН | 1–2 | тесты: content_test.dart ; объём не набран — отчёт валидатора | ❌ |
| REQ-4.3-03 | ОСН | 1–2 | ; категория термина сверяется с уровнем (предупреждение валидатора); верность — эксперт (CR-10, CR-12) | ⏳ |
| REQ-4.3-04 | ОСН | 4 | тесты: screens_golden_test.dart, drag_games_test.dart | ✅ |
| REQ-4.3-05 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.3-06 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.3-07 | ОСН | 4 | тесты: drag_games_test.dart, wander_test.dart | ✅ |
| REQ-4.3-08 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.3-09 | ОСН | 4 | тесты: drag_rounds_test.dart, jylkychy_juice_test.dart ; анимация входа/вызов звука — тест; слышимость — TP-11 | ⏳ |
| REQ-4.3-10 | ОСН | 4 | тесты: drag_rounds_test.dart, drag_games_test.dart, jylkychy_juice_test.dart | ✅ |
| REQ-4.3-11 | ОСН | 4 | тесты: explain_fx_test.dart ; L1 — шторка; табун — итог табуна (Q9) | ✅ |
| REQ-4.3-12 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.3-13 | ОСН | 4 | тесты: content_test.dart ; 6 мастей × 1 изображение из макета — отступление от ТЗ (3) принято пользователем 2026-10-09 | ✅ |
| REQ-4.3-14 | ОСН | 4 | ; эксперт (CR-02, CR-16) | ⏳ |
| REQ-4.3-15 | ОСН | 3 | тесты: screens_golden_test.dart, phase3_test.dart | ✅ |
| REQ-4.3-16 | ОСН | 3 | тесты: content_test.dart ; 5 видов в справочнике; полнота и верность — эксперт (CR-13) | ⏳ |
| REQ-4.3-17 | ОСН | 3 | тесты: screens_golden_test.dart, phase3_test.dart ; «Макал» работает; «Табышмак» без контента (0 загадок) | ⏳ |
| REQ-4.3-18 | ОСН | 3 | тесты: round_session_test.dart, round_timer_test.dart, screens_golden_test.dart, phase3_test.dart | ✅ |
| REQ-4.3-19 | ОСН | 3 | тесты: round_session_test.dart, phase3_test.dart | ✅ |
| REQ-4.3-20 | ОСН | 3 | тесты: round_session_test.dart, phase3_test.dart | ✅ |
| REQ-4.3-21 | ОСН | 3 | тесты: content_test.dart ; пословиц 45/50, загадок 30/30 (контент макета) — отчёт валидатора | ❌ |
| REQ-4.3-22 | ОСН | 4 | тесты: screens_golden_test.dart, drag_games_test.dart | ✅ |
| REQ-4.3-23 | ОСН | 4 | ; 8 персонажей есть; подписи — эксперт (CR-11) | ⏳ |
| REQ-4.3-24 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.3-25 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.3-26 | ОСН | 4 | тесты: drag_games_test.dart, guest_test.dart | ✅ |
| REQ-4.3-27 | ОСН | 4 | тесты: content_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.3-28 | ОСН | 4 | тесты: drag_rounds_test.dart, games_juice_test.dart ; анимация/вызов звука — тест; слышимость — TP-11 | ⏳ |
| REQ-4.3-29 | ОСН | 4 | тесты: drag_rounds_test.dart, drag_games_test.dart, games_juice_test.dart | ✅ |
| REQ-4.3-30 | ОСН | 4 | тесты: explain_fx_test.dart ; L1 — шторка; «Всё блюдо» — итог блюда (Q9) | ✅ |
| REQ-4.3-31 | ОСН | 4 | тесты: content_test.dart | ✅ |
| REQ-4.3-32 | ОСН | 4 | тесты: content_test.dart ; 10 устуканов макета — отступление от ТЗ (12) принято пользователем 2026-10-09; 8 родственников, 44 задания | ✅ |
| REQ-4.3-33 | ОСН | 4 | ; весь контент — эксперт (CR-15) | ⏳ |
| REQ-4.4-01 | ОСН | 1–2 | скрипт: check_platform.sh ; авиарежим на устройстве — TP-08 | ⏳ |
| REQ-4.4-02 | ОСН | 1–2 | тесты: store_test.dart, option_round_test.dart ; переоткрытие БД — тест; убийство процесса на устройстве — TP-09 Перезапуск на iOS-симуляторе: баланс и профиль сохранены (integration_test). | ⏳ |
| REQ-4.4-03 | ОСН | 1–2 | тесты: content_test.dart, content_loader_test.dart, option_round_test.dart, phase5_modes_test.dart, round_flow_test.dart | ✅ |
| REQ-4.4-04 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.4-05 | ОСН | 1–2 | тесты: store_test.dart | ✅ |
| REQ-4.4-06 | ОСН | 1–2 | тесты: store_test.dart, option_round_test.dart, round_flow_test.dart | ✅ |
| REQ-4.4-07 | ОСН | 1–2 | тесты: drag_modes_test.dart, mistakes_test.dart, store_test.dart, drag_rounds_test.dart, option_round_test.dart | ✅ |
| REQ-4.4-08 | ДОП | 5 | тесты: daily_exam_test.dart | ✅ |
| REQ-4.5-01 | ОСН | 1–2 | скрипт: check_platform.sh ; запуск на Android 8 — TP-12 | ⏳ |
| REQ-4.5-02 | ОСН | 1–2 | скрипт: check_platform.sh ; iOS 15.0 — решение заказчика 2026-10-09 (в ТЗ — 13) | ✅ |
| REQ-4.5-03 | ОСН | 6 |  | 🖐 |
| REQ-4.5-04 | ОСН | 1–2 | скрипт: check_platform.sh | ✅ |
| REQ-4.5-05 | ОСН | 6 | скрипт: check_size.sh ; release-APK (3 ABI) 51,6 МБ ≤ 150 МБ (2026-10-02); установленный размер на устройстве — TP-16 | ⏳ |
| REQ-4.6-01 | ОСН | 1–2 | ; одна кодовая база: `flutter build apk --release` (51,6 МБ) и `flutter build ios --release --no-codesign` (Runner.app 27,3 МБ, MinimumOSVersion 13.0, только портрет) собраны 2026-10-02; запуск на iOS — не проверено (нет симулятора iOS 26.5 и подключённого iPhone) Запуск на iOS: симулятор iPhone 17e iOS 26.5 — интеграционный путь пройден (2026-10-02). | ✅ |
| REQ-4.6-02 | ОСН | 1–2 | тесты: content_test.dart, content_loader_test.dart | ✅ |
| REQ-4.6-03 | ОСН | 1–2 | тесты: store_test.dart | ✅ |
| REQ-4.6-04 | ДОП | 5 | тесты: store_test.dart | ✅ |
| REQ-4.6-05 | ЗАДЕЛ | — | ; review: схема с версионными миграциями (ARCHITECTURE «Хранилище»), косметика — будущая миграция `cosmetics_owned/equipped`, списание через тот же `ledger` | ✅ |
| REQ-4.6-06 | ОСН | 1–2 | тесты: typography_golden_test.dart; скрипт: check_fonts.py | ✅ |
| REQ-4.6-07 | ОСН | 1–2 | тесты: config_test.dart, content_loader_test.dart | ✅ |
| REQ-4.6-08 | ДОП | 5 | тесты: config_test.dart | ✅ |
| REQ-4.6-09 | ОСН | 1–2 | ; review pubspec: flutter_riverpod, sqflite, audioplayers | ✅ |
| REQ-4.6-10 | ОСН | 1–2 | тесты: juice_layer_test.dart ; review: Flame 1.38.2 — только `lib/juice` (слой эффектов, ADR-007); поле, HUD и логика — виджеты и core; пустой слой не планирует кадры — тест; замер плавности на устройстве — TP-14 | ✅ |
| REQ-4.6-11 | ОСН | 1–2 | тесты: content_test.dart | ✅ |
| REQ-4.6-12 | ОСН | 1–2 | тесты: content_test.dart | ✅ |
| REQ-4.6-13 | ОСН | 1–2 | тесты: content_test.dart | ✅ |
| REQ-4.6-14 | ОСН | 1–2 | тесты: content_test.dart | ✅ |
| REQ-4.6-15 | ОСН | 1–2 | тесты: content_test.dart | ✅ |
| REQ-4.6-16 | ОСН | 1–2 | тесты: store_test.dart | ✅ |
| REQ-4.6-17 | ОСН | 4 | тесты: content_test.dart | ✅ |
| REQ-4.6-18 | ДОП | 5 | тесты: dastorkon_guest_test.dart, riddle_lines_test.dart, slots_tiles_test.dart ; perspective, slots, stages, tiles, lines, guest — читаются и проверяются; `horses[]` не нужен (A-25) | ✅ |
| REQ-4.7-01 | ОСН | 1–2 | тесты: kit_golden_test.dart ; оценка стиля — вручную | ⏳ |
| REQ-4.7-02 | ОСН | 1–2 | тесты: tuugandar_modes_test.dart, grow_test.dart, phase5_modes_test.dart, placement_test.dart, round_flow_test.dart | ✅ |
| REQ-4.7-03 | ОСН | 1–2 | тесты: round_flow_test.dart | ✅ |
| REQ-4.7-04 | ОСН | 1–2 | тесты: round_flow_test.dart ; цвет+иконка+анимация — тест; слышимость звука — TP-11 | ⏳ |
| REQ-4.7-05 | ОСН | 1–2 | тесты: acceptance_test.dart, round_flow_test.dart | ✅ |
| REQ-4.7-06 | ОСН | 4 | тесты: drag_games_test.dart, guest_test.dart | ✅ |
| REQ-4.7-07 | ОСН | 1–2 | тесты: round_flow_test.dart | ✅ |
| REQ-4.7-08 | ОСН | 1–2 | тесты: games_juice_test.dart, jylkychy_juice_test.dart, round_flow_test.dart ; анимация/вызов звука — тест; слышимость — TP-11 | ⏳ |
| REQ-4.7-09 | ОСН | 4 | тесты: screens_golden_test.dart, drag_games_test.dart, guest_test.dart, wander_test.dart | ✅ |
| REQ-4.7-10 | ОСН | 4 | тесты: explain_fx_test.dart, jylkychy_juice_test.dart ; ✓/✕, отказ загона, возврат лошади; заход в загон шагом с калиткой, пылью и «+N» (docs/MOTION.md) | ✅ |
| REQ-4.7-11 | ОСН | 1–2 | тесты: round_flow_test.dart | ✅ |
| REQ-4.7-12 | ОСН | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.7-13 | ОСН* | 4 | тесты: drag_games_test.dart | ✅ |
| REQ-4.7-14 | ОСН | 4 | тесты: screens_golden_test.dart, drag_games_test.dart, guest_test.dart | ✅ |
| REQ-4.8-01 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-02 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-03 | ОСН | 1–2 | тесты: round_session_test.dart, phase3_test.dart | ✅ |
| REQ-4.8-04 | ОСН | 1–2 | тесты: round_session_test.dart, option_round_test.dart, round_flow_test.dart | ✅ |
| REQ-4.8-05 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-06 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-07 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-08 | ОСН | 1–2 | тесты: mistakes_test.dart, option_round_test.dart | ✅ |
| REQ-4.8-09 | ОСН | 1–2 | тесты: mistakes_test.dart, option_round_test.dart | ✅ |
| REQ-4.8-10 | ОСН | 1–2 | тесты: mistakes_test.dart, store_test.dart | ✅ |
| REQ-4.8-11 | ОСН | 1–2 | тесты: round_session_test.dart | ✅ |
| REQ-4.8-12 | ОСН | 4 | тесты: drag_modes_test.dart, drag_games_test.dart | ✅ |
| REQ-4.8-13 | ОСН | 4 | тесты: drag_modes_test.dart, drag_games_test.dart | ✅ |
| REQ-4.8-14 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-15 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-16 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-17 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-18 | ОСН | 4 | тесты: content_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-19 | ОСН | 4 | тесты: drag_modes_test.dart | ✅ |
| REQ-4.8-20 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-21 | ОСН | 4 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-22 | ДОП | 5 | тесты: daily_exam_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-23 | ДОП | 5 | тесты: daily_exam_test.dart, hints_rng_test.dart | ✅ |
| REQ-4.8-24 | ДОП | 5 | тесты: daily_exam_test.dart | ✅ |
| REQ-4.8-25 | ДОП | 5 | тесты: daily_exam_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-26 | ДОП | 5 | тесты: daily_exam_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-27 | ДОП | 5 | тесты: round_session_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-28 | ДОП | 5 | тесты: daily_exam_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-29 | ДОП | 5 | тесты: daily_exam_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-30 | ДОП | 5 | тесты: store_test.dart, daily_exam_test.dart | ✅ |
| REQ-4.8-31 | ДОП | 5 | тесты: tuugandar_modes_test.dart, screens_golden_test.dart, phase5_modes_test.dart | ✅ |
| REQ-4.8-32 | ДОП | 5 | тесты: placement_test.dart, slots_tiles_test.dart, screens_golden_test.dart, placement_round_test.dart, games_juice_test.dart, placement_test.dart ; 2 дерева уровня 3 с ≥3 однозначными терминами; объём — CR-12 | ✅ |
| REQ-4.8-33 | ДОП | 5 | тесты: content_test.dart, role_view_test.dart, phase5_modes_test.dart, role_test.dart ; механика и валидатор проверены; соответствия термин↔роль — эксперт (CR-12) | ⏳ |
| REQ-4.8-34 | ДОП | 5 | тесты: malchy_modes_test.dart, screens_golden_test.dart, grow_test.dart ; стадии из `stages` (CR-17); лошадь — изображение «Жылкычы» (заглушка CR-09), другие виды — значок (F-11) | ✅ |
| REQ-4.8-35 | ДОП | 5 | тесты: placement_test.dart, screens_golden_test.dart, placement_round_test.dart, placement_test.dart ; 4 вида со стадиями (у эчки 2 стадии — шкалы нет); порядок стадий — эксперт (CR-17) | ✅ |
| REQ-4.8-36 | ДОП | 5 | тесты: placement_test.dart, slots_tiles_test.dart, placement_round_test.dart, placement_test.dart ; механика проверена на фикстуре; в контенте 1 пословица уровня 3 при минимуме 5 — режим показывает «Мазмун жетишсиз» (CR-14) | ⏳ |
| REQ-4.8-37 | ДОП | 5 | тесты: riddle_lines_test.dart, screens_golden_test.dart, riddle_lines_test.dart ; механика проверена на фикстуре (6 загадок по 4 строки); в контенте загадок 0 (CR-14) | ⏳ |
| REQ-4.8-38 | ДОП | 5 | тесты: guest_catch_rules_test.dart, wander_test.dart, drag_rounds_test.dart, wander_test.dart ; логика, движение, поимка, замирание при drag — тесты; плавность и FPS на устройстве — не проверено (нет устройств, TP-14) | ✅ |
| REQ-4.8-39 | ДОП | 5 | тесты: dastorkon_guest_test.dart, guest_catch_rules_test.dart, screens_golden_test.dart, drag_rounds_test.dart, guest_test.dart ; механика проверена на фикстуре; гостей в контенте нет — правила от эксперта (CR-18) | ⏳ |
| REQ-4.8-40 | ДОП | 5 | тесты: drag_modes_test.dart, drag_rounds_test.dart | ✅ |
| REQ-4.8-41 | ЗАДЕЛ | — | ; review: правила раунда — `RoundSession` без кошелька (A-01); `RoundSpec` уже умеет «без подсказок» и «без записи уровня» (испытание); для двух игроков нужен рекордер без записи баланса — подменяемый слой | ✅ |
| REQ-4.8-42 | ЗАДЕЛ | — | ; review: баланс меняется только через `ledger` с причиной (ADR, «Кошелёк»), CHECK ≥ 0; покупка — новая причина `purchase`, цены — новый раздел конфига | ✅ |
| REQ-4.9-01 | ОСН | 6 |  | 🖐 |
| REQ-4.9-02 | ОСН | 6 | тесты: drag_games_test.dart ; подсветка в кадре касания — тест; 100 мс на устройстве — TP-02 | ⏳ |
| REQ-4.9-03 | ОСН | 6 |  | 🖐 |
| REQ-4.9-04 | ОСН | 6 | тесты: round_load_perf_test.dart ; на хосте: контент 30 мс, сборка раунда ≤ 12 мс — ориентир; на устройстве — TP-04 (не проверено: нет устройств) | ⏳ |
| REQ-4.9-05 | ОСН | 6 |  | 🖐 |
| REQ-4.9-06 | ОСН | 6 | тесты: content_test.dart; скрипт: check_assets.py | ✅ |
| REQ-4.9-07 | ОСН | 6 | тесты: round_timer_test.dart, juice_layer_test.dart, riddle_lines_test.dart, wander_test.dart ; таймер стоит в фоне — тест; CPU в фоне — TP-06 | ⏳ |
| REQ-4.9-08 | ОСН | 6 | тесты: juice_layer_test.dart, games_juice_test.dart, jylkychy_juice_test.dart, round_flow_test.dart, wander_test.dart | ✅ |
| REQ-4.9-09 | ОСН | 6 | тесты: low_fps_test.dart, perf_watch_test.dart ; детектор и предложение — тесты (подменённые кадры); реальные кадры на устройстве — не проверено (нет устройств, TP-15) | ⏳ |
| REQ-4.9-10 | ОСН | 6 | тесты: drag_games_test.dart, wander_test.dart ; на устройстве — TP-07 | ✅ |
| REQ-4.9-11 | ОСН | 6 | тесты: preload_test.dart ; «Жылкычы» — следующий табун, «Дасторкон» — следующее блюдо, вопросы с image — следующий вопрос | ✅ |
| REQ-4.9-12 | ОСН | 6 |  | 🖐 |
| REQ-5-01 | ОСН | 7 | ; комплект в `docs/deliverables/` (записка, руководство, ПМИ) + ТЗ + код в Git; ждёт согласования заказчиком | ⏳ |
| REQ-6-01 | ОСН | 1–2 | скрипт: check_platform.sh | ✅ |
