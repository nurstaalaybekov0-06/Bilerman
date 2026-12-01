import 'dart:io';

import 'package:flutter/services.dart';

bool _loaded = false;

/// Загружает настоящие шрифты приложения в тестовый движок — без этого golden-ы
/// рисуются шрифтом Ahem (квадраты) и ничего не говорят о кириллице.
Future<void> loadAppFonts() async {
  if (_loaded) return;
  // Семейство в теме → файлы в assets/fonts (как в pubspec.yaml).
  final families = <String, List<String>>{
    'Golos': ['GolosText-Regular', 'GolosText-Medium', 'GolosText-SemiBold', 'GolosText-Bold'],
    'Piazzolla': ['Piazzolla-SemiBold', 'Piazzolla-ExtraBold', 'Piazzolla-MediumItalic'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final file in e.value) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  _loaded = true;
}
