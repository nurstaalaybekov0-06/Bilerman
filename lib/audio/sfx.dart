import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sfx {
  correct('audio/correct.wav'),
  wrong('audio/wrong.wav'),
  award('audio/award.wav'),
  hint('audio/hint.wav'),

  /// Отклики «живых» игр (docs/MOTION.md, «Звуки»): взял предмет, предмет встал на место,
  /// новый множитель серии, новая часть юрты. Синтез — `tools/audio/gen_sfx.py`.
  pick('audio/pick.wav'),
  drop('audio/drop.wav'),
  streak('audio/streak.wav'),
  fanfare('audio/fanfare.wav');

  const Sfx(this.asset);
  final String asset;
}

/// Звуки обратной связи (ТЗ 4.7). За интерфейсом — чтобы заменить движок
/// (flutter_soloud, ADR-002) или выключить в тестах.
abstract interface class SfxService {
  Future<void> play(Sfx sfx);
}

class SilentSfx implements SfxService {
  const SilentSfx();

  @override
  Future<void> play(Sfx sfx) async {}
}

class AudioplayersSfx implements SfxService {
  final Map<Sfx, AudioPlayer> _players = {};

  @override
  Future<void> play(Sfx sfx) async {
    try {
      final p = _players.putIfAbsent(sfx, AudioPlayer.new);
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.stop();
      await p.play(AssetSource(sfx.asset));
    } catch (e) {
      // Звук не критичен: ошибка движка не должна мешать игре.
      debugPrint('sfx: $e');
    }
  }
}
