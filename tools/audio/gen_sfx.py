#!/usr/bin/env python3
"""Синтез простых звуков обратной связи (временные, заменяются настоящими позже).
Комуз-подобный «щипок»: затухающая синусоида с обертонами. 22 кГц, моно, 16 бит."""
import math
import struct
import wave

RATE = 22050


def pluck(freq, dur, vol=0.5, decay=6.0):
    n = int(RATE * dur)
    return [vol * math.exp(-decay * i / RATE) * (math.sin(2 * math.pi * freq * i / RATE)
            + 0.35 * math.sin(4 * math.pi * freq * i / RATE) + 0.15 * math.sin(6 * math.pi * freq * i / RATE)) / 1.5
            for i in range(n)]


def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(RATE * gap)
    return out


def save(name, samples):
    with wave.open(f"assets/audio/{name}.wav", "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))


save("correct", seq(pluck(660, 0.12), pluck(990, 0.28)))
save("wrong", seq(pluck(196, 0.18, decay=9), pluck(165, 0.26, decay=8)))
save("award", seq(pluck(523, 0.12), pluck(659, 0.12), pluck(784, 0.4)))
save("hint", pluck(1200, 0.12, vol=0.3, decay=20))
# Отклики «живых» игр (docs/MOTION.md, «Звуки»): тот же комуз-щипок, тише и короче.
save("pick", pluck(1480, 0.06, vol=0.22, decay=55))  # взял предмет — мягкий щелчок
save("drop", seq(pluck(150, 0.05, vol=0.55, decay=40), pluck(230, 0.10, vol=0.30, decay=30)))  # встал на место — «тук» по дереву
save("streak", seq(pluck(784, 0.07, vol=0.35, decay=18), pluck(988, 0.07, vol=0.35, decay=18), pluck(1175, 0.16, vol=0.4, decay=12)))  # новый множитель серии
save("fanfare", seq(pluck(523, 0.11), pluck(659, 0.11), pluck(784, 0.11), pluck(1047, 0.55, decay=4)))  # новая часть юрты
print("ok")
