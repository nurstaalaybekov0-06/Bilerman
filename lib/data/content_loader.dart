import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Конфиг повреждён — без него правила игры не работают, приложение показывает
/// экран ошибки вместо падения.
class ConfigUnavailable implements Exception {
  ConfigUnavailable(this.reason);
  final String reason;

  @override
  String toString() => 'ConfigUnavailable: $reason';
}

const configAsset = 'assets/config/game_config.json';
const contentDir = 'assets/content';

Future<GameConfig> loadConfig(AssetBundle bundle) async {
  try {
    return GameConfig.fromJsonString(await bundle.loadString(configAsset, cache: false));
  } on ConfigException catch (e) {
    throw ConfigUnavailable(e.toString());
  } catch (e) {
    throw ConfigUnavailable('нет файла конфига: $e');
  }
}

/// Читает все файлы контента; отсутствующий файл → null, дальше разбор решает,
/// какие игры недоступны (ТЗ 4.4). Исключения наружу не выходят.
Future<ContentBundle> loadContent(AssetBundle bundle, GameConfig config) async {
  final files = <String, String?>{};
  for (final name in ContentFiles.all) {
    try {
      files[name] = await bundle.loadString('$contentDir/$name', cache: false);
    } catch (e) {
      files[name] = null;
    }
  }
  final result = parseContent(files, config: config);
  if (kDebugMode) {
    for (final i in result.issues.where((i) => i.isError)) {
      debugPrint('content: $i');
    }
  }
  return result;
}
