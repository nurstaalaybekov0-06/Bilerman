#!/usr/bin/env python3
"""Черновик контента «Малчы»: справочник возрастных названий + вопросы.
Всё "needs_expert" (CONTENT_REVIEW CR-13): границы возрастов и названия различаются
по регионам; в спорных местах формулировка возраста дана описательно."""
import json
import random

# (id, название ky, перевод ru, возраст ky, возраст ru, уровень Q5: 1 детёныш/взрослые, 2 промежуточные, 3 редкие)
SPECIES = [
    ("jylky", "Жылкы", "Лошадь", [
        ("kulun", "Кулун", "жеребёнок", "1 жашка чейин", "до 1 года", 1),
        ("tay", "Тай", "годовалый жеребёнок", "1–2 жаш", "1–2 года", 2),
        ("kunan", "Кунан", "двухлетний жеребец", "2–3 жаш, эркек", "2–3 года, жеребчик", 2),
        ("byshty", "Бышты", "двухлетняя кобылка", "2–3 жаш, ургаачы", "2–3 года, кобылка", 3),
        ("donon", "Дөнөн", "трёхлетний жеребец", "3–4 жаш, эркек", "3–4 года, жеребец", 3),
        ("baytal", "Байтал", "молодая кобыла", "3–4 жаш, ургаачы", "3–4 года, кобыла", 3),
        ("bee", "Бээ", "кобыла", "чоң, ургаачы", "взрослая, кобыла", 1),
        ("aygyr", "Айгыр", "жеребец-производитель", "чоң, эркек", "взрослый жеребец", 1),
    ]),
    ("koy", "Кой", "Овца", [
        ("kozu", "Козу", "ягнёнок", "1 жашка чейин", "до 1 года", 1),
        ("tokto", "Токту", "ярочка", "1–2 жаш, ургаачы", "1–2 года, ярка", 2),
        ("shishek", "Шишек", "годовалый баранчик", "1–2 жаш, эркек", "1–2 года, баранчик", 2),
        ("kochkor", "Кочкор", "баран-производитель", "чоң, эркек", "взрослый баран", 1),
        ("saulyk", "Саалык", "овцематка", "чоң, ургаачы", "взрослая овца", 3),
    ]),
    ("echki", "Эчки", "Коза", [
        ("ulak", "Улак", "козлёнок", "1 жашка чейин", "до 1 года", 1),
        ("chebich", "Чебич", "годовалая козочка", "1–2 жаш, ургаачы", "1–2 года, козочка", 2),
        ("teke", "Теке", "козёл-производитель", "чоң, эркек", "взрослый козёл", 1),
        ("serke", "Серке", "кастрированный козёл", "чоң, эркек (бычылган)", "взрослый, кастрированный", 3),
    ]),
    ("uy", "Уй", "Корова", [
        ("muzoo", "Музоо", "телёнок", "1 жашка чейин", "до 1 года", 1),
        ("torpok", "Торпок", "годовалый бычок или тёлочка", "1–2 жаш", "1–2 года", 2),
        ("kunajyn", "Кунажын", "тёлка до первого отёла", "2–3 жаш, ургаачы", "2–3 года, тёлка", 3),
        ("bukachar", "Букачар", "молодой бычок", "2–3 жаш, эркек", "2–3 года, бычок", 3),
        ("buka", "Бука", "бык-производитель", "чоң, эркек", "взрослый бык", 1),
        ("ogyz", "Өгүз", "вол", "чоң, эркек (бычылган)", "взрослый, кастрированный", 2),
    ]),
    ("too", "Төө", "Верблюд", [
        ("boto", "Бото", "верблюжонок", "1 жашка чейин", "до 1 года", 1),
        ("taylak", "Тайлак", "годовалый верблюжонок", "1–2 жаш", "1–2 года", 2),
        ("ingen", "Инген", "верблюдица", "чоң, ургаачы", "взрослая верблюдица", 1),
        ("buura", "Буура", "верблюд-производитель", "чоң, эркек", "взрослый самец", 2),
        ("atan", "Атан", "кастрированный верблюд", "чоң, эркек (бычылган)", "взрослый, кастрированный", 3),
    ]),
]

# Стадии роста (мужская линия, где есть) — для «Вырасти животное» и возрастной шкалы (CR-13).
STAGES = {
    "jylky": ["kulun", "tay", "kunan", "donon", "aygyr"],
    "koy": ["kozu", "shishek", "kochkor"],
    "echki": ["ulak", "teke"],  # двух стадий мало для шкалы — коза в шкалу не попадёт (< 3)
    "uy": ["muzoo", "torpok", "bukachar", "buka"],
    "too": ["boto", "taylak", "buura"],
}

dict_items = [{
    "id": sid, "name_ky": sky, "name_ru": sru,
    "stages": [f"{sid}-{a}" for a in STAGES[sid]],
    "ages": [{"id": f"{sid}-{a}", "name_ky": k, "name_ru": r, "age_ky": aky, "age_ru": aru, "review": "needs_expert"}
             for a, k, r, aky, aru, _ in ages],
} for sid, sky, sru, ages in SPECIES]

rng = random.Random(20261002)
all_names = [(sid, a) for sid, _, _, ages in SPECIES for a in ages]
items = []
n = 0
for sid, sky, sru, ages in SPECIES:
    for a in ages:
        aid, k, r, aky, aru, level = a
        same = [x for x in ages if x[0] != aid]
        other = [x for s2, x in all_names if s2 != sid]
        # Q5: L1 — неверные варианты из других видов; L2 — смешанные; L3 — того же вида.
        if level == 1:
            pool = other
        elif level == 2:
            pool = same[:2] + other
        else:
            pool = same if len(same) >= 3 else same + other
        distract = rng.sample(pool, 3) if level != 2 else rng.sample(same, min(2, len(same))) + rng.sample(other, 3 - min(2, len(same)))
        options = [k] + [d[1] for d in distract]
        rng.shuffle(options)
        n += 1
        items.append({
            "id": f"ml-{n:03d}", "game": "malchy", "level": level, "species": sid,
            "age_ky": aky, "age_ru": aru,
            "prompt_ky": f"{sky}: {aky}. Аты эмне?", "prompt_ru": f"{sru}: {aru}. Как называется?",
            "options": options, "correct": options.index(k),
            "explanation_ky": f"{k} — {sky.lower()}, {aky}.",
            "explanation_ru": f"{k} — {r} ({aru}).",
            "review": "needs_expert",
        })

for name, data in (("livestock.json", dict_items), ("malchy.json", items)):
    with open(f"assets/content/{name}", "w", encoding="utf-8") as f:
        json.dump({"version": 1, "items": data}, f, ensure_ascii=False, indent=2)
        f.write("\n")
print(len(items), "вопросов", {l: sum(1 for q in items if q["level"] == l) for l in (1, 2, 3)})
