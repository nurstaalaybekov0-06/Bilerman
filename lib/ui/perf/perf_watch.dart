import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show ScaffoldMessenger, SnackBar, SnackBarAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';

/// Подписка на длительности кадров; возвращает отписку.
typedef FrameCostSubscribe = VoidCallback Function(void Function(Iterable<Duration> frames) onFrames);

/// Настоящий источник — FrameTiming движка. Сборка (UI-поток) и растеризация идут конвейером,
/// поэтому частоту кадров ограничивает более медленная из двух стадий, а не их сумма
/// (`totalSpan` давал бы ложные срабатывания при 16 + 16 мс и 60 кадрах/с — ревью Фазы 7).
/// В тестах подменяется.
VoidCallback engineFrameCosts(void Function(Iterable<Duration> frames) onFrames) {
  void cb(List<FrameTiming> timings) =>
      onFrames(timings.map((t) => t.buildDuration > t.rasterDuration ? t.buildDuration : t.rasterDuration));
  SchedulerBinding.instance.addTimingsCallback(cb);
  return () => SchedulerBinding.instance.removeTimingsCallback(cb);
}

final frameCostsProvider = Provider<FrameCostSubscribe>((ref) => engineFrameCosts);

/// Следит за частотой кадров в раунде (ТЗ 4.9): если она долго ниже порога из конфига,
/// один раз предлагает включить упрощённую графику (плашка с кнопкой, игра не прерывается).
/// Не работает, если упрощённая графика уже включена или предложение уже показывалось.
class PerfWatch extends ConsumerStatefulWidget {
  const PerfWatch({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PerfWatch> createState() => _PerfWatchState();
}

class _PerfWatchState extends ConsumerState<PerfWatch> {
  VoidCallback? _unsubscribe;
  LowFpsDetector? _detector;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    if (settings.simpleGraphics || settings.perfPromptShown) return;
    final config = ref.read(configProvider);
    _detector = LowFpsDetector(minFps: config.perfLowFps, window: config.perfLowFpsWindow);
    _unsubscribe = ref.read(frameCostsProvider)(_onFrames);
  }

  void _onFrames(Iterable<Duration> frames) {
    final d = _detector;
    if (d == null || !mounted) return;
    for (final f in frames) {
      if (d.add(f)) {
        _stop();
        _prompt();
        return;
      }
    }
  }

  void _stop() {
    _unsubscribe?.call();
    _unsubscribe = null;
  }

  Future<void> _prompt() async {
    final notifier = ref.read(settingsProvider.notifier);
    final l = L10n.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Предложение — один раз за всё время (A-49), даже если игрок отказался.
    await notifier.update(ref.read(settingsProvider).copyWith(perfPromptShown: true));
    messenger?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(l.perfPrompt),
        action: SnackBarAction(
          label: l.perfPromptAction,
          onPressed: () => notifier.update(ref.read(settingsProvider).copyWith(simpleGraphics: true)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
