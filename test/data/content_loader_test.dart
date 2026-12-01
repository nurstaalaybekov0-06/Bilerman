import 'dart:convert';
import 'dart:io';

import 'package:bilerman/data/content_loader.dart';
import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Бандл ассетов из файлов репозитория с возможностью подменить/удалить файл.
class FakeBundle extends CachingAssetBundle {
  FakeBundle({this.overrides = const {}});

  final Map<String, String?> overrides;

  @override
  Future<ByteData> load(String key) async {
    if (overrides.containsKey(key)) {
      final v = overrides[key];
      if (v == null) throw FlutterError('Unable to load asset: $key');
      return ByteData.sublistView(Uint8List.fromList(utf8.encode(v)));
    }
    final f = File(key);
    if (!f.existsSync()) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(f.readAsBytesSync());
  }
}

void main() {
  test('REQ-4.6-07: конфиг из ассетов загружается', () async {
    final c = await loadConfig(FakeBundle());
    expect(c.hintPrice, 20);
  });

  test('REQ-4.4-03: битый конфиг — понятная ошибка, не падение', () async {
    await expectLater(loadConfig(FakeBundle(overrides: {configAsset: '{'})), throwsA(isA<ConfigUnavailable>()));
    await expectLater(loadConfig(FakeBundle(overrides: {configAsset: null})), throwsA(isA<ConfigUnavailable>()));
  });

  test('REQ-4.4-03: отсутствующий или битый файл контента — игра недоступна, загрузка не падает', () async {
    final config = await loadConfig(FakeBundle());
    final b = await loadContent(
      FakeBundle(overrides: {'$contentDir/${ContentFiles.kinshipTerms}': null, '$contentDir/chechen.json': '{]'}),
      config,
    );
    expect(b.isAvailable(GameId.tuugandar), isFalse);
    expect(b.isAvailable(GameId.chechen), isFalse);
    expect(b.errorsFor(GameId.tuugandar).first.message, contains('отсутствует'));
    expect(b.errorsFor(GameId.chechen).first.message, contains('битый JSON'));
  });

  test('REQ-4.6-02: реальный контент из assets/content читается целиком', () async {
    final config = await loadConfig(FakeBundle());
    final b = await loadContent(FakeBundle(), config);
    expect(b.kinshipTerms.length, greaterThanOrEqualTo(20));
    expect(b.relatives.length, 8);
  });
}
