#!/usr/bin/env python3
"""Контент из банков макета (этапы 2–5) → assets/content/. ВСЁ "needs_expert" (D12, E01–E10).

Запуск из корня проекта — после tools/design/extract_banks.py и tools/content/chechen_gen.py:
    python3 tools/content/import_design.py

Источник — tools/design/source/{QDATA,H_DATA,T_DATA,P_DATA}.json. Что пишется:
- chechen.json — свои пословицы приложения + пословицы, загадки и загадки по строчкам макета
  (id «chd-…»). Повторный запуск заменяет записи «chd-…»; своя запись с тем же текстом
  на том же уровне уступает записи макета (у макета есть переводы вариантов).
- jylkychy.json, horse_colors.json — масти, русские названия и по одной картинке на масть
  из макета (решение пользователя 2026-10-09). «Поймай лошадь» в банке макета повторяет
  уровень 3 и отдельных записей не даёт.
- dastorkon.json, ustukans.json, relatives.json — 10 устуканов и 8 родственников макета;
  «по одному» — уникальные пары «кусок — получатель» уровня (в банке каждая пара трижды, D47);
  «Всё блюдо» — срезы подряд по этим парам, как в движке макета (L2 по 4, L3 по 6);
  «Неожиданный гость» — 4 блюда P_DATA, гость занимает одно из мест уровня (D43).
- glossary.json — словарь QDATA.terms и переводы всех вариантов, плашек, мастей и кусков.
- assemble.json — «Собери дерево» и «Собери пословицу» (кадры 31, 34). Возрастная шкала
  строится генератором приложения по livestock.json (богаче банка макета, D31).
Справки по-кыргызски с «*» — временные (D12), переносятся как есть.
"""
import json
import re
import sys
from collections import Counter
from math import lcm
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools/design/source"
OUT = ROOT / "assets/content"
REVIEW = "needs_expert"
CHECHEN_PREFIX = "chd-"

PEOPLE = {
    "Чоң ата": "chong_ata", "Чоң эне": "chong_ene", "Ата": "ata", "Эне": "ene",
    "Таяке": "tayake", "Күйөө бала": "kuyoo_bala", "Келин": "kelin", "Бала": "bala",
}
COATS = {"Кер": "ker", "Чабдар": "chabdar", "Күрөң": "kuron", "Тору": "toru", "Боз": "boz", "Чаар": "chaar"}
PIECES = {
    "Баш": "bash", "Жамбаш": "jambash", "Куйрук": "kuyruk", "Далы": "daly", "Кары жилик": "karjilik",
    "Жото жилик": "jotojilik", "Төш": "tosh", "Кашка жилик": "kashkajilik", "Кабырга": "kabyrga", "Моюн": "moyun",
}
# Кусков на блюде «Всё блюдо» по уровню — как config.dish.pieces и движок макета.
DISH_PIECES = {2: 4, 3: 6}
# Подпись под вопросом «Собери дерево» (кадр 31) — одна на все задания в макете.
TREE_NOTE = {"ky": "1-үй-бүлө: күйөөнүн ата-энеси *", "ru": "Семья 1: родители жениха"}


def load(name):
    return json.loads((SRC / f"{name}.json").read_text(encoding="utf-8"))


def write(name, items, **extra):
    data = {"version": 1, **extra, "items": items}
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{name}: {len(items)}")


def fail(msg):
    sys.exit(f"import_design: {msg}")


def norm(text):
    """Текст для сравнения: без регистра, пунктуации и вида пропуска («…» / «___»)."""
    t = text.lower().replace("___", "…")
    return re.sub(r"[^\w…]+", " ", t).strip()


Q = load("QDATA")
H = load("H_DATA")
T = load("T_DATA")
P = load("P_DATA")
p2 = {}
for q in P["questions"]:
    p2.setdefault(q["mode"], []).append(q)

# ── справочники ─────────────────────────────────────────────────────────────

relatives = [
    {"id": PEOPLE[p["ky"]], "name_ky": p["ky"], "name_ru": p["ru"],
     "avatar": f"assets/images/relatives/{PEOPLE[p['ky']]}.webp", "review": REVIEW}
    for p in T["people"]
]
ustukans = [
    {"id": PIECES[p["ky"]], "name_ky": p["ky"], "name_ru": p["ru"],
     "image": f"assets/images/ustukans/{PIECES[p['ky']]}.webp", "review": REVIEW}
    for p in T["pieces"]
]
horse_colors = []
for c in H["coats"]:
    image = f"assets/images/horses/{COATS[c['ky']]}.webp"
    horse_colors.append({"id": COATS[c["ky"]], "name_ky": c["ky"], "name_ru": c["ru"],
                         "sample_image": image, "images": [image], "review": REVIEW})
