# Архитектура (предложение Фазы 0, ждёт согласования на гейте A)

## 1. Слои и границы

```
repo/
├─ packages/bilerman_core/        ← чистый Dart (без Flutter — проверяется компиляцией, у пакета нет зависимости flutter)
│  ├─ config/      GameConfig: разбор и проверка game_config.json
│  ├─ content/     модели записей (Question, HorseTask, DastorkonTask, справочники), JSON-схемы, валидатор, отчёт об объёмах
│  ├─ rules/       ScoringPolicy, StreakTracker, HintPolicy, MistakesPolicy, LevelProgress, YurtProgress,
│  │               RoundBuilder, RoundSession (состояние раунда), TabunSession, DishSession,
│  │               DailyChallenge (стабильный хэш даты), ExamSession
│  ├─ ports/       интерфейсы хранилища (WalletStore, ProgressStore, MistakesStore, …) и часов (Clock)
│  └─ bin/         validate_content.dart, trace_check.dart, l10n_parity.dart (CLI для scripts/verify.sh)
├─ lib/                           ← Flutter-приложение: тонкая оболочка
│  ├─ app/         MaterialApp, роутинг, жизненный цикл
│  ├─ data/        SQLite (sqflite): схема, миграции, реализации ports; AssetContentLoader
│  ├─ state/       Riverpod-провайдеры и Notifier'ы поверх core (без бизнес-правил)
│  ├─ ui/theme/    токены (BColors, BType, BShape, BMotion), Golos Text + Piazzolla
│  ├─ ui/kit/      кит макета (редизайн, docs/REDESIGN.md): BButton, ScoreChip, BCard, ShrinkToFit (controls),
│  │               RoundTopBar, RoundHudRow, ComboBadge, HintChip, TimerStrip (hud), AnswerTile, FeedbackCard,
│  │               showBDialog (feedback), карточки главной, формы, арт (art, vector_art, scene_art), иконки
│  ├─ ui/screens/  splash, welcome, home (4 вкладки), game_menu (режимы), results, reward, mixed_run (день/финал),
│  │               mistakes, graphics, content_error
│  ├─ games/       tuugandar (TreePainter), malchy, chechen, jylkychy (луг/загоны), dastorkon (стол)
│  │               + общий drag-слой: DragController (ValueNotifier<Offset>), DropTarget, TapTapSelector
│  ├─ juice/       общий слой «сочных» откликов (ADR-007): JuiceLayer/JuiceController поверх Flame-игры
│  │               JuiceGame (искры, пыль, кольца, вспышка, «+N», конфетти), хаптика, бегущий счётчик,
│  │               общие кривые JuiceMotion
│  ├─ audio/       SfxService (звуки верно/неверно/начисление; выключается настройкой)
│  └─ l10n/        app_ky.arb, app_ru.arb (gen-l10n)
├─ assets/  config/game_config.json · content/*.json · images/**.webp · audio/*.wav · fonts/*
├─ scripts/ verify.sh · asset_budget · check_manifest · build_size · gen_placeholders (Python+Pillow)
└─ test/, packages/bilerman_core/test/, integration_test/
```

Правило зависимостей: `ui → state → core`, `data → core (ports)`. Core не знает о Flutter, SQLite и ассетах; время и случайность — через интерфейсы (`Clock`, `Rng`), поэтому правила детерминированно тестируются.

## 2. Ключевые решения

### ADR-001. SQLite: **sqflite** (а не drift)
- Схема маленькая (≈8 таблиц), запросы простые; drift добавил бы кодогенерацию (build_runner) и ещё один слой.
- Нужны явные транзакции (списание подсказки + запись покупки; начисление + отметка бонуса) — в sqflite есть `transaction`.
- Тесты на хосте — `sqflite_common_ffi` (та же SQL-схема в памяти).
- Миграции — нумерованные SQL-скрипты + `PRAGMA user_version`; тест «миграция с v1 до текущей».
- Минус: нет типобезопасности запросов → компенсирую тонкими репозиториями и тестами на каждый.

### ADR-002. Звук: **audioplayers** (low-latency режим для коротких SFX)
- Нужны 4–5 коротких звуков; audioplayers проще и легче, `flutter_soloud` тянет нативный движок.
- Если на устройстве задержка окажется заметной — замена за интерфейсом `SfxService` на flutter_soloud без изменения UI.

### ADR-003. Состояние: **flutter_riverpod** (без кодогенерации)
Notifier/AsyncNotifier вручную; правила — в core, провайдеры только связывают core с хранилищем и UI.

