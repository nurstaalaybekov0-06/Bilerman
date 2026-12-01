import 'dart:async';

import 'package:bilerman/ui/kit/game_visuals.dart';

/// Общая настройка тестов: фоновая жизнь сцен (ветер, листья, огонь, наезд камеры)
/// выключена, чтобы кадры «оседали» сразу. Отклики на действия игрока остаются.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GameWorld.ambient = false;
  await testMain();
}