for item in relatives + ustukans + horse_colors:
    for key in ("avatar", "image", "sample_image"):
        if key in item and not (ROOT / item[key]).exists():
            fail(f"нет файла {item[key]} — сначала tools/design/export_assets.mjs")

# ── «Жылкычы» ───────────────────────────────────────────────────────────────

horses = []
per_level = Counter()
for q in H["questions"]:
    level = q["level"]
    per_level[level] += 1
    pens = [COATS[c["ky"]] for c in q["choices"]]
    if pens[q["correct"]] != COATS[q["coat"]]:
        fail(f"{q['id']}: верный загон не совпадает с мастью")
    horses.append({
        "id": f"jy-{level}-{per_level[level]:02d}", "game": "jylkychy", "level": level,
        "image": f"assets/images/horses/{COATS[q['coat']]}.webp", "horse_color": COATS[q["coat"]], "pens": pens,
        "explanation_ky": q["meaning"]["ky"], "explanation_ru": q["meaning"]["ru"], "review": REVIEW,
    })
level3 = {(q["coat"], tuple(c["ky"] for c in q["choices"])) for q in H["questions"] if q["level"] == 3}
extra_catch = [q["id"] for q in p2.get("catch", []) if (q["coat"], tuple(c["ky"] for c in q["choices"])) not in level3]
if extra_catch:
    fail(f"задания «Поймай лошадь» не из уровня 3: {extra_catch} — нужен отдельный режим в контенте")

# ── «Дасторкон» ─────────────────────────────────────────────────────────────


def fact(q):
    """Справка куска, как в сводке блюда макета: KY — временно русский текст со «*» (D12)."""
    return {"ky": q["fact"] + " *", "ru": q["fact"]}


def situation(q):
    o = q.get("orient")
    return {"situation_ky": o["ky"], "situation_ru": o["ru"]} if o else {}


table = []
singles = {}
for q in T["questions"]:
    level = q["level"]
    key = (q["piece"], q["recipient"], tuple(c["ky"] for c in q["choices"]))
    if q["choices"][q["correct"]]["ky"] != q["recipient"]:
        fail(f"{q['id']}: recipient не совпадает с choices[correct]")
    if key in singles.setdefault(level, {}):
        continue
    singles[level][key] = q
    note = fact(q)
    table.append({
        "id": f"ds-{level}-{len(singles[level]):02d}", "game": "dastorkon", "level": level,
        "ustukan": PIECES[q["piece"]], "seats": [PEOPLE[c["ky"]] for c in q["choices"]], **situation(q),
        "correct_recipients": [PEOPLE[q["recipient"]]],
        "explanation_ky": note["ky"], "explanation_ru": note["ru"], "review": REVIEW,
    })


def dish(id_, level, pieces, seats, **extra):
    notes = [fact(q) for q in pieces]
    return {
        "id": id_, "game": "dastorkon", "level": level,
        "ustukans": [PIECES[q["piece"]] for q in pieces], "seats": seats, **situation(pieces[0]), **extra,
        "correct_recipients": [[PEOPLE[q["recipient"]]] for q in pieces],
        "piece_notes_ky": [n["ky"] for n in notes], "piece_notes_ru": [n["ru"] for n in notes],
        "explanation_ky": " ".join(f"{q['piece']}: {n['ky']}" for q, n in zip(pieces, notes)),
        "explanation_ru": " ".join(f"{q['piece']}: {n['ru']}" for q, n in zip(pieces, notes)),
        "review": REVIEW,
    }


