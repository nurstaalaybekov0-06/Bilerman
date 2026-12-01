/// Причина изменения баланса — колонка `ledger.reason`.
enum LedgerReason {
  answer('answer'),
  speedBonus('speed_bonus'),
  dishBonus('dish_bonus'),
  levelBonus('level_bonus'),
  hint('hint'),
  daily('daily'),
  exam('exam');

  const LedgerReason(this.id);
  final String id;

  static LedgerReason? tryParse(String raw) {
    for (final r in values) {
      if (r.id == raw) return r;
    }
    return null;
  }
}

class InsufficientBalance implements Exception {
  InsufficientBalance(this.balance, this.delta);
  final int balance;
  final int delta;

  @override
  String toString() => 'InsufficientBalance(balance: $balance, delta: $delta)';
}

/// Единственное правило кошелька: баланс не уходит в минус (ТЗ 4.2).
/// Списание больше баланса отклоняется целиком, а не «обрезается до нуля».
int applyToBalance(int balance, int delta) {
  if (balance < 0) throw StateError('баланс уже отрицательный: $balance');
  final next = balance + delta;
  if (next < 0) throw InsufficientBalance(balance, delta);
  return next;
}
