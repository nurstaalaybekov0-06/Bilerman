#!/usr/bin/env python3
"""Временные иллюстрации (заглушки) → WebP ≤ 200 КБ. Все помечаются placeholder в
assets/images/manifest.json. Настоящие изображения и проверка экспертом — позже (CR-09).
Рисуем в 4× и уменьшаем — сглаженные края без векторных библиотек."""
import json
import math
import os

from PIL import Image, ImageDraw

OUT = "assets/images"
S = 4  # суперсэмплинг
manifest = []


def save(img, path, size):
    img = img.resize((size, size), Image.LANCZOS)
    full = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full, "WEBP", quality=82, method=6)
    manifest.append({"path": f"assets/images/{path}", "placeholder": True})


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# ── Лошади ───────────────────────────────────────────────────────────────────
# Масти — по приблизительному описанию; ВЕРНОСТЬ НЕ ГАРАНТИРОВАНА (CR-02, CR-09).
COATS = {
    "ker": {"body": "#B5541C", "mane": "#8E3B10", "legs": "#B5541C"},      # рыжая
    "chabdar": {"body": "#CFAE6A", "mane": "#3B2A1A", "legs": "#5A4026"},  # буланая/саврасая (?)
    "kuron": {"body": "#6B3E22", "mane": "#4A2814", "legs": "#4A2814"},    # бурая (?)
    "toru": {"body": "#8A3B1C", "mane": "#1E1410", "legs": "#1E1410"},     # гнедая (?)
    "boz": {"body": "#B9B4AC", "mane": "#8E8880", "legs": "#9A948C"},      # серая
    "chaar": {"body": "#F4EFE6", "mane": "#5A3A22", "legs": "#F4EFE6", "spots": "#6B3E22"},  # пегая (?)
}


def horse(coat, pose, size=256):
    W = 256 * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = S
    body, mane, legs = hexc(coat["body"]), hexc(coat["mane"]), hexc(coat["legs"])
    lift = [0, -14, 10][pose]  # поза головы
    flip = pose == 2
    def P(x, y):
        return ((256 - x) * k if flip else x * k, y * k)
    # ноги
    for x in (78, 98, 168, 186):
        d.rounded_rectangle([P(x, 150)[0] - 7 * k if not flip else P(x, 150)[0] - 7 * k, 150 * k,
                             P(x, 150)[0] + 7 * k, 222 * k], radius=5 * k, fill=legs)
        d.rectangle([P(x, 150)[0] - 8 * k, 214 * k, P(x, 150)[0] + 8 * k, 224 * k], fill=(40, 28, 20, 255))
    # туловище
    d.ellipse([P(60, 0)[0] if not flip else P(210, 0)[0], 100 * k, P(210, 0)[0] if not flip else P(60, 0)[0], 170 * k], fill=body)
    # шея и голова
    neck = [P(170, 120), P(196, 70 + lift), P(214, 62 + lift), P(206, 128)]
    d.polygon(neck, fill=body)
    head = [P(196, 60 + lift), P(244, 92 + lift), P(238, 106 + lift), P(206, 96 + lift)]
    d.polygon(head, fill=body)
    d.ellipse([min(P(226, 0)[0], P(246, 0)[0]), (88 + lift) * k, max(P(226, 0)[0], P(246, 0)[0]), (108 + lift) * k], fill=body)
    # грива и хвост
    d.polygon([P(168, 118), P(192, 66 + lift), P(200, 64 + lift), P(180, 122)], fill=mane)
    d.polygon([P(64, 118), P(40, 150), P(46, 196), P(70, 140)], fill=mane)
    # ухо и глаз
    d.polygon([P(200, 62 + lift), P(206, 44 + lift), P(212, 62 + lift)], fill=mane)
    ex, ey = P(214, 80 + lift)
    d.ellipse([ex - 4 * k, ey - 4 * k, ex + 4 * k, ey + 4 * k], fill=(20, 14, 10, 255))
    if "spots" in coat:
        sp = hexc(coat["spots"])
        for (x, y, r) in [(100, 120, 20), (150, 140, 16), (178, 112, 12), (82, 150, 10)]:
            cx, cy = P(x, y)
            d.ellipse([cx - r * k, cy - r * k, cx + r * k, cy + r * k], fill=sp)
    return img


colors_dict = []
NAMES = {
    "ker": ("Кер", "рыжая"), "chabdar": ("Чабдар", "буланая (саврасая?)"), "kuron": ("Күрөң", "бурая"),
    "toru": ("Тору", "гнедая"), "boz": ("Боз", "серая"), "chaar": ("Чаар", "пегая"),
}
for cid, coat in COATS.items():
    imgs = []
    for pose in range(3):
        save(horse(coat, pose), f"horses/{cid}-{pose + 1}.webp", 256)
        imgs.append(f"assets/images/horses/{cid}-{pose + 1}.webp")
    save(horse(coat, 0), f"horses/{cid}-sample.webp", 128)
    colors_dict.append({"id": cid, "name_ky": NAMES[cid][0], "name_ru": NAMES[cid][1],
                        "sample_image": f"assets/images/horses/{cid}-sample.webp", "images": imgs,
                        "review": "needs_expert"})

