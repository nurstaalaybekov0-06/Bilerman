import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/sfx.dart';
import '../state/app_state.dart';
import 'juice_layer.dart';

/// Озвучка откликов слоя эффектов: захват, «встал на место», новый множитель серии,
/// празднование. Звук выключается в настройках — это проверяет [playSfx].
void Function(JuiceCue cue) juiceSounds(WidgetRef ref) =>
    (cue) => playSfx(ref, switch (cue) {
      JuiceCue.pick => Sfx.pick,
      JuiceCue.drop => Sfx.drop,
      JuiceCue.streak => Sfx.streak,
      JuiceCue.celebrate => Sfx.fanfare,
    });
