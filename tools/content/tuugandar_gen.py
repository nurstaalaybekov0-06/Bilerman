#!/usr/bin/env python3
"""Генератор черновика контента «Туугандар»: деревья + вопросы.

Источник правды — получившиеся JSON в assets/content/. Скрипт нужен, чтобы
пересобрать их после правок эксперта в таблицах ниже. Всё — "needs_expert"
(docs/CONTENT_REVIEW.md, CR-10, CR-12).
"""
import json
import random

TERMS = {t["id"][5:]: t for t in json.load(open("assets/content/kinship_terms.json", encoding="utf-8"))["items"]}


def node(id, sex, gen, col, label=None, me=False):
    n = {"id": id, "sex": sex, "gen": gen, "col": col}
    if label:
        n["label_ky"], n["label_ru"] = label
    if me:
        n["me"] = True
    return n


TREES = []
# Родня матери (как кадр 05 макета). Игрок — мальчик.
TREES.append({
    "id": "tree-maternal",
    "nodes": [
        node("tayata", "m", -2, 2.0), node("taene", "f", -2, 3.0),
        node("ata", "m", -1, 0.5, ("Атаң", "Папа")), node("apa", "f", -1, 1.5, ("Апаң", "Мама")),
        node("tayake", "m", -1, 2.5), node("taeje", "f", -1, 3.5),
        node("me", "m", 0, 1.0, me=True), node("bolo", "m", 0, 3.5),
    ],
    "couples": [["ata", "apa"], ["tayata", "taene"]],
    "children": {"me": ["ata", "apa"], "apa": ["tayata", "taene"], "tayake": ["tayata", "taene"],
                 "taeje": ["tayata", "taene"], "bolo": ["taeje"]},
})
# Родня отца. Игрок — девочка.
TREES.append({
    "id": "tree-paternal",
    "nodes": [
        node("chong_ata", "m", -2, 0.5), node("chong_ene", "f", -2, 1.5),
        node("ata", "m", -1, 1.0, ("Атаң", "Папа")), node("apa", "f", -1, 2.0, ("Апаң", "Мама")),
        node("me", "f", 0, 1.5, me=True),
    ],
    "couples": [["chong_ata", "chong_ene"], ["ata", "apa"]],
    "children": {"ata": ["chong_ata", "chong_ene"], "me": ["ata", "apa"]},
})
# Братья и сёстры. Игрок — мальчик, слева направо — от старших к младшим.
TREES.append({
    "id": "tree-siblings-m",
    "nodes": [
        node("ata", "m", -1, 1.5, ("Атаң", "Папа")), node("apa", "f", -1, 2.5, ("Апаң", "Мама")),
        node("aga", "m", 0, 0.0), node("aga_wife", "f", 0, 0.9),
        node("eje", "f", 0, 1.9), node("eje_husband", "m", 0, 2.8),
        node("me", "m", 0, 0.45 + 3.25, me=True),
        node("ini", "m", 0, 4.6), node("ini_wife", "f", 0, 5.5), node("karyndash", "f", 0, 6.4),
        node("jeen", "m", 1, 2.35),
    ],
    "couples": [["ata", "apa"], ["aga", "aga_wife"], ["eje_husband", "eje"], ["ini", "ini_wife"]],
    "children": {"aga": ["ata", "apa"], "eje": ["ata", "apa"], "me": ["ata", "apa"], "ini": ["ata", "apa"],
                 "karyndash": ["ata", "apa"], "jeen": ["eje_husband", "eje"]},
})
# Сёстры. Игрок — девочка.
TREES.append({
    "id": "tree-siblings-f",
    "nodes": [
        node("ata", "m", -1, 1.0, ("Атаң", "Папа")), node("apa", "f", -1, 2.0, ("Апаң", "Мама")),
        node("eje", "f", 0, 0.5), node("me", "f", 0, 1.5, me=True), node("singdi", "f", 0, 2.5),
    ],
    "couples": [["ata", "apa"]],
    "children": {"eje": ["ata", "apa"], "me": ["ata", "apa"], "singdi": ["ata", "apa"]},
})
# Дети и внуки, их супруги и сваты. Игрок — мужчина.
TREES.append({
    "id": "tree-children-m",
    "nodes": [
        node("me", "m", 0, 1.0, me=True), node("wife", "f", 0, 2.0, ("Аялың", "Жена")),
        node("kuda", "m", 0, 4.0), node("kudagyy", "f", 0, 5.0),
        node("uul", "m", 1, 1.0, ("Уулуң", "Сын")), node("kelin", "f", 1, 2.0, ("Келиниң", "Невестка")),
        node("kyz", "f", 1, 3.5, ("Кызың", "Дочь")),
        node("nebere", "m", 2, 1.5),
    ],
    "couples": [["me", "wife"], ["uul", "kelin"], ["kuda", "kudagyy"]],
    "children": {"uul": ["me", "wife"], "kyz": ["me", "wife"], "kelin": ["kuda", "kudagyy"], "nebere": ["uul", "kelin"]},
})
# Дочь, зять и сваты. Игрок — женщина.
TREES.append({
    "id": "tree-children-f",
    "nodes": [
        node("husband", "m", 0, 0.5, ("Күйөөң", "Муж")), node("me", "f", 0, 1.5, me=True),
        node("kuda", "m", 0, 3.0), node("kudagyy", "f", 0, 4.0),
        node("kyz", "f", 1, 1.0, ("Кызың", "Дочь")), node("kuyoo_bala", "m", 1, 2.5, ("Күйөө балаң", "Зять")),
    ],
    "couples": [["husband", "me"], ["kuda", "kudagyy"], ["kuyoo_bala", "kyz"]],
    "children": {"kyz": ["husband", "me"], "kuyoo_bala": ["kuda", "kudagyy"]},
})
# Зеркальные деревья для уровня 3: дочь и зять (игрок — мужчина), сын и невестка (игрок — женщина).
TREES.append({
    "id": "tree-children-m2",
    "nodes": [
        node("me", "m", 0, 0.5, me=True), node("wife", "f", 0, 1.5, ("Аялың", "Жена")),
        node("kuda", "m", 0, 3.0), node("kudagyy", "f", 0, 4.0),
        node("kyz", "f", 1, 1.0, ("Кызың", "Дочь")), node("kuyoo_bala", "m", 1, 2.5, ("Күйөө балаң", "Зять")),
    ],
    "couples": [["me", "wife"], ["kuda", "kudagyy"], ["kuyoo_bala", "kyz"]],
    "children": {"kyz": ["me", "wife"], "kuyoo_bala": ["kuda", "kudagyy"]},
})
TREES.append({
    "id": "tree-children-f2",
    "nodes": [
        node("husband", "m", 0, 0.5, ("Күйөөң", "Муж")), node("me", "f", 0, 1.5, me=True),
        node("kuda", "m", 0, 3.0), node("kudagyy", "f", 0, 4.0),
        node("uul", "m", 1, 1.0, ("Уулуң", "Сын")), node("kelin", "f", 1, 2.5, ("Келиниң", "Невестка")),
    ],
    "couples": [["husband", "me"], ["kuda", "kudagyy"], ["uul", "kelin"]],
    "children": {"uul": ["husband", "me"], "kelin": ["kuda", "kudagyy"]},
})
# Родня жены. Игрок — мужчина.
TREES.append({
    "id": "tree-wife-family",
    "nodes": [
        node("kayyn_ata", "m", -1, 2.5), node("kayyn_ene", "f", -1, 3.5),
        node("me", "m", 0, 0.0, me=True), node("wife", "f", 0, 1.0, ("Аялың", "Жена")),
        node("kayyn_aga", "m", 0, 2.0), node("kayyn_eje", "f", 0, 3.0), node("baja", "m", 0, 4.0),
        node("baldyz", "f", 0, 5.0),
    ],
    "couples": [["kayyn_ata", "kayyn_ene"], ["me", "wife"], ["baja", "kayyn_eje"]],
    "children": {"wife": ["kayyn_ata", "kayyn_ene"], "kayyn_aga": ["kayyn_ata", "kayyn_ene"],
                 "kayyn_eje": ["kayyn_ata", "kayyn_ene"], "baldyz": ["kayyn_ata", "kayyn_ene"]},
})
# Родня мужа. Игрок — женщина.
TREES.append({
    "id": "tree-husband-family",
    "nodes": [
        node("kayyn_ata", "m", -1, 1.5), node("kayyn_ene", "f", -1, 2.5),
        node("abysyn", "f", 0, 0.0), node("husband_aga", "m", 0, 1.0, ("Күйөөңдүн агасы", "Старший брат мужа")),
        node("husband", "m", 0, 2.0, ("Күйөөң", "Муж")), node("me", "f", 0, 3.0, me=True),
        node("kayni", "m", 0, 4.0),
    ],
    "couples": [["kayyn_ata", "kayyn_ene"], ["husband_aga", "abysyn"], ["husband", "me"]],
    "children": {"husband_aga": ["kayyn_ata", "kayyn_ene"], "husband": ["kayyn_ata", "kayyn_ene"],
                 "kayni": ["kayyn_ata", "kayyn_ene"]},
})

