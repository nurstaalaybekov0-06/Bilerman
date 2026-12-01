import 'dart:convert';

import 'package:bilerman_core/bilerman_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// Минимальный корректный набор контента всех игр.
Map<String, List<Map<String, Object?>>> fixture() => {
  ContentFiles.kinshipTerms: [
    for (final (id, ky, cat) in [
      ('tayake', 'Таяке', 'blood'),
      ('aga', 'Ага', 'blood'),
      ('jeen', 'Жээн', 'blood'),
      ('baike', 'Байке', 'blood'),
      ('jenge', 'Жеңе', 'marriage'),
    ])
      {'id': 'term-$id', 'name_ky': ky, 'name_ru': ky, 'category': cat},
  ],
  ContentFiles.trees: [
    {
      'id': 'tree-a',
      'nodes': [
        {'id': 'me', 'sex': 'm', 'gen': 0, 'col': 1, 'me': true},
        {'id': 'mom', 'sex': 'f', 'gen': -1, 'col': 1, 'label_ky': 'Апаң', 'label_ru': 'Мама'},
        {'id': 'dad', 'sex': 'm', 'gen': -1, 'col': 0},
        {'id': 'uncle', 'sex': 'm', 'gen': -1, 'col': 2},
        {'id': 'gpa', 'sex': 'm', 'gen': -2, 'col': 1},
        {'id': 'gma', 'sex': 'f', 'gen': -2, 'col': 2},
      ],
      'couples': [
        ['dad', 'mom'],
        ['gpa', 'gma'],
      ],
      'children': {
        'me': ['dad', 'mom'],
        'mom': ['gpa', 'gma'],
        'uncle': ['gpa', 'gma'],
      },
    },
  ],
  ContentFiles.forGame(GameId.tuugandar): [
    {
      'id': 'tg-1',
      'game': 'tuugandar',
      'level': 1,
      'tree': 'tree-a',
      'target': 'uncle',
      'prompt_ky': 'Ким?',
      'prompt_ru': 'Кто?',
      'options': ['Таяке', 'Ага', 'Жээн', 'Байке'],
      'correct': 0,
      'explanation_ky': 'Апаңдын агасы — таяке.',
      'explanation_ru': 'Брат мамы — таяке.',
      'review': 'needs_expert',
    },
  ],
  ContentFiles.horseColors: [
    for (final c in ['ker', 'boz', 'chaar'])
      {
        'id': c,
        'name_ky': c,
        'name_ru': c,
        'sample_image': 'h/$c-s.webp',
        'images': ['h/$c-1.webp', 'h/$c-2.webp', 'h/$c-3.webp'],
      },
  ],
  ContentFiles.forGame(GameId.jylkychy): [
    {
      'id': 'jy-1',
      'game': 'jylkychy',
      'level': 1,
      'image': 'h/ker-1.webp',
      'horse_color': 'ker',
      'pens': ['ker', 'boz', 'chaar'],
      'explanation_ky': 'Кер',
      'explanation_ru': 'Кер',
    },
  ],
  ContentFiles.livestock: [
    {
      'id': 'jylky',
      'name_ky': 'Жылкы',
      'name_ru': 'Лошадь',
      'ages': [
        {'id': 'kulun', 'name_ky': 'Кулун', 'name_ru': 'жеребёнок', 'age_ky': '1 жашка чейин', 'age_ru': 'до 1 года'},
      ],
    },
  ],
  ContentFiles.forGame(GameId.malchy): [
    {
      'id': 'ml-1',
      'game': 'malchy',
      'level': 1,
      'species': 'jylky',
      'age_ky': '1 жашка чейин',
      'age_ru': 'до 1 года',
      'prompt_ky': 'Аты ким?',
      'prompt_ru': 'Как называется?',
      'options': ['Кулун', 'Козу', 'Улак', 'Музоо'],
      'correct': 0,
      'explanation_ky': 'Кулун',
      'explanation_ru': 'Кулун',
    },
  ],
  ContentFiles.forGame(GameId.chechen): [
    {
      'id': 'ch-1',
      'game': 'chechen',
      'level': 1,
      'mode': 'makal',
      'prompt_ky': 'Эмгек түбү — ___.',
      'prompt_ru': 'Дополните пословицу',
      'meaning_ru': 'Труд приносит достаток.',
      'options': ['береке', 'алтын', 'күмүш', 'нан'],
      'correct': 0,
      'explanation_ky': '…',
      'explanation_ru': '…',
    },
  ],
  ContentFiles.relatives: [
    for (final r in ['chong_ata', 'chong_ene', 'ata', 'ene', 'tayake', 'kelin'])
      {'id': r, 'name_ky': r, 'name_ru': r, 'avatar': 'r/$r.webp'},
  ],
  ContentFiles.ustukans: [
    for (final u in ['bash', 'jambash', 'kashka', 'kar', 'too'])
      {'id': u, 'name_ky': u, 'name_ru': u, 'image': 'u/$u.webp'},
  ],
  ContentFiles.forGame(GameId.dastorkon): [
    {
      'id': 'ds-1',
      'game': 'dastorkon',
      'level': 1,
      'ustukan': 'bash',
      'seats': ['chong_ata', 'chong_ene', 'ata', 'ene'],
      'situation_ky': 'Баш чоң атага',
      'situation_ru': 'Голову — дедушке',
      'correct_recipients': ['chong_ata'],
      'explanation_ky': '…',
      'explanation_ru': '…',
    },
    {
      'id': 'ds-2',
      'game': 'dastorkon',
      'level': 2,
      'ustukans': ['bash', 'jambash', 'kashka', 'kar'],
      'seats': ['chong_ata', 'chong_ene', 'ata', 'ene', 'tayake', 'kelin'],
      'situation_ky': 'Той',
      'situation_ru': 'Праздник',
      'correct_recipients': [
        ['chong_ata'],
        ['chong_ata', 'tayake'],
        ['ata'],
        ['kelin'],
      ],
      'explanation_ky': '…',
      'explanation_ru': '…',
    },
  ],
};