# ── Родственники ─────────────────────────────────────────────────────────────
REL = {
    "chong_ata": ("#8A5A36", "kalpak", True, "#FFFFFF"), "chong_ene": ("#B5541C", "elechek", True, "#FFFFFF"),
    "ata": ("#2F6FB5", "kalpak", False, "#3B2416"), "ene": ("#D7263D", "scarf", False, "#3B2416"),
    "tayake": ("#3E8E5E", "kalpak", False, "#3B2416"), "kuyoo_bala": ("#6B4FA0", "kalpak", False, "#3B2416"),
    "kelin": ("#E08A1E", "scarf", False, "#3B2416"), "bala": ("#2E9E9E", "none", False, "#3B2416"),
}
for rid, (bg, hat, old, hair) in REL.items():
    W = 192 * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = S
    d.ellipse([0, 0, W, W], fill=hexc(bg))
    small = rid == "bala"
    sc = 0.8 if small else 1.0
    cx = 96 * k
    face_r = int(34 * sc * k)
    fy = int((88 if not small else 96) * k)
    d.pieslice([cx - 58 * sc * k, 120 * k, cx + 58 * sc * k, 240 * k], 180, 360, fill=hexc("#F3E6CC"))
    d.ellipse([cx - face_r, fy - face_r, cx + face_r, fy + face_r], fill=hexc("#E9C9A0"))
    if hat == "kalpak":
        d.polygon([(cx - 40 * k, fy - 18 * k), (cx, fy - 78 * k), (cx + 40 * k, fy - 18 * k)], fill=hexc("#FFFFFF"))
        d.line([(cx - 40 * k, fy - 18 * k), (cx + 40 * k, fy - 18 * k)], fill=hexc("#2A1A10"), width=6 * k)
    elif hat == "elechek":
        d.rounded_rectangle([cx - 44 * k, fy - 64 * k, cx + 44 * k, fy - 14 * k], radius=18 * k, fill=hexc("#FFFFFF"))
        d.pieslice([cx - 46 * k, fy - 30 * k, cx + 46 * k, fy + 60 * k], 0, 180, fill=hexc("#FFFFFF"))
        d.ellipse([cx - face_r, fy - face_r, cx + face_r, fy + face_r], fill=hexc("#E9C9A0"))
    elif hat == "scarf":
        d.pieslice([cx - 44 * k, fy - 48 * k, cx + 44 * k, fy + 40 * k], 180, 360, fill=hexc("#F6B81A"))
    else:
        d.pieslice([cx - face_r, fy - face_r - 6 * k, cx + face_r, fy + face_r], 180, 360, fill=hexc(hair))
    if old and hat == "kalpak":
        d.polygon([(cx - 22 * k, fy + 14 * k), (cx, fy + 52 * k), (cx + 22 * k, fy + 14 * k)], fill=hexc("#FFFFFF"))
    for ex in (-12, 12):
        d.ellipse([cx + ex * k - 4 * k, fy - 6 * k, cx + ex * k + 4 * k, fy + 2 * k], fill=hexc("#2A1A10"))
    save(img, f"relatives/{rid}.webp", 192)

# ── Устуканы ─────────────────────────────────────────────────────────────────
UST = ["bash", "jambash", "jotojilik", "kashkajilik", "karjilik", "toojilik", "daly", "kabyrga", "tosh", "omurtka",
       "moyun", "kuymulchak"]
for i, uid in enumerate(UST):
    W = 192 * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = S
    meat, fat, bone = hexc("#B5541C"), hexc("#F3E6CC"), hexc("#FBF4E6")
    rnd = (i * 37) % 23
    if "jilik" in uid:
        d.rounded_rectangle([40 * k, 84 * k, 152 * k, 108 * k], radius=12 * k, fill=bone)
        for x in (40, 152):
            d.ellipse([(x - 18) * k, 70 * k, (x + 18) * k, 122 * k], fill=bone)
        d.ellipse([62 * k, (60 + rnd) * k, 130 * k, (130 - rnd // 2) * k], fill=meat)
    elif uid in ("kabyrga", "omurtka"):
        for j in range(4):
            d.rounded_rectangle([(36 + j * 32) * k, 50 * k, (56 + j * 32) * k, 146 * k], radius=10 * k, fill=bone)
        d.rounded_rectangle([30 * k, 80 * k, 162 * k, 120 * k], radius=18 * k, fill=meat)
    else:
        d.ellipse([(34 + rnd) * k, 46 * k, (158 - rnd) * k, 150 * k], fill=meat)
        d.ellipse([(60 + rnd) * k, 70 * k, (110) * k, 110 * k], fill=fat)
    d.ellipse([(124 - rnd // 2) * k, 56 * k, (150 - rnd // 2) * k, 82 * k], fill=fat)
    save(img, f"ustukans/{uid}.webp", 192)

with open(f"{OUT}/manifest.json", "w", encoding="utf-8") as f:
    json.dump({"version": 1, "items": manifest}, f, ensure_ascii=False, indent=2)
    f.write("\n")
with open("tools/images/horse_colors.generated.json", "w", encoding="utf-8") as f:
    json.dump(colors_dict, f, ensure_ascii=False, indent=2)
print(len(manifest), "изображений")