OLDER = (" Ал сенден улуу.", " Он(а) старше тебя.")
YOUNGER = (" Ал сенден кичүү.", " Он(а) младше тебя.")
# (уровень, дерево, узел, термин, пояснение ky, пояснение ru, уточнение к вопросу)
Q = [
    (1, "tree-maternal", "tayake", "tayake", "Апаңдын агасы же иниси — таяке.", "Брат мамы — таяке (дядя по матери).", None),
    (1, "tree-maternal", "taeje", "taeje", "Апаңдын эжеси же сиңдиси — таеже.", "Сестра мамы — таеже (тётя по матери).", None),
    (1, "tree-maternal", "tayata", "tayata", "Апаңдын атасы — таята.", "Отец мамы — таята.", None),
    (1, "tree-maternal", "taene", "taene", "Апаңдын апасы — таене.", "Мать мамы — таене.", None),
    (1, "tree-maternal", "bolo", "bolo", "Апаң менен таежеңдин балдары бири-бирине бөлө.", "Дети двух сестёр друг другу — бөлө.", None),
    (1, "tree-paternal", "chong_ata", "chong_ata", "Атаңдын атасы — чоң ата.", "Отец папы — чоң ата.", None),
    (1, "tree-paternal", "chong_ene", "chong_ene", "Атаңдын апасы — чоң эне.", "Мать папы — чоң эне.", None),
    (1, "tree-siblings-m", "aga", "aga", "Сенден улуу бир тууган эркек — ага.", "Старший родной брат — ага.", OLDER),
    (1, "tree-siblings-m", "eje", "eje", "Сенден улуу бир тууган кыз — эже.", "Старшая родная сестра — эже.", OLDER),
    (1, "tree-siblings-m", "ini", "ini", "Сенден кичүү бир тууган эркек — ини.", "Младший родной брат — ини.", YOUNGER),
    (1, "tree-siblings-m", "karyndash", "karyndash", "Эркек кишинин өзүнөн кичүү бир тууганы (кыз) — карындаш.", "Младшая сестра мужчины — карындаш.", YOUNGER),
    (1, "tree-siblings-f", "singdi", "singdi", "Кыз кишинин өзүнөн кичүү бир тууганы (кыз) — сиңди.", "Младшая сестра женщины — сиңди.", YOUNGER),
    (1, "tree-siblings-f", "eje", "eje", "Сенден улуу бир тууган кыз — эже.", "Старшая родная сестра — эже.", OLDER),
    (1, "tree-siblings-m", "jeen", "jeen", "Эжеңдин баласы — жээн.", "Ребёнок сестры — жээн.", None),
    (1, "tree-children-m", "uul", "uul", "Өз балаң (эркек) — уул.", "Твой ребёнок-мальчик — уул (сын).", None),
    (1, "tree-children-m", "kyz", "kyz", "Өз балаң (кыз) — кыз.", "Твой ребёнок-девочка — кыз (дочь).", None),
    (1, "tree-children-m", "nebere", "nebere", "Уулуңдун баласы — небере.", "Ребёнок сына — небере (внук).", None),
    (2, "tree-siblings-m", "aga_wife", "jenge", "Агаңдын аялы — жеңе.", "Жена старшего брата — жеңе.", None),
    (2, "tree-siblings-m", "eje_husband", "jezde", "Эжеңдин күйөөсү — жезде.", "Муж старшей сестры — жезде.", None),
    (2, "tree-siblings-m", "ini_wife", "kelin", "Иниңдин аялы — келин.", "Жена младшего брата — келин.", None),
    (2, "tree-children-m", "kelin", "kelin", "Уулуңдун аялы — келин.", "Жена сына — келин (невестка).", None),
    (2, "tree-children-f", "kuyoo_bala", "kuyoo_bala", "Кызыңдын күйөөсү — күйөө бала.", "Муж дочери — күйөө бала (зять).", None),
    (2, "tree-wife-family", "kayyn_ata", "kayyn_ata", "Аялыңдын атасы — кайын ата.", "Отец жены — кайын ата (тесть).", None),
    (2, "tree-wife-family", "kayyn_ene", "kayyn_ene", "Аялыңдын апасы — кайын эне.", "Мать жены — кайын эне (тёща).", None),
    (2, "tree-wife-family", "kayyn_aga", "kayyn_aga", "Аялыңдын агасы — кайын ага.", "Старший брат жены — кайын ага.", OLDER),
    (2, "tree-wife-family", "kayyn_eje", "kayyn_eje", "Аялыңдын эжеси — кайын эже.", "Старшая сестра жены — кайын эже.", OLDER),
    (2, "tree-wife-family", "baldyz", "baldyz", "Аялыңдын сиңдиси — балдыз.", "Младшая сестра жены — балдыз.", YOUNGER),
    (2, "tree-wife-family", "baja", "baja", "Аялыңдын эжесинин күйөөсү — бажа.", "Муж сестры жены — бажа (свояк).", None),
    (2, "tree-husband-family", "kayyn_ata", "kayyn_ata", "Күйөөңдүн атасы — кайын ата.", "Отец мужа — кайын ата (свёкор).", None),
    (2, "tree-husband-family", "kayyn_ene", "kayyn_ene", "Күйөөңдүн апасы — кайын эне.", "Мать мужа — кайын эне (свекровь).", None),
    (2, "tree-husband-family", "kayni", "kayni", "Күйөөңдүн иниси — кайни.", "Младший брат мужа — кайни.", YOUNGER),
    (2, "tree-husband-family", "abysyn", "abysyn", "Күйөөңдүн агасынын аялы — абысын.", "Жена брата мужа — абысын.", None),
    (3, "tree-children-m", "kuda", "kuda", "Келиниңдин атасы — куда.", "Отец невестки — куда (сват).", None),
    (3, "tree-children-m", "kudagyy", "kudagyy", "Келиниңдин апасы — кудагый.", "Мать невестки — кудагый (сватья).", None),
    (3, "tree-children-f", "kuda", "kuda", "Күйөө балаңдын атасы — куда.", "Отец зятя — куда (сват).", None),
    (3, "tree-children-f", "kudagyy", "kudagyy", "Күйөө балаңдын апасы — кудагый.", "Мать зятя — кудагый (сватья).", None),
    (3, "tree-children-m2", "kuda", "kuda", "Күйөө балаңдын атасы — куда.", "Отец зятя — куда (сват).", None),
    (3, "tree-children-m2", "kudagyy", "kudagyy", "Күйөө балаңдын апасы — кудагый.", "Мать зятя — кудагый (сватья).", None),
    (3, "tree-children-f2", "kuda", "kuda", "Келиниңдин атасы — куда.", "Отец невестки — куда (сват).", None),
    (3, "tree-children-f2", "kudagyy", "kudagyy", "Келиниңдин апасы — кудагый.", "Мать невестки — кудагый (сватья).", None),
]

