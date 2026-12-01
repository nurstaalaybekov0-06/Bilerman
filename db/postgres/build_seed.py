#!/usr/bin/env python3
"""Собирает seed_content.sql из assets/content/*.json, game_config.json и l10n.

Только стандартная библиотека. Запуск из корня репозитория:
    python3 db/postgres/build_seed.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'assets' / 'content'
OUT = Path(__file__).with_name('seed_content.sql')

GAMES = ['tuugandar', 'jylkychy', 'malchy', 'chechen', 'dastorkon']
YURT_ORDER = ['kerege', 'uuk', 'eshik', 'tuurduk', 'chiy', 'tunduk']  # YurtPart в game_id.dart
SEX = {'m': 'male', 'f': 'female', 'male': 'male', 'female': 'female'}


def load(name):
    return json.loads((CONTENT / f'{name}.json').read_text(encoding='utf-8'))['items']


def lit(v):
    if v is None:
        return 'NULL'
    if isinstance(v, bool):
        return 'TRUE' if v else 'FALSE'
    if isinstance(v, (int, float)):
        return repr(v)
    return "'" + str(v).replace("'", "''") + "'"


out = []


def insert(table, cols, rows):
    rows = list(rows)
    if not rows:
        return
    out.append(f'INSERT INTO {table} ({", ".join(cols)}) VALUES')
    out.append(',\n'.join('  (' + ', '.join(lit(v) for v in r) + ')' for r in rows) + ';\n')


# ── игры и юрта ───────────────────────────────────────────────────────────────
config = json.loads((ROOT / 'assets/config/game_config.json').read_text(encoding='utf-8'))
arb = {lang: json.loads((ROOT / f'lib/l10n/app_{lang}.arb').read_text(encoding='utf-8')) for lang in ('ky', 'ru')}
parts = config['yurt']['parts']

insert('yurt_parts', ['id', 'sort_order'], [(p, i + 1) for i, p in enumerate(YURT_ORDER)])
insert('games', ['id', 'sort_order', 'name', 'subtitle_ky', 'subtitle_ru', 'yurt_part'], [
    (g, i + 1, arb['ru'][f'game{g.capitalize()}'],
     arb['ky'][f'game{g.capitalize()}Subtitle'], arb['ru'][f'game{g.capitalize()}Subtitle'], parts[g])
    for i, g in enumerate(GAMES)
])

# ── справочники ───────────────────────────────────────────────────────────────
insert('kinship_terms', ['id', 'name_ky', 'name_ru', 'category', 'review'],
       [(t['id'], t['name_ky'], t['name_ru'], t['category'], t['review']) for t in load('kinship_terms')])

seen = set()
gloss = []
for g in load('glossary'):
    if (g['ky'], g['ru']) not in seen:
        seen.add((g['ky'], g['ru']))
        gloss.append((g['ky'], g['ru']))
insert('glossary', ['term_ky', 'term_ru'], gloss)

trees = load('trees')
insert('family_trees', ['id'], [(t['id'],) for t in trees])
insert('tree_nodes', ['tree_id', 'node_id', 'sex', 'gen', 'col', 'label_ky', 'label_ru', 'is_me'], [
    (t['id'], n['id'], SEX[n['sex']], n['gen'], n['col'], n.get('label_ky'), n.get('label_ru'), n.get('me', False))
    for t in trees for n in t['nodes']
])
for t in trees:
    assert sum(n.get('me', False) for n in t['nodes']) == 1, f'{t["id"]}: нужен ровно один узел "me"'
insert('tree_couples', ['tree_id', 'husband_id', 'wife_id'],
       [(t['id'], a, b) for t in trees for a, b in t['couples']])
insert('tree_parents', ['tree_id', 'child_id', 'parent_id'],
       [(t['id'], child, p) for t in trees for child, ps in t['children'].items() for p in ps])

colors = load('horse_colors')
insert('horse_colors', ['id', 'name_ky', 'name_ru', 'sample_image', 'review'],
       [(c['id'], c['name_ky'], c['name_ru'], c['sample_image'], c['review']) for c in colors])
insert('horse_color_images', ['color_id', 'pos', 'image'],
       [(c['id'], i, img) for c in colors for i, img in enumerate(c['images'])])

insert('relatives', ['id', 'name_ky', 'name_ru', 'avatar', 'review'],
       [(r['id'], r['name_ky'], r['name_ru'], r['avatar'], r['review']) for r in load('relatives')])
insert('ustukans', ['id', 'name_ky', 'name_ru', 'image', 'review'],
       [(u['id'], u['name_ky'], u['name_ru'], u['image'], u['review']) for u in load('ustukans')])

livestock = load('livestock')
insert('species', ['id', 'name_ky', 'name_ru'], [(s['id'], s['name_ky'], s['name_ru']) for s in livestock])
insert('age_names', ['id', 'species_id', 'name_ky', 'name_ru', 'age_ky', 'age_ru', 'review'], [
    (a['id'], s['id'], a['name_ky'], a['name_ru'], a['age_ky'], a['age_ru'], a.get('review', 'needs_expert'))
    for s in livestock for a in s['ages']
])
insert('species_stages', ['species_id', 'pos', 'age_name_id'],
       [(s['id'], i, a) for s in livestock for i, a in enumerate(s.get('stages', []))])

# ── вопросы с вариантами ──────────────────────────────────────────────────────
questions, options, lines = [], [], []
for game in ('tuugandar', 'malchy', 'chechen'):
    for q in load(game):
        questions.append((
            q['id'], q['game'], q['level'], q['prompt_ky'], q['prompt_ru'], q['correct'],
            q['explanation_ky'], q['explanation_ru'], q.get('review', 'needs_expert'),
            q.get('tree'), q.get('target'), SEX.get(q.get('perspective')),
            q.get('species'), q.get('age_ky'), q.get('age_ru'),
            q.get('mode'), q.get('meaning_ru'),
        ))
        options += [(q['id'], i, o) for i, o in enumerate(q['options'])]
        ru = q.get('lines_ru') or []
        lines += [(q['id'], i, l, ru[i] if i < len(ru) else None) for i, l in enumerate(q.get('lines') or [])]
insert('questions', ['id', 'game', 'level', 'prompt_ky', 'prompt_ru', 'correct_pos', 'explanation_ky',
                     'explanation_ru', 'review', 'tree_id', 'target_node', 'perspective', 'species_id',
                     'age_ky', 'age_ru', 'chechen_mode', 'meaning_ru'], questions)
insert('question_options', ['question_id', 'pos', 'text'], options)
insert('question_lines', ['question_id', 'pos', 'line_ky', 'line_ru'], lines)

# ── Жылкычы ───────────────────────────────────────────────────────────────────
horses = load('jylkychy')
insert('horse_tasks', ['id', 'level', 'image', 'horse_color', 'explanation_ky', 'explanation_ru', 'review'], [
    (h['id'], h['level'], h['image'], h['horse_color'], h['explanation_ky'], h['explanation_ru'], h['review'])
    for h in horses
])
insert('horse_task_pens', ['task_id', 'pos', 'color_id'],
       [(h['id'], i, c) for h in horses for i, c in enumerate(h['pens'])])

# ── Дасторкон ─────────────────────────────────────────────────────────────────
dishes = load('dastorkon')
tasks, seats, pieces, recipients = [], [], [], []
for d in dishes:
    tasks.append((d['id'], d['level'], d.get('situation_ky'), d.get('situation_ru'), d.get('region'),
                  d.get('guest'), d.get('guest_after', 0), d['explanation_ky'], d['explanation_ru'], d['review']))
    seats += [(d['id'], i, r) for i, r in enumerate(d['seats'])]
    # Один устукан: correct_recipients — список id; «Всё блюдо»: список списков (как parser.dart).
    if 'ustukans' in d:
        ust, rec = d['ustukans'], d['correct_recipients']
    else:
        ust, rec = [d['ustukan']], [d['correct_recipients']]
    assert len(ust) == len(rec), d['id']
    nky, nru = d.get('piece_notes_ky') or [], d.get('piece_notes_ru') or []
    for i, u in enumerate(ust):
        pieces.append((d['id'], i, u, nky[i] if i < len(nky) else None, nru[i] if i < len(nru) else None))
        recipients += [(d['id'], i, r) for r in dict.fromkeys(rec[i])]
insert('dastorkon_tasks', ['id', 'level', 'situation_ky', 'situation_ru', 'region', 'guest', 'guest_after',
                           'explanation_ky', 'explanation_ru', 'review'], tasks)
insert('dastorkon_seats', ['task_id', 'pos', 'relative_id'], seats)
insert('dastorkon_pieces', ['task_id', 'pos', 'ustukan_id', 'note_ky', 'note_ru'], pieces)
insert('dastorkon_recipients', ['task_id', 'piece_pos', 'relative_id'], recipients)

# ── Сборки ────────────────────────────────────────────────────────────────────
asm = load('assemble')
insert('assemble_tasks', ['id', 'kind', 'level', 'prompt_ky', 'prompt_ru', 'explanation_ky', 'explanation_ru',
                          'note_ky', 'note_ru'], [
    (a['id'], a['kind'], a['level'], a['prompt']['ky'], a['prompt']['ru'], a['explanation']['ky'],
     a['explanation']['ru'], (a.get('note') or {}).get('ky'), (a.get('note') or {}).get('ru'))
    for a in asm
])
for a in asm:
    assert len(a['slots']) == len(a['solution']), a['id']
insert('assemble_slots', ['task_id', 'pos', 'label_ky', 'label_ru', 'portrait', 'solution'], [
    (a['id'], i, s['ky'], s['ru'], s.get('portrait'), a['solution'][i]) for a in asm for i, s in enumerate(a['slots'])
])
insert('assemble_tiles', ['task_id', 'pos', 'text_ky', 'text_ru'],
       [(a['id'], i, t['ky'], t['ru']) for a in asm for i, t in enumerate(a['tiles'])])

OUT.write_text(
    '-- Сгенерировано db/postgres/build_seed.py из assets/content — не редактировать вручную.\n'
    'SET search_path = bilerman;\nBEGIN;\n\n' + '\n'.join(out) + '\nCOMMIT;\n',
    encoding='utf-8',
)
print(f'{OUT.relative_to(ROOT)}: {len(questions)} вопросов, {len(horses)} лошадей, '
      f'{len(dishes)} блюд, {len(asm)} сборок')
