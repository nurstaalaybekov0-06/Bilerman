#!/usr/bin/env python3
"""Достаёт из HTML-прототипа макета (этапы 0 и 5) данные, нужные приложению:
банки вопросов (QDATA, H_DATA, T_DATA, P_DATA), токены дизайн-системы (D) и
модели экранов (S…S5) — как JSON в tools/design/source/.

Запуск: python3 tools/design/extract_banks.py ~/Documents/design-bilerman
Модели экранов (S*.json, VIEWS) большие — пишутся в tools/design/source/scenes/
(в .gitignore): это справочник геометрии, приложение их не читает.
"""
import json
import os
import re
import sys

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "source")
BANKS = ["QDATA", "H_DATA", "T_DATA", "P_DATA"]
SCENES = ["S", "S2", "S3", "S4", "S5", "VIEWS", "H_VIEWS", "T_VIEWS"]


def constants(path):
    """Все `const X = {...}` / `[...]` верхнего уровня из <script> файла."""
    text = open(path, encoding="utf-8").read()
    dec = json.JSONDecoder()
    found = {}
    for m in re.finditer(r"(?:^|[;\n]|<script>)\s*const\s+([A-Za-z_$][\w$]*)\s*=\s*(?=[\[{])", text):
        try:
            obj, _ = dec.raw_decode(text, m.end())
        except ValueError:
            continue
        found.setdefault(m.group(1), obj)
    return found


def strip_data_uris(value):
    """Убирает встроенные картинки из SVG (устуканы выгружает export_assets.mjs)."""
    if isinstance(value, str):
        return re.sub(r"data:image/[a-z+]+;base64,[A-Za-z0-9+/=]+", "data:,", value)
    if isinstance(value, dict):
        return {k: strip_data_uris(v) for k, v in value.items()}
    if isinstance(value, list):
        return [strip_data_uris(v) for v in value]
    return value


def main():
    design = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Documents/design-bilerman")
    stage5 = constants(os.path.join(design, "Bilerman_stage_5.html"))
    stage0 = constants(os.path.join(design, "Bilerman_Figma_stage_0 2", "Bilerman_stage_0.html"))
    os.makedirs(os.path.join(OUT, "scenes"), exist_ok=True)

    def dump(name, obj, sub=""):
        path = os.path.join(OUT, sub, name + ".json")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, indent=1 if not sub else None)
        print(f"{path}: {os.path.getsize(path) // 1024} КБ")

    for name in BANKS:
        dump(name, stage5[name])
    dump("ASSETS", strip_data_uris(stage5["ASSETS"]))
    dump("D", stage0["D"])
    for name in SCENES:
        dump(name, strip_data_uris(stage5[name]), "scenes")


if __name__ == "__main__":
    main()