Map<String, String?> encode(Map<String, List<Map<String, Object?>>> f) => {
  for (final e in f.entries) e.key: jsonEncode({'version': 1, 'items': e.value}),
};

AssetInfo? goodAssets(String path) => const AssetInfo(bytes: 40 * 1024, isWebp: true);

ContentBundle parse(Map<String, String?> files, {AssetProbe? assets = goodAssets}) =>
    parseContent(files, config: realConfig(), assets: assets);

void main() {
  test('REQ-4.6-02 / REQ-4.6-13 / REQ-4.6-15: корректный контент и справочники разбираются, все 5 игр доступны', () {
    final b = parse(encode(fixture()));
    expect(b.issues.where((i) => i.isError), isEmpty, reason: b.issues.join('\n'));
    expect(b.games.keys.toSet(), GameId.values.toSet());
    final q = b.games[GameId.tuugandar]!.tasks.single as OptionQuestion;
    expect((q.treeId, q.target, q.correctOption), ('tree-a', 'uncle', 'Таяке'));
    final dish = b.games[GameId.dastorkon]!.tasks[1] as DastorkonTask;
    expect(dish.isWholeDish, isTrue);
    expect(dish.correctRecipients[1], {'chong_ata', 'tayake'});
  });

  test('REQ-4.3-27 / REQ-4.8-18: проверка по correct_recipients; один родственник — несколько кусков', () {
    final b = parse(encode(fixture()));
    final single = b.games[GameId.dastorkon]!.tasks[0] as DastorkonTask;
    expect(single.accepts(0, 'chong_ata'), isTrue);
    expect(single.accepts(0, 'ata'), isFalse);
    final dish = b.games[GameId.dastorkon]!.tasks[1] as DastorkonTask;
    expect(dish.accepts(1, 'tayake'), isTrue, reason: 'допускается несколько верных получателей');
    expect(dish.accepts(0, 'chong_ata') && dish.accepts(1, 'chong_ata'), isTrue);
  });

  group('REQ-4.4-03: битый или отсутствующий файл — игра недоступна, остальные работают', () {
    test('отсутствует файл игры', () {
      final files = encode(fixture())..[ContentFiles.forGame(GameId.chechen)] = null;
      final b = parse(files);
      expect(b.isAvailable(GameId.chechen), isFalse);
      expect(b.errorsFor(GameId.chechen).single.message, contains('отсутствует'));
      expect(b.games.length, 4);
    });

    test('битый JSON', () {
      final files = encode(fixture())..[ContentFiles.forGame(GameId.malchy)] = '{"items": [';
      final b = parse(files);
      expect(b.isAvailable(GameId.malchy), isFalse);
      expect(b.errorsFor(GameId.malchy).single.message, contains('битый JSON'));
    });

    test('пустой файл и неверная обёртка', () {
      final files = encode(fixture())
        ..[ContentFiles.forGame(GameId.malchy)] = ''
        ..[ContentFiles.forGame(GameId.chechen)] = '[1,2]';
      final b = parse(files);
      expect(b.isAvailable(GameId.malchy), isFalse);
      expect(b.isAvailable(GameId.chechen), isFalse);
    });

    test('файл без заданий — игра недоступна', () {
      final f = fixture();
      f[ContentFiles.forGame(GameId.malchy)]!.clear();
      final b = parse(encode(f));
      expect(b.isAvailable(GameId.malchy), isFalse);
      expect(b.errorsFor(GameId.malchy).single.message, contains('нет ни одного задания'));
    });

    test('битый справочник выключает только свои игры', () {
      final files = encode(fixture())..[ContentFiles.relatives] = null;
      final b = parse(files);
      expect(b.isAvailable(GameId.dastorkon), isFalse);
      expect(b.isAvailable(GameId.tuugandar), isTrue);
    });
  });

  group('REQ-4.6-11: схема вопроса с вариантами', () {
    Map<String, Object?> q(Map<String, List<Map<String, Object?>>> f) =>
        f[ContentFiles.forGame(GameId.tuugandar)]!.first;

    test('нет пары ky/ru — ошибка', () {
      final f = fixture();
      q(f).remove('prompt_ru');
      expect(parse(encode(f)).errorsFor(GameId.tuugandar).single.path, contains('prompt_ru'));
    });

    test('вариантов не 4 — ошибка', () {
      final f = fixture();
      (q(f)['options'] as List<Object?>).removeLast();
      expect(parse(encode(f)).isAvailable(GameId.tuugandar), isFalse);
    });

    test('correct вне массива — ошибка', () {
      final f = fixture();
      q(f)['correct'] = 4;
      expect(parse(encode(f)).isAvailable(GameId.tuugandar), isFalse);
    });

    test('уровень вне 1–3 — ошибка', () {
      final f = fixture();
      q(f)['level'] = 4;
      expect(parse(encode(f)).isAvailable(GameId.tuugandar), isFalse);
    });

    test('ссылка на несуществующее дерево или узел — ошибка', () {
      final f = fixture();
      q(f)['target'] = 'nobody';
      expect(parse(encode(f)).errorsFor(GameId.tuugandar).single.message, contains('нет узла'));
    });

    test('вариант не из справочника терминов — ошибка', () {
      final f = fixture();
      (q(f)['options'] as List<Object?>)[1] = 'Абракадабра';
      expect(parse(encode(f)).isAvailable(GameId.tuugandar), isFalse);
    });

    test('повтор id между файлами — ошибка', () {
      final f = fixture();
      f[ContentFiles.forGame(GameId.malchy)]!.first['id'] = 'tg-1';
      expect(parse(encode(f)).isAvailable(GameId.malchy), isFalse);
    });

    test('пословица без пропуска — ошибка', () {
      final f = fixture();
      f[ContentFiles.forGame(GameId.chechen)]!.first['prompt_ky'] = 'Эмгек түбү — береке.';
      expect(parse(encode(f)).isAvailable(GameId.chechen), isFalse);
    });

    test('ответ Малчы не из возрастных названий вида — ошибка', () {
      final f = fixture();
      f[ContentFiles.forGame(GameId.malchy)]!.first['correct'] = 1;
      expect(parse(encode(f)).isAvailable(GameId.malchy), isFalse);
    });

    test('REQ-4.8-33: точка зрения должна совпадать с полом «Сен» на дереве', () {
      final f = fixture();
      q(f)['perspective'] = 'female';
      expect(parse(encode(f)).errorsFor(GameId.tuugandar).single.path, contains('perspective'));
      q(f)['perspective'] = 'male';
      final b = parse(encode(f));
      expect((b.games[GameId.tuugandar]!.tasks.single as OptionQuestion).perspective, Sex.male);
    });

    test('без поля review запись считается непроверенной', () {
      final b = parse(encode(fixture()));
      expect(b.games[GameId.jylkychy]!.tasks.single.review, ReviewStatus.needsExpert);
    });
  });

  group('REQ-4.6-14: схема Жылкычы', () {
    Map<String, Object?> t(Map<String, List<Map<String, Object?>>> f) =>
        f[ContentFiles.forGame(GameId.jylkychy)]!.first;

    test('число загонов не по уровню — ошибка (L1 = 3)', () {
      final f = fixture();
      (t(f)['pens'] as List<Object?>).removeLast();
      expect(parse(encode(f)).isAvailable(GameId.jylkychy), isFalse);
    });

    test('масти лошади нет среди загонов — ошибка', () {
      final f = fixture();
      t(f)['pens'] = ['boz', 'chaar', 'boz'];
      expect(parse(encode(f)).isAvailable(GameId.jylkychy), isFalse);
    });
  });

  group('REQ-4.6-12 / REQ-4.6-17: схема Дасторкон', () {
    List<Map<String, Object?>> d(Map<String, List<Map<String, Object?>>> f) =>
        f[ContentFiles.forGame(GameId.dastorkon)]!;

    test('REQ-4.3-31: L1 — за столом не те 4 родственника — ошибка', () {
      final f = fixture();
      d(f).first['seats'] = ['chong_ata', 'chong_ene', 'ata', 'tayake'];
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });

    test('получатель не за столом — ошибка', () {
      final f = fixture();
      d(f).first['correct_recipients'] = ['kelin'];
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });

    test('«Всё блюдо»: число кусков не по уровню (L2 = 4) — ошибка', () {
      final f = fixture();
      (d(f)[1]['ustukans'] as List<Object?>).removeLast();
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });

    test('«Всё блюдо»: получатели не на каждый кусок — ошибка', () {
      final f = fixture();
      (d(f)[1]['correct_recipients'] as List<Object?>).removeLast();
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });

    test('REQ-4.3-31: L1–L2 без текста-ориентира — ошибка', () {
      final f = fixture();
      d(f).first
        ..remove('situation_ky')
        ..remove('situation_ru');
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });

    test('ссылка на несуществующий устукан — ошибка', () {
      final f = fixture();
      d(f).first['ustukan'] = 'zzz';
      expect(parse(encode(f)).isAvailable(GameId.dastorkon), isFalse);
    });
  });

  group('REQ-4.9-06: изображения', () {
    test('нет файла — ошибка', () {
      final b = parse(encode(fixture()), assets: (p) => p == 'h/ker-1.webp' ? null : goodAssets(p));
      expect(b.isAvailable(GameId.jylkychy), isFalse);
    });

    test('не WebP — ошибка', () {
      final b = parse(encode(fixture()), assets: (p) => AssetInfo(bytes: 10, isWebp: !p.startsWith('u/')));
      expect(b.isAvailable(GameId.dastorkon), isFalse);
    });

    test('больше 200 КБ — ошибка, ровно 200 КБ — норма', () {
      AssetInfo? big(String p) => AssetInfo(bytes: p.startsWith('r/') ? 200 * 1024 + 1 : 200 * 1024, isWebp: true);
      final b = parse(encode(fixture()), assets: big);
      expect(b.isAvailable(GameId.dastorkon), isFalse);
      expect(b.isAvailable(GameId.jylkychy), isTrue);
    });
  });

  group('отчёт об объёмах (ТЗ 4.3)', () {
    test('REQ-4.3-02 / REQ-4.3-21 / REQ-4.3-32: нехватка видна в отчёте', () {
      final lines = volumeReport(parse(encode(fixture())), realConfig());
      VolumeLine line(String what) => lines.firstWhere((l) => l.what == what);
      expect((line('вопросов').have, line('вопросов').need, line('вопросов').ok), (1, 60, false));
      expect(line('пословиц').need, 50);
      expect(line('загадок').need, 30);
      // Устуканов — 10 по макету (решение 2026-10-09; в ТЗ 4.3 — 12).
      expect(line('устуканов').need, 10);
      expect(line('заданий').need, 40);
    });

    test('REQ-4.3-13: масти и изображения (по макету — одно на масть, решение 2026-10-09)', () {
      final lines = volumeReport(parse(encode(fixture())), realConfig());
      final colors = lines.firstWhere((l) => l.what.startsWith('мастей'));
      expect((colors.have, colors.need), (3, 6));
      expect(lines.firstWhere((l) => l.what == 'изображений масти ker').ok, isTrue);
    });

    test('REQ-4.3-16: покрытие возрастных названий', () {
      final lines = volumeReport(parse(encode(fixture())), realConfig());
      final ages = lines.firstWhere((l) => l.what.contains('Жылкы'));
      expect((ages.have, ages.need), (1, 1));
    });

    test('непроверенных записей считается', () {
      expect(needsExpertCount(parse(encode(fixture()))), greaterThan(0));
    });
  });
}