### ADR-004. Навигация: go_router (декларативно, глубокие ссылки не нужны, но удобна вложенная навигация вкладок). Альтернатива — Navigator 1.0; выберу окончательно при подключении (сравню вес).

### ADR-005. Перетаскивание без Flame
Свой drag-слой: позиция предмета в `ValueNotifier<Offset>`, предмет и цели — в `RepaintBoundary`, подсветка цели — отдельный `ValueNotifier<String?>`; экран не делает `setState` во время жеста. Отмена жеста (`onPanCancel`, `AppLifecycleState.inactive/paused`) → предмет анимированно возвращается, событие «ответ» не создаётся. Flame — только слой эффектов поверх поля (ADR-007); само перетаскивание остаётся на виджетах.

### ADR-006. Задание дня — свой стабильный генератор
`seed = FNV-1a-64("bilerman-daily|YYYY-MM-DD")`, далее SplitMix64 (целочисленная арифметика Dart, одинаковая на всех версиях). Выбор вопроса = детерминированная перестановка пула, отсортированного по id. Тест — фиксированные векторы «дата → id вопросов».

### ADR-007. Flame — слой эффектов, а не игровое поле (2026-11-17)
Решение заказчика: игры должны ощущаться живыми, ТЗ в части Flame изменено (REQ-4.6-10). ADR-005 остаётся в силе для ввода.
- **Что на Flame (`lib/juice`):** `JuiceGame` — прозрачная `FlameGame` поверх экрана игры и итогов: `ParticleSystemComponent` (искры, пыль, конфетти), узлы с `ScaleEffect`/`MoveEffect`/`OpacityEffect`/`SequenceEffect`/`RemoveEffect` (кольцо, вспышка, летящее «+N»). Встраивается `GameWidget` внутри `JuiceLayer`; касаний не принимает, экранным читалкам не виден.
- **Что остаётся виджетами:** предметы, цели, плитки ответов, HUD. На них держатся Semantics (TalkBack/VoiceOver), ввод «нажатие → нажатие» и тесты размеров касания (ТЗ 4.7). Пружины, подъём при захвате, прилипание — в существующем drag-слое.
- **Логика не тронута:** оценка записывается в момент выбора; эффекты запускаются событиями представления (`DragArenaController.onDelivered`) и ни на что не влияют.
- **Цена простоя — ноль:** движок Flame стоит на паузе, пока нет эффектов (пустой слой не планирует кадры — тест `juice_layer_test`), лимиты: ≤ 220 частиц и ≤ 14 узлов одновременно.
- **Жизнь места и лошадей идёт непрерывно** (раньше затухала через 22 с): тикеры работают, пока экран открыт и не выбрано «уменьшить движение»/упрощённая графика; при сворачивании кадры не приходят — вычислений нет (REQ-4.9-07). В тестах выключена (`GameWorld.ambient = false`).
- Зависимость: `flame ^1.38.2` (Dart ≥ 3.11, Flutter ≥ 3.41; чистый Dart, нативного кода и сети нет). `flame_audio`, `forge2d`, Lottie/Rive не подключались — не нужны.

## 3. Данные

### Контент (`assets/content/`)
| Файл | Содержимое |
|---|---|
| `tuugandar.json` | вопросы по схеме 4.6 + `tree`, `target` (Q1) |
| `trees.json` | справочник деревьев: узлы (id, sex, role_ky/ru, generation), связи |
| `kinship_terms.json` | термины: id, name_ky, name_ru, category (blood / marriage / inter_family) |
| `jylkychy.json` | задания (image, horse_color, pens) и табуны (`horses[]`) |
| `horse_colors.json` | масти: id, name_ky, name_ru, sample_image |
| `malchy.json` | вопросы + `species`, `age_label_ky/ru` |
| `livestock.json` | виды и возрастные названия (для отчёта «все названия») |
| `chechen.json` | `mode: makal / tabyshmak`, вопросы, `meaning_ru` |
| `dastorkon.json` | задания (ustukan / ustukans, seats, situation, region, correct_recipients) |
| `relatives.json`, `ustukans.json` | справочники 4.6 |
| `manifest.json` | версия контента; список изображений с флагом `placeholder` |

Каждая запись может иметь `"review": "needs_expert" | "approved"`. Битый файл → `GameAvailability.unavailable(reason)` только для своей игры.

