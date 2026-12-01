import 'dart:io';

import 'package:bilerman/app/app.dart';
import 'package:bilerman/audio/sfx.dart';
import 'package:bilerman/data/store.dart';
import 'package:bilerman/games/option_scenes.dart';
import 'package:bilerman/state/app_state.dart';
import 'package:bilerman/ui/perf/perf_watch.dart';
import 'package:bilerman/ui/perf/preload.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/world_art.dart';
import 'package:bilerman/ui/screens/option_round_screen.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/content_loader_test.dart' show FakeBundle;
import 'fonts.dart';

/// Записывает, какие звуки проиграны (проверка «звуковой обратной связи»).
class RecordingSfx implements SfxService {
  final played = <Sfx>[];

  @override
  Future<void> play(Sfx sfx) async => played.add(sfx);
}

/// Сервисы приложения поверх БД в памяти и ассетов репозитория.
Future<AppServices> loadTestServices(
  WidgetTester tester, {
  Profile? profile = const Profile(name: 'Айбек', avatar: 'horse'),
  String locale = 'ky',
  Map<String, String?> overrides = const {},
  Future<void> Function(GameStore store)? seed,
}) async {
  sqfliteFfiInit();
  final s = await tester.runAsync(() async {
    var services = await AppServices.load(
      bundle: FakeBundle(overrides: overrides),
      dbFactory: databaseFactoryFfiNoIsolate,
      // Отдельный файл на тест: «:memory:» у ffi-фабрики оказался общим между тестами.
      dbPath: '${Directory.systemTemp.createTempSync('bilerman_w').path}/t.db',
    );
    final store = services.store;
    if (profile != null) await store.saveProfile(profile);
    await store.saveSettings(AppSettings(locale: locale));
    if (seed != null) await seed(store);
    // Перечитываем, чтобы начальные значения провайдеров совпали с БД.
    services = AppServices(
      store: store,
      config: services.config,
      content: services.content,
      initialSettings: await store.loadSettings(),
      initialProfile: await store.loadProfile(),
      initialBalance: await store.balance(),
      initialLevels: await store.loadLevels(),
      initialYurt: await store.loadYurt(),
    );
    return services;
  });
  return s!;
}

void setScreen(WidgetTester tester, Size size, {double dpr = 2}) {
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(
  WidgetTester tester,
  AppServices services, {
  String? location,
  Object? extra,
  SfxService sfx = const SilentSfx(),
  int seed = 1,
  double textScale = 1,
  FrameCostSubscribe? frames,
  ImagePreload? preload,
}) async {
  await loadAppFonts();
  await tester.pumpWidget(
    ProviderScope(
      // Новый ключ — новое приложение (роутер создаётся заново с нужным экраном).
      key: UniqueKey(),
      overrides: [
        servicesProvider.overrideWithValue(services),
        sfxProvider.overrideWithValue(sfx),
        roundRngProvider.overrideWithValue(() => SplitMix64(seed)),
        // Кадры движка в тестах не приходят; детектору FPS — подменённый источник (или тишина).
        frameCostsProvider.overrideWithValue(frames ?? (_) => () {}),
        imagePreloadProvider.overrideWithValue(preload ?? (_, _) async {}),
      ],
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(textScaler: TextScaler.linear(textScale)),
        child: BilermanApp(initialLocation: location, initialExtra: extra),
      ),
    ),
  );
  await settle(tester);
}

/// «pumpAndSettle» вручную + реальное время для записи в БД. Пока идёт таймер «Чечен»,
/// кадры короткие (≈ 0,5 с фейкового времени на вызов), иначе таймер истёк бы сам.
Future<void> settle(WidgetTester tester) async {
  bool timerRunning() {
    final bars = find.byType(QuizTimer).evaluate();
    return bars.isNotEmpty && (bars.first.widget as QuizTimer).timer.isRunning;
  }

  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    for (var k = 0; k < 40; k++) {
      final running = timerRunning();
      await tester.pump(Duration(milliseconds: running ? 16 : 50));
      if (running ? k >= 10 : !tester.binding.hasScheduledFrame) break;
    }
    // Короткие таймеры экрана (подсветка нажатия 250 мс перед пояснением) — без кадров.
    if (i == 0) await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Тексты вариантов на экране и верный из них (по ключу `question-<id>` у текста вопроса).
({List<String> shown, String correct}) visibleQuestion(WidgetTester tester, AppServices s, GameId game) {
  final shown = [for (final w in tester.widgetList<AnswerTile>(find.byType(AnswerTile, skipOffstage: false))) w.term];
  final key = tester.allWidgets
      .map((w) => w.key)
      .whereType<ValueKey<String>>()
      .firstWhere((k) => k.value.startsWith('question-'));
  final id = key.value.substring('question-'.length);
  final q = s.content.games[game]!.tasks.whereType<OptionQuestion>().firstWhere((q) => q.id == id);
  return (shown: shown, correct: q.correctOption);
}

/// Кнопка «Дальше» карточки пояснения (ky «Кийинки», ru «Дальше»).
final nextButton = find.byWidgetPredicate((w) => w is Text && (w.data == 'Кийинки' || w.data == 'Дальше'));

/// Проходит открытый раунд до экрана итогов: ошибается на вопросах из [wrongAt].
Future<void> playRound(WidgetTester tester, AppServices s, GameId game, {Set<int> wrongAt = const {}}) async {
  for (var i = 0; ; i++) {
    final q = visibleQuestion(tester, s, game);
    final pick = wrongAt.contains(i) ? q.shown.firstWhere((o) => o != q.correct) : q.correct;
    await tapOptionText(tester, pick);
    await tapNext(tester);
    if (find.byType(OptionRoundScreen).evaluate().isEmpty) return;
  }
}

/// «Дальше» на карточке пояснения (прокрутив к ней).
Future<void> tapNext(WidgetTester tester) async {
  await tester.ensureVisible(nextButton.last);
  await tester.pump();
  await tester.tap(nextButton.last);
  await settle(tester);
}

/// Нажать на вариант ответа по тексту (прокрутив к нему: на маленьком экране с крупным
/// шрифтом плитки могут быть ниже края).
Future<void> tapOptionText(WidgetTester tester, String text) async {
  final f = find.widgetWithText(AnswerTile, text);
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

/// Wait for the actual textures before visual comparisons. AtlasArt deliberately
/// uses a shared image stream rather than one Image widget per sprite.
Future<void> loadVisibleArt(WidgetTester tester) async {
  final atlases = find.byType(AtlasArt).evaluate().toList();
  final images = find.byType(Image).evaluate().toList();
  await tester.runAsync(() async {
    await Future.wait([
      for (final element in atlases) precacheImage(AssetImage((element.widget as AtlasArt).region.asset), element),
      for (final element in images) precacheImage((element.widget as Image).image, element),
    ]);
  });
  await tester.pump();
}
