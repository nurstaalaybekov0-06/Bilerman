import 'package:bilerman_core/bilerman_core.dart';

/// Русская подпись к кыргызскому термину (плитки ответов, список ошибок — макет: «Таяке / дядя по матери»).
/// Ищет в справочниках контента: термины родства, возраст скота, виды, масти, родственники,
/// устуканы и общий словарь. В кыргызском интерфейсе подпись тоже русская — это перевод термина (D02).
String? translationOf(ContentBundle content, String ky, String lang) {
  final key = _norm(ky);
  final cache = _cache[content] ??= _build(content);
  return cache[key];
}

final Expando<Map<String, String>> _cache = Expando();

String _norm(String s) => s.trim().toLowerCase();

Map<String, String> _build(ContentBundle c) {
  final out = <String, String>{};
  void add(Bilingual b) => out.putIfAbsent(_norm(b.ky), () => b.ru);
  for (final e in c.glossary.entries) {
    out.putIfAbsent(_norm(e.key), () => e.value);
  }
  for (final t in c.kinshipTerms.values) {
    add(t.name);
  }
  for (final s in c.species.values) {
    add(s.name);
    for (final a in s.ages) {
      add(a.name);
    }
  }
  for (final h in c.horseColors.values) {
    add(h.name);
  }
  for (final r in c.relatives.values) {
    add(r.name);
  }
  for (final u in c.ustukans.values) {
    add(u.name);
  }
  return out;
}