### SQLite (схема v1, черновик)
| Таблица | Поля | Требование |
|---|---|---|
| `profile` | id=1, name, avatar, created_at | 4.2-02 |
| `settings` | key, value (sound, locale, simple_graphics, …) | 4.2-23 |
| `wallet` | id=1, balance INTEGER **CHECK(balance >= 0)** | 4.2-10, 17 |
| `ledger` | id, ts, delta, reason (answer / speed_bonus / level_bonus / dish_bonus / hint / daily / exam), game, level, round_id, ref, **UNIQUE(reason, round_id, ref)** | 4.4-05/06, история подсказок (4.6-03) |
| `level_progress` | game, level, passed, bonus_awarded, best_correct, best_score, plays | 4.2-04, 08, 09 |
| `mistakes` | question_id PK, game, level, mistakes_count, correct_streak, last_answer_at | 4.6-16 |
| `yurt_parts` | part PK, earned_at, source | 4.2-21/22 |
| `daily_state` | id=1, last_date, streak_days; `daily_log`(date PK, completed_at, score) | 4.6-04 (ДОП) |

Баланс меняется только функцией `applyLedgerEntry` в одной транзакции (`ledger` + `wallet`); CHECK на уровне БД — вторая линия защиты от минуса. Косметика (ЗАДЕЛ) потом добавится миграцией (`cosmetics_owned`, `cosmetics_equipped`), списание — тем же `ledger` с `reason=purchase`.

### Конфиг (`assets/config/game_config.json`, ключи)
`round.size`, `scoring.correct_points`, `levels.pass_ratio`, `levels.bonus[1..3]`, `hint.price`, `hint.per_question`, `hint.per_round`, `hint.effects{game→what}`, `streak.tiers[{min,multiplier}]`, `streak.applies_to`, `mistakes.max_per_round`, `mistakes.remove_after_correct_streak`, `chechen.timer_s`, `chechen.speed_bonus{within_s, points}`, `tabun.herd_size{2:3,3:5}`, `tabun.seconds_per_horse`, `dish.pieces{2:4,3:6}`, `dish.dishes_per_round`, `dish.perfect_bonus`, `respect.{start,penalty,fail_at}`, `yurt.parts{game→part}`, `exam.{enabled,questions_per_game,level,pass_correct}`, `daily.{rewards,streak_bonus}`.

## 4. Движок раунда (общий для всех игр)
`RoundSession` знает только «задания» и «оценки»: `answer(taskIndex, outcome{correct, usedHint, elapsed})` → `AnswerResult{points, multiplier, streak, speedBonus}`. Игровые модули преобразуют свой ввод в `outcome`: варианты (Туугандар, Малчы, Чечен), загон (Жылкычы), получатель (Дасторкон). «Табун» и «Всё блюдо» — обёртки, которые выдают несколько оценок на задание и свой таймер/шкалу. Это же даёт задел «вдвоём на одном телефоне» (две `RoundSession` без кошелька) и экзамен (без подсказок).

## 5. Тестирование
- core: unit-тесты на каждое ОСН-правило, ID требования в имени теста; конфиг-тесты «поменял число — поменялось поведение».
- data: sqflite_common_ffi — схема, миграции, транзакции, сбой посреди покупки подсказки.
- widget: drop на верную/неверную цель, мимо, отмена жеста, lifecycle-пауза, тап→тап, `tester.getSize` для зон, двойной тап по подсказке, смена языка в раунде, textScaler 1.3.
- golden: 390×844 и 360×640 с реальными шрифтами (FontLoader), PNG — в `design/v2/`.
- integration_test: на iOS-симуляторе (iPhone 17e/17 есть в Xcode 26.6) — путь «главный → игра → итоги», перезапуск и сохранность баланса. Android-эмулятора нет (см. PROGRESS → окружение).

## 6. Порядок работ
Фазы 1–7 из промпта без изменений. Внутри Фазы 1: (1) каркас проекта и платформенные настройки → (2) core: конфиг + правила + тесты → (3) контент: схемы, валидатор, черновой минимальный набор → (4) SQLite + репозитории → (5) тема, шрифты, l10n → (6) `scripts/verify.sh`, `trace_check`. Каждый пункт — отдельный коммит.

> Примечание к ADR-002 (Фаза 1): `audioplayers` транзитивно тянет пакет `http` (для `UrlSource`). Приложение его не использует; офлайн гарантируется тем, что в release-манифесте Android нет `INTERNET`, а `scripts/check_platform.sh` запрещает сетевые пакеты в прямых зависимостях и сетевые API (`UrlSource`, `HttpClient`, `Image.network`…) в коде.
