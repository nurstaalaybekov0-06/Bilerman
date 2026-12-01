import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../kit/world_art.dart';

/// Загрузить изображение заранее (ТЗ 4.9 «Подготовка заданий»): пока игрок отвечает
/// на текущее задание, картинки следующего декодируются и попадают в кэш.
typedef ImagePreload = Future<void> Function(BuildContext context, String asset);

Future<void> engineImagePreload(BuildContext context, String asset) =>
    precacheImage(AssetImage(WorldArt.replacement(asset)?.asset ?? asset), context, onError: (_, _) {});

final imagePreloadProvider = Provider<ImagePreload>((ref) => engineImagePreload);

/// Предзагрузить набор картинок, без повторов и без ожидания. Запуск — после кадра:
/// так можно звать из initState и обработчиков (нужен MediaQuery контекста).
void preloadAll(WidgetRef ref, BuildContext context, Iterable<String?> assets) {
  final preload = ref.read(imagePreloadProvider);
  final list = {...assets.whereType<String>()};
  if (list.isEmpty) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    for (final a in list) {
      preload(context, a);
    }
  });
}
