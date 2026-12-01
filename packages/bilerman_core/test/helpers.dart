import 'dart:convert';
import 'dart:io';

import 'package:bilerman_core/bilerman_core.dart';

/// Настоящий конфиг приложения — тесты проверяют именно его числа.
const configPath = '../../assets/config/game_config.json';

Map<String, Object?> rawConfig() => jsonDecode(File(configPath).readAsStringSync()) as Map<String, Object?>;

GameConfig realConfig() => GameConfig.fromJson(rawConfig());

/// Конфиг с изменённым полем: путь вида 'hint.price'.
GameConfig configWith(String path, Object? value) {
  final raw = rawConfig();
  final keys = path.split('.');
  var node = raw;
  for (final k in keys.take(keys.length - 1)) {
    node = node[k] as Map<String, Object?>;
  }
  node[keys.last] = value;
  return GameConfig.fromJson(raw);
}

/// Детерминированный генератор для тестов.
Rng rng([int seed = 42]) => SplitMix64(seed);