# Неверные варианты — из той же категории и близких по смыслу; явно исключаем синонимы-ловушки.
NEAR = {
    "blood": ["tayake", "taeje", "tayata", "taene", "chong_ata", "chong_ene", "aga", "eje", "ini", "karyndash", "singdi", "jeen", "uul", "kyz", "nebere", "bolo"],
    "marriage": ["jenge", "jezde", "kelin", "kuyoo_bala", "kayyn_ata", "kayyn_ene", "kayyn_aga", "kayyn_eje", "kayni", "baldyz", "baja", "abysyn"],
    "inter_family": ["kuda", "kudagyy", "kayyn_ata", "kayyn_ene", "jezde", "baja"],
}
CAT = {1: "blood", 2: "marriage", 3: "inter_family"}
# Термины, зависящие от того, кто говорит (ТЗ 4.8 «точка зрения»; проверка — эксперт, CR-12).
PERSPECTIVE = {"karyndash": "male", "singdi": "female", "baldyz": "male", "baja": "male",
               "kayni": "female", "abysyn": "female"}

rng = random.Random(20261001)
items = []
for i, (level, tree, target, term, eky, eru, note) in enumerate(Q, 1):
    pool = [t for t in NEAR[CAT[level]] if t != term]
    distract = rng.sample(pool, 3)
    options = [TERMS[t]["name_ky"] for t in [term] + distract]
    rng.shuffle(options)
    prompt_ky = "Белгиленген адам сага ким болот?" + (note[0] if note else "")
    prompt_ru = "Кем тебе приходится выделенный человек?" + (note[1] if note else "")
    items.append({
        "id": f"tg-{i:03d}", "game": "tuugandar", "level": level, "tree": tree, "target": target,
        "prompt_ky": prompt_ky, "prompt_ru": prompt_ru, "options": options,
        "correct": options.index(TERMS[term]["name_ky"]),
        "explanation_ky": eky, "explanation_ru": eru, "review": "needs_expert",
        **({"perspective": PERSPECTIVE[term]} if term in PERSPECTIVE else {}),
    })

for name, data in (("trees.json", TREES), ("tuugandar.json", items)):
    with open(f"assets/content/{name}", "w", encoding="utf-8") as f:
        json.dump({"version": 1, "items": data}, f, ensure_ascii=False, indent=2)
        f.write("\n")
print(len(TREES), "деревьев,", len(items), "вопросов:", {l: sum(1 for q in items if q["level"] == l) for l in (1, 2, 3)})