for level, size in DISH_PIECES.items():
    pairs = list(singles[level].values())
    seats = [PEOPLE[c["ky"]] for c in pairs[0]["choices"]]
    # Срезы подряд по кругу, пока каждая пара не попадёт на блюда одинаковое число раз.
    for k in range(lcm(len(pairs), size) // size):
        start = k * size
        pieces = [pairs[(start + i) % len(pairs)] for i in range(size)]
        table.append(dish(f"ds-{level}-dish-{k + 1}", level, pieces, seats))

per_level = Counter()
for s in p2.get("surprise", []):
    level = s["level"]
    per_level[level] += 1
    seats = [PEOPLE[g["ky"]] for g in s["guests"] if g["ky"] != s["newGuest"]]
    table.append(dish(f"ds-{level}-guest-{per_level[level]}", level, s["pieces"], seats,
                      guest=PEOPLE[s["newGuest"]], guest_after=s["arrivesAfter"]))

# ── «Чечен» ─────────────────────────────────────────────────────────────────


def speech(id_, q, mode, **extra):
    m = q["meaning"]
    options = [c["ky"] for c in q["choices"]]
    if len(set(options)) != len(options):
        fail(f"{q['id']}: варианты повторяются")
    prompt = q["prompt"].replace("…", "___") if mode == "makal" else q["prompt"]
    return {
        "id": id_, "game": "chechen", "level": q["level"], "mode": mode,
        "prompt_ky": prompt, "prompt_ru": q["ru"], "meaning_ru": m["ru"], **extra,
        "options": options, "correct": q["correct"],
        "explanation_ky": m["ky"], "explanation_ru": m["ru"], "review": REVIEW,
    }


design_speech = []
counts = Counter()
lines_by = {(q["level"], q["prompt"]): q for q in p2.get("lines", [])}
used_lines = set()
for q in Q["questions"]:
    if q["game"] != "speech":
        continue
    level = q["level"]
    if q["mode"] == "makal":
        counts[("makal", level)] += 1
        design_speech.append(speech(f"{CHECHEN_PREFIX}makal-{level}-{counts[('makal', level)]:02d}", q, "makal"))
    elif q["mode"] == "riddle":
        counts[("riddle", level)] += 1
        extra = {}
        ln = lines_by.get((level, q["prompt"]))
        if ln:
            used_lines.add((level, q["prompt"]))
            extra = {"lines": ln["riddleLines"]["ky"], "lines_ru": ln["riddleLines"]["ru"]}
        design_speech.append(
            speech(f"{CHECHEN_PREFIX}riddle-{level}-{counts[('riddle', level)]:02d}", q, "tabyshmak", **extra))
for key, ln in lines_by.items():
    if key not in used_lines:
        counts[("lines", ln["level"])] += 1
        design_speech.append(speech(f"{CHECHEN_PREFIX}lines-{ln['level']}-{counts[('lines', ln['level'])]:02d}", ln,
                                    "tabyshmak", lines=ln["riddleLines"]["ky"], lines_ru=ln["riddleLines"]["ru"]))

own = [i for i in json.loads((OUT / "chechen.json").read_text(encoding="utf-8"))["items"]
       if not i["id"].startswith(CHECHEN_PREFIX)]
taken = {(i["level"], i["mode"], norm(i["prompt_ky"])) for i in design_speech}
kept = [i for i in own if (i["level"], i["mode"], norm(i["prompt_ky"])) not in taken]
for i in own:
    if i not in kept:
        print(f"chechen.json: {i['id']} «{i['prompt_ky']}» заменена записью макета")

# ── словарь и сборки ────────────────────────────────────────────────────────

glossary = {}
conflicts = []


def term(ky, ru):
    if not ky or not ru:
        return
    if ky in glossary:
        if glossary[ky] != ru:
            conflicts.append((ky, glossary[ky], ru))
        return
    glossary[ky] = ru


for ky, ru in Q["terms"].items():
    term(ky, ru)
for p in T["people"] + T["pieces"] + H["coats"]:
    term(p["ky"], p["ru"])
for q in Q["questions"] + P["questions"]:
    for c in q.get("choices", []) + q.get("tiles", []):
        term(c["ky"], c.get("ru"))
    for piece in q.get("pieces", []):
        for c in piece.get("choices", []):
            term(c["ky"], c.get("ru"))

assemble = []
for kind in ("tree", "proverb"):
    for n, q in enumerate(p2.get(kind, []), 1):
        slots = []
        for s in q["slots"]:
            slot = {"ky": s["ky"], "ru": s["ru"]}
            if "portrait" in s:
                slot["portrait"] = PEOPLE[s["portrait"]]
            slots.append(slot)
        item = {
            "kind": kind, "id": f"asm-{kind}-{n:02d}", "level": q["level"],
            "prompt": {"ky": q["prompt"], "ru": q["ru"]},
            "slots": slots, "tiles": [{"ky": t["ky"], "ru": t["ru"]} for t in q["tiles"]],
            "solution": q["solution"], "explanation": q["meaning"],
        }
        if kind == "tree":
            item["note"] = TREE_NOTE
        if sorted(item["solution"]) != sorted(t["ky"] for t in item["tiles"]):
            fail(f"{q['id']}: плашки не совпадают с решением")
        assemble.append(item)

# ── запись ──────────────────────────────────────────────────────────────────

write("relatives.json", relatives)
write("ustukans.json", ustukans)
write("horse_colors.json", horse_colors)
write("jylkychy.json", horses)
write("dastorkon.json", table)
write("chechen.json", kept + design_speech)
write("glossary.json", [{"ky": k, "ru": v} for k, v in glossary.items()],
      source="Макет: QDATA.terms и переводы вариантов банков — пример, проверит эксперт (E02)")
write("assemble.json", assemble, source="Макет, P_DATA: сборки P2 (кадры 31, 34) — пример, проверит эксперт")
for ky, first, other in conflicts:
    print(f"glossary.json: «{ky}» — оставлено «{first}», в банке есть и «{other}»")
