/// Пять мини-игр. `id` совпадает с полем `game` в контенте (ТЗ 4.6).
enum GameId {
  tuugandar('tuugandar'),
  jylkychy('jylkychy'),
  malchy('malchy'),
  chechen('chechen'),
  dastorkon('dastorkon');

  const GameId(this.id);

  final String id;

  static GameId? tryParse(String? raw) {
    for (final g in values) {
      if (g.id == raw) return g;
    }
    return null;
  }
}

/// Части юрты (ТЗ 4.2). Порядок — порядок сборки на иллюстрации.
enum YurtPart {
  kerege('kerege'),
  uuk('uuk'),
  eshik('eshik'),
  tuurduk('tuurduk'),
  chiy('chiy'),
  tunduk('tunduk');

  const YurtPart(this.id);

  final String id;

  static YurtPart? tryParse(String? raw) {
    for (final p in values) {
      if (p.id == raw) return p;
    }
    return null;
  }
}
