#!/usr/bin/env python3
"""Печатает дерево кадра макета с абсолютными координатами — справочник геометрии экранов.

Запуск: python3 tools/design/dump_scene.py tools/design/source/scenes/S.json home-2 [ru|ky]
(сначала tools/design/extract_banks.py).
"""
import json
import sys

f, sid = sys.argv[1], sys.argv[2]
lang = sys.argv[3] if len(sys.argv) > 3 else 'ru'
S = json.load(open(f))
scenes = S['scenes'] if isinstance(S, dict) and 'scenes' in S else S
if isinstance(scenes, dict):
    sc = scenes[sid]
else:
    sc = next((s for s in scenes if s.get('id') == sid), None)
    if sc is None: sc = scenes[int(sid)]
root = sc['root'] if 'root' in sc else sc
print('##', sc.get('id'), sc.get('number'), sc.get('name'), sc.get('state'))
if sc.get('notes'): print('notes:', sc['notes'])
def txt(n):
    l = n.get('lines') or {}
    v = l.get(lang) or l.get('ky')
    return ' / '.join(v) if v else ''
def walk(n, d=0, ox=0, oy=0):
    t = n.get('type')
    x = n.get('x', 0); y = n.get('y', 0)
    ax, ay = ox + x, oy + y
    attrs = []
    for k in ['bg','border','radius','layout','gap','pad','align','justify','opacity','component','action','key','style','size','lh','weight','color','bind','prop','aria','state','dash','strokeWidth','fill','stroke']:
        if k in n and n[k] not in (None, 0, False, '') and not (k=='opacity' and n[k]==1):
            attrs.append(f'{k}={n[k]}')
    extra = ''
    if t == 'text': extra = ' "' + txt(n) + '"'
    print('  '*d + f'{t} [{x:g},{y:g} {n.get("w",0):g}x{n.get("h",0):g}] abs({ax:g},{ay:g})' + extra + ' ' + ' '.join(attrs))
    for c in n.get('children', []) or []:
        walk(c, d+1, ax, ay)
walk(root)
