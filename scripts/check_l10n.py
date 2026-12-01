#!/usr/bin/env python3
"""REQ-4.2-03 (паритет ключей): одинаковый набор ключей ky/ru и одинаковые плейсхолдеры."""
import json
import re
import sys

ky = json.load(open("lib/l10n/app_ky.arb", encoding="utf-8"))
ru = json.load(open("lib/l10n/app_ru.arb", encoding="utf-8"))
keys = lambda d: {k for k in d if not k.startswith("@")}
ok = True
for name, a, b in (("ru", ky, ru), ("ky", ru, ky)):
    missing = keys(a) - keys(b)
    if missing:
        ok = False
        print(f"✗ в app_{name}.arb нет ключей: {sorted(missing)}")


def placeholders(s):
    # Верхний уровень ICU: {name} и {name, plural, ...}
    return set(re.findall(r"\{(\w+)(?:[,}])", s))


for k in keys(ky) & keys(ru):
    if placeholders(ky[k]) != placeholders(ru[k]):
        ok = False
        print(f"✗ {k}: плейсхолдеры ky {placeholders(ky[k])} ≠ ru {placeholders(ru[k])}")
    if not ky[k].strip() or not ru[k].strip():
        ok = False
        print(f"✗ {k}: пустая строка")
print(f"{'✓' if ok else '✗'} l10n: {len(keys(ky))} ключей ky, {len(keys(ru))} ключей ru")
sys.exit(0 if ok else 1)
