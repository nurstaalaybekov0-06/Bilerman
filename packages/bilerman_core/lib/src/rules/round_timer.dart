/// Таймер ответа («Чечен»): копит только «живое» время. Пауза — пока открыто
/// пояснение или приложение свёрнуто (A-12, ТЗ 4.9: в фоне ничего не считается).
class RoundTimer {
  RoundTimer({required this.limit, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Duration limit;
  final DateTime Function() _clock;
  Duration _accumulated = Duration.zero;
  DateTime? _runningSince;

  bool get isRunning => _runningSince != null;

  Duration get elapsed {
    final since = _runningSince;
    final live = since == null ? Duration.zero : _clock().difference(since);
    final total = _accumulated + live;
    return total > limit ? limit : total;
  }

  Duration get remaining => limit - elapsed;
  bool get expired => elapsed >= limit;

  /// Новый вопрос: обнулить и запустить.
  void restart() {
    _accumulated = Duration.zero;
    _runningSince = _clock();
  }

  void pause() {
    final since = _runningSince;
    if (since == null) return;
    _accumulated += _clock().difference(since);
    _runningSince = null;
  }

  void resume() {
    if (_runningSince != null || expired) return;
    _runningSince = _clock();
  }
}
