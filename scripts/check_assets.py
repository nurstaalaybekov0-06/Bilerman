#!/usr/bin/env python3
"""REQ-4.9-06: все изображения — WebP, не больше 200 КБ и не больше нужного размера (≤ 1024 px)."""
import glob
import os
import sys


def webp_size(data):
    """Ширина и высота WebP по заголовку (VP8, VP8L, VP8X) — без нативных библиотек:
    Pillow в .venv на macOS не грузится из-за подписи .dylib (docs/REDESIGN.md)."""
    kind = data[12:16]
    if kind == b"VP8 " and data[23:26] == b"\x9d\x01\x2a":
        return int.from_bytes(data[26:28], "little") & 0x3FFF, int.from_bytes(data[28:30], "little") & 0x3FFF
    if kind == b"VP8L" and data[20] == 0x2F:
        bits = int.from_bytes(data[21:25], "little")
        return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
    if kind == b"VP8X":
        return int.from_bytes(data[24:27], "little") + 1, int.from_bytes(data[27:30], "little") + 1
    return None

MAX_BYTES = 200 * 1024
MAX_SIDE = 1024
files = [
    f
    for f in glob.glob("assets/images/**/*", recursive=True)
    if os.path.isfile(f) and not f.endswith("manifest.json")
]
# Каждое изображение описано в манифесте (флаг placeholder — временная иллюстрация).
import json

listed = {}
if os.path.exists("assets/images/manifest.json"):
    listed = {i["path"]: i for i in json.load(open("assets/images/manifest.json", encoding="utf-8"))["items"]}
bad = []
for f in files:
    size = os.path.getsize(f)
    if not f.endswith(".webp"):
        bad.append(f"{f}: не .webp")
        continue
    with open(f, "rb") as fh:
        head = fh.read(30)
    if head[:4] != b"RIFF" or head[8:12] != b"WEBP":
        bad.append(f"{f}: заголовок не WebP")
        continue
    if size > MAX_BYTES:
        bad.append(f"{f}: {size // 1024} КБ > 200 КБ")
    dims = webp_size(head)
    if dims is None:
        bad.append(f"{f}: неизвестный вид WebP")
        continue
    w, h = dims
    if max(w, h) > MAX_SIDE:
        bad.append(f"{f}: {w}×{h} больше {MAX_SIDE} px")
for f in files:
    if f not in listed:
        bad.append(f"{f}: нет в assets/images/manifest.json")
placeholders = sum(1 for i in listed.values() if i.get("placeholder"))
for b in bad:
    print("✗", b)
total = sum(os.path.getsize(f) for f in files)
print(f"{'✓' if not bad else '✗'} изображения: {len(files)} файлов, {total // 1024} КБ всего, заглушек: {placeholders}")
sys.exit(1 if bad else 0)
