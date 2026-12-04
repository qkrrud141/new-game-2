"""Synthesize the game's placeholder sound effects into assets/sfx/*.wav.

No samples or third-party audio: every sound is generated from sine waves and noise,
so the files carry no license obligations. Re-run after changing a recipe:
    python3 tools/make_sfx.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
rng = random.Random(1234)


def env(t, attack, decay):
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.85 / peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in samples))


def render(seconds, fn):
    return [fn(i / RATE) for i in range(int(seconds * RATE))]


def lowpass(samples, alpha):
    out, prev = [], 0.0
    for s in samples:
        prev += alpha * (s - prev)
        out.append(prev)
    return out


# Card leaving the dealer's hand: a short airy flick.
write("deal", lowpass(render(0.09, lambda t: rng.uniform(-1, 1) * env(t, 0.004, 0.02)), 0.35))

# Card turning over: a softer, longer swish.
write("flip", lowpass(render(0.16, lambda t: rng.uniform(-1, 1) * env(t, 0.03, 0.04)), 0.2))


# Chips landing in the pot: three clay clicks.
def chip(t):
    total = 0.0
    for start, freq in ((0.0, 3100), (0.035, 2700), (0.07, 3400)):
        u = t - start
        if u >= 0:
            total += (math.sin(2 * math.pi * freq * u) * 0.6 + rng.uniform(-0.4, 0.4)) * math.exp(-u / 0.012)
    return total


write("chip", render(0.13, chip))

# Knuckle on wood, used for the "tap the table" habit.
write("knock", render(0.12, lambda t: (math.sin(2 * math.pi * 420 * t) + 0.5 * math.sin(2 * math.pi * 910 * t)) * math.exp(-t / 0.025)))


# All-in: deep thump with a pitch drop.
def thump(t):
    freq = 95 * math.exp(-t * 4) + 45
    phase = 2 * math.pi * freq * t
    return math.sin(phase) * env(t, 0.005, 0.18) + rng.uniform(-1, 1) * 0.25 * math.exp(-t / 0.03)


write("allin", render(0.55, thump))


# Win: bright rising arpeggio.
def win(t):
    notes = [523.25, 659.25, 783.99, 1046.5]
    total = 0.0
    for k, f in enumerate(notes):
        u = t - k * 0.085
        if u >= 0:
            tone = math.sin(2 * math.pi * f * u) + 0.3 * math.sin(4 * math.pi * f * u)
            total += tone * env(u, 0.005, 0.22 if k == 3 else 0.12)
    return total


write("win", render(0.75, win))


# Lose: two falling low notes.
def lose(t):
    total = 0.0
    for k, f in enumerate((220.0, 164.8)):
        u = t - k * 0.18
        if u >= 0:
            total += (math.sin(2 * math.pi * f * u) + 0.4 * math.sin(2 * math.pi * f * 0.5 * u)) * env(u, 0.01, 0.2)
    return total


write("lose", render(0.7, lose))

# UI tap.
write("tick", render(0.04, lambda t: math.sin(2 * math.pi * 1800 * t) * math.exp(-t / 0.008)))

print("wrote", sorted(p.name for p in OUT.glob("*.wav")))
