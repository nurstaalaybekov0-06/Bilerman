#!/usr/bin/env python3
"""REQ-4.6-06: шрифты лежат в проекте и содержат кыргызские буквы ң ө ү (и заглавные)."""
import glob
import sys

from fontTools.ttLib import TTFont

REQUIRED = "ңөүҢӨҮ" + "абвгдеёжзийклмнопрстуфхцчшщъыьэюяАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ" + "0123456789«»—–·×"
fonts = sorted(glob.glob("assets/fonts/*.ttf"))
if not fonts:
    print("✗ нет шрифтов в assets/fonts")
    sys.exit(1)
failed = False
for path in fonts:
    cmap = TTFont(path).getBestCmap()
    missing = [c for c in REQUIRED if ord(c) not in cmap]
    if missing:
        failed = True
        print(f"✗ {path}: нет глифов {''.join(missing)}")
    else:
        print(f"✓ {path}: ң ө ү Ң Ө Ү и кириллица на месте")

# Все символы строк интерфейса и контента должны быть в обоих семействах: Golos Text
# (интерфейс) и Piazzolla (вопросы, пословицы) — иначе «квадраты».
import json
import os

cmap = set(TTFont("assets/fonts/GolosText-Regular.ttf").getBestCmap()) & set(
    TTFont("assets/fonts/Piazzolla-SemiBold.ttf").getBestCmap()
)
texts = []
for path in glob.glob("lib/l10n/*.arb") + glob.glob("assets/content/*.json"):
    texts.append((path, open(path, encoding="utf-8").read()))
for path, text in texts:
    data = json.loads(text)

    def walk(v):
        if isinstance(v, str):
            yield v
        elif isinstance(v, dict):
            for x in v.values():
                yield from walk(x)
        elif isinstance(v, list):
            for x in v:
                yield from walk(x)

    chars = {ch for s in walk(data) for ch in s if not ch.isspace()}
    missing = sorted(ch for ch in chars if ord(ch) not in cmap)
    if missing:
        failed = True
        print(f"✗ {path}: в шрифтах нет символов {' '.join(missing)}")
# Строки в коде (подписи, разделители «·», «—») — тоже только из шрифта.
import re

for path in glob.glob("lib/**/*.dart", recursive=True) + glob.glob("packages/bilerman_core/lib/**/*.dart", recursive=True):
    if os.sep + "l10n" + os.sep in path:
        continue
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        if line.strip().startswith("//"):
            continue
        for m in re.finditer(r"'(?:[^'\\]|\\.)*'", line.split(" // ")[0]):
            bad = sorted({ch for ch in m.group(0) if ord(ch) > 127 and not ch.isspace() and ord(ch) not in cmap})
            if bad:
                failed = True
                print(f"✗ {path}:{n}: в шрифтах нет символов {' '.join(bad)}")
if not failed:
    print("✓ все символы строк l10n, контента и кода есть в шрифте")
sys.exit(1 if failed else 0)
