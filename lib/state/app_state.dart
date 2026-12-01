import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../data/content_loader.dart';
import '../data/database.dart';
import '../audio/sfx.dart';
import '../data/store.dart';

/// Всё, что загружается один раз при старте: хранилище, конфиг, контент и сохранённое состояние.
class AppServices {
  AppServices({
    required this.store,
    required this.config,
    required this.content,
    required this.initialSettings,
    required this.initialProfile,
    required this.initialBalance,
    required this.initialLevels,
    required this.initialYurt,
    this.initialDaily = const DailyState(),
  });

  final GameStore store;
  final GameConfig config;
  final ContentBundle content;
  final AppSettings initialSettings;
  final Profile? initialProfile;
  final int initialBalance;
  final List<LevelRecord> initialLevels;
  final Set<YurtPart> initialYurt;
  final DailyState initialDaily;

  static Future<AppServices> load({
    required AssetBundle bundle,
    required DatabaseFactory dbFactory,
    required String dbPath,
  }) async {
    final config = await loadConfig(bundle);
    final db = await openBilermanDatabase(factory: dbFactory, path: dbPath);
    final store = GameStore(db);
    final content = await loadContent(bundle, config);
    return AppServices(
      store: store,
      config: config,
      content: content,
      initialSettings: await store.loadSettings(),
      initialProfile: await store.loadProfile(),
      initialBalance: await store.balance(),
      initialLevels: await store.loadLevels(),
      initialYurt: await store.loadYurt(),
      initialDaily: await store.loadDaily(),
    );
  }

  static Future<AppServices> loadDefault() async {
    // Веб: та же SQLite, собранная в WebAssembly (web/sqlite3.wasm); файл базы живёт
    // в IndexedDB браузера. Без воркера — так надёжнее в Safari на iPhone.
    if (kIsWeb) {
      return load(bundle: rootBundle, dbFactory: databaseFactoryFfiWebNoWebWorker, dbPath: 'bilerman.db');
    }
    return load(bundle: rootBundle, dbFactory: databaseFactory, dbPath: p.join(await getDatabasesPath(), 'bilerman.db'));
  }
}

/// Подменяется в main() и в тестах через ProviderScope(overrides: ...).
final servicesProvider = Provider<AppServices>((ref) => throw UnimplementedError('servicesProvider не задан'));

final configProvider = Provider<GameConfig>((ref) => ref.watch(servicesProvider).config);
final contentProvider = Provider<ContentBundle>((ref) => ref.watch(servicesProvider).content);
final storeProvider = Provider<GameStore>((ref) => ref.watch(servicesProvider).store);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(servicesProvider).initialSettings;

  Future<void> update(AppSettings next) async {
    state = next;
    await ref.read(storeProvider).saveSettings(next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class ProfileNotifier extends Notifier<Profile?> {
  @override
  Profile? build() => ref.read(servicesProvider).initialProfile;

  Future<void> save(Profile profile) async {
    await ref.read(storeProvider).saveProfile(profile);
    state = profile;
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, Profile?>(ProfileNotifier.new);

/// Баланс в памяти — зеркало БД; меняется только значением, которое вернуло хранилище.
class BalanceNotifier extends Notifier<int> {
  @override
  int build() => ref.read(servicesProvider).initialBalance;

  void set(int value) => state = value;

  Future<void> reload() async => state = await ref.read(storeProvider).balance();
}

final balanceProvider = NotifierProvider<BalanceNotifier, int>(BalanceNotifier.new);

class ProgressSnapshot {
  const ProgressSnapshot({required this.levels, required this.yurt});

  final List<LevelRecord> levels;
  final Set<YurtPart> yurt;

  ProgressState get state => ProgressState(levels);
}

class ProgressNotifier extends Notifier<ProgressSnapshot> {
  @override
  ProgressSnapshot build() {
    final s = ref.read(servicesProvider);
    return ProgressSnapshot(levels: s.initialLevels, yurt: s.initialYurt);
  }

  Future<void> reload() async {
    final store = ref.read(storeProvider);
    state = ProgressSnapshot(levels: await store.loadLevels(), yurt: await store.loadYurt());
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressSnapshot>(ProgressNotifier.new);

/// Сброс прогресса (ТЗ 4.2, A-09).
Future<void> resetProgress(WidgetRef ref) async {
  await ref.read(storeProvider).resetProgress();
  ref.read(dailyProvider.notifier).set(const DailyState());
  await ref.read(balanceProvider.notifier).reload();
  await ref.read(progressProvider.notifier).reload();
}

/// Звуки; в тестах подменяется на SilentSfx.
final sfxProvider = Provider<SfxService>((ref) => const SilentSfx());

/// Проиграть звук, если он включён в настройках.
void playSfx(WidgetRef ref, Sfx sfx) {
  if (ref.read(settingsProvider).sound) ref.read(sfxProvider).play(sfx);
}

/// Источник случайности для новых раундов; в тестах — фиксированное зерно.
final roundRngProvider = Provider<Rng Function()>(
  (ref) =>
      () => SplitMix64(DateTime.now().microsecondsSinceEpoch),
);

/// Состояние серии задания дня (ДОП).
class DailyNotifier extends Notifier<DailyState> {
  @override
  DailyState build() => ref.read(servicesProvider).initialDaily;

  void set(DailyState s) => state = s;
}

final dailyProvider = NotifierProvider<DailyNotifier, DailyState>(DailyNotifier.new);
