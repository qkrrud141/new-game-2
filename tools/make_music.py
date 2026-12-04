"""Compose and render the game's background music into assets/music/*.ogg.

Original music, synthesized from scratch with numpy (no samples), so there is nothing to license.
Every track loops seamlessly: the tail that rings past the loop point is folded back onto the start.

  floor_theme   dungeon ambience for walking the castle floors (D minor, 72 BPM, 16 bars)
  table_base    tense card-table groove: pulsing bass, ticking hats, pizzicato motif (100 BPM, 16 bars)
  table_tension layer that fades in when the stakes rise: heartbeat, tremolo strings, clock
                (same tempo and length as table_base, so the two stay in sync)

Re-run after changing a track (needs ffmpeg with libvorbis):  python3 tools/make_music.py
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(__file__).resolve().parent.parent / "assets" / "music"
rng = np.random.default_rng(5)

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def freq(name):
    pitch, octave = name[:-1], int(name[-1])
    midi = 12 * (octave + 1) + NOTE[pitch]
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(n, attack, release, sustain=1.0):
    a = max(1, int(attack * SR))
    e = np.ones(n) * sustain
    e[:min(a, n)] = np.linspace(0, sustain, min(a, n))
    r = max(1, int(release * SR))
    if r < n:
        e[-r:] *= np.linspace(1, 0, r)
    return e


def decay(n, seconds):
    return np.exp(-np.arange(n) / (seconds * SR))


def lowpass(x, cutoff):
    alpha = 1 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def loop_safe(f, n):
    """Nudges a frequency so a whole number of cycles fits the loop (no click at the seam)."""
    length = n / SR
    return max(1, round(f * length)) / length


def saw(f, n):
    t = np.arange(n) / SR
    return 2 * ((t * f) % 1.0) - 1


def tri(f, n):
    return 2 * np.abs(saw(f, n)) - 1


def sine(f, n, phase=0.0):
    return np.sin(2 * np.pi * f * np.arange(n) / SR + phase)


def pluck(f, seconds, brightness=0.5):
    """Karplus-Strong plucked string (pizzicato / harp)."""
    n = int(seconds * SR)
    period = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = (buf[j] + buf[(j + 1) % period]) * 0.5 * (0.994 + 0.004 * brightness)
    return out


def place(track, sound, start):
    """Adds `sound` into `track` at sample `start`, wrapping past the end (seamless loop)."""
    n = len(track)
    for k in range(0, len(sound), n):
        chunk = sound[k:k + n]
        s = (start + k) % n
        first = min(len(chunk), n - s)
        track[s:s + first] += chunk[:first]
        if first < len(chunk):
            track[:len(chunk) - first] += chunk[first:]


def kick(level=1.0):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 50 + 70 * np.exp(-t * 25)
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * decay(n, 0.12) * level


def hat(level=0.2, length=0.04):
    n = int(length * SR)
    noise = rng.uniform(-1, 1, n)
    noise = noise - lowpass(noise, 6000)
    return noise * decay(n, length / 3) * level


def woodblock(level=0.3):
    n = int(0.08 * SR)
    return (sine(1200, n) + 0.5 * sine(2600, n)) * decay(n, 0.015) * level


def heartbeat(level=0.8):
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for offset, amp in ((0.0, 1.0), (0.17, 0.7)):
        s = int(offset * SR)
        m = n - s
        tt = t[:m]
        f = 45 + 25 * np.exp(-tt * 30)
        out[s:] += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.08) * amp
    return out * level


def pad(chord, seconds, level=0.08, cutoff=900):
    n = int(seconds * SR)
    x = np.zeros(n)
    for note in chord:
        f = freq(note)
        x += saw(f, n) * 0.5 + saw(f * 1.004, n) * 0.5
    x = lowpass(x / len(chord), cutoff)
    return x * env(n, seconds * 0.35, seconds * 0.35) * level


def bell(f, seconds=1.6, level=0.25):
    n = int(seconds * SR)
    x = sine(f, n) + 0.4 * sine(f * 2.76, n) * decay(n, 0.25) + 0.2 * sine(f * 5.4, n) * decay(n, 0.08)
    return x * decay(n, seconds / 3) * level


def echo(x, delay, feedback, mix):
    d = int(delay * SR)
    y = x.copy()
    for k in range(1, 5):
        shifted = np.zeros_like(x)
        if d * k < len(x):
            shifted[d * k:] = x[:-d * k] * (feedback ** k)
        y += shifted * mix
    return y


def normalize(x, peak=0.85):
    return x / max(1e-9, np.max(np.abs(x))) * peak


def write_ogg(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(data.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "3",
                        str(OUT / f"{name}.ogg")], check=True)
    print("wrote", name, f"{len(x) / SR:.1f}s")


# ------------------------------------------------------------------ floor theme

def floor_theme():
    bpm, bars = 72, 16
    beat = 60 / bpm
    n = int(bars * 4 * beat * SR)
    mix = np.zeros(n)
    # Low drone that breathes.
    t = np.arange(n) / SR
    breath = 0.6 + 0.4 * np.sin(2 * np.pi * t / (8 * beat))
    drone = (tri(loop_safe(freq("D2"), n), n) * 0.6 + sine(loop_safe(freq("A2"), n), n) * 0.4) * breath
    mix += lowpass(drone, 400) * 0.18
    progression = ["Dm", "Dm", "Bb", "Bb", "Gm", "Gm", "A", "A"] * 2
    chords = {"Dm": ["D3", "F3", "A3"], "Bb": ["Bb2", "D3", "F3"], "Gm": ["G2", "Bb2", "D3"], "A": ["A2", "C#3", "E3"]}
    arps = {"Dm": ["D4", "F4", "A4", "D5"], "Bb": ["Bb3", "D4", "F4", "Bb4"], "Gm": ["G3", "Bb3", "D4", "G4"],
            "A": ["A3", "C#4", "E4", "A4"]}
    bell_track = np.zeros(n)
    for bar, chord in enumerate(progression):
        start = int(bar * 4 * beat * SR)
        if bar % 2 == 0:
            place(mix, pad(chords[chord], 8 * beat, level=0.06, cutoff=600), start)
        notes = arps[chord]
        for step in range(4):
            if rng.random() < 0.75:
                note = notes[(step + bar) % 4]
                place(bell_track, bell(freq(note), level=0.16), start + int(step * beat * SR))
    mix += echo(bell_track, beat * 0.75, 0.45, 0.5)
    # Water drips.
    for _ in range(9):
        at = int(rng.uniform(0, n))
        m = int(0.12 * SR)
        f = rng.uniform(1300, 2000) * np.exp(-np.arange(m) / (0.05 * SR))
        drip = np.sin(2 * np.pi * np.cumsum(f) / SR) * decay(m, 0.03) * 0.08
        place(mix, drip, at)
    write_ogg("floor_theme", normalize(mix, 0.7))


# ------------------------------------------------------------------ table

TABLE_BPM, TABLE_BARS = 100, 16


def table_base():
    beat = 60 / TABLE_BPM
    eighth = beat / 2
    n = int(TABLE_BARS * 4 * beat * SR)
    mix = np.zeros(n)
    roots = ["D", "D", "Bb", "A"] * 4
    bass_pattern = [0, 0, 12, 0, 3, 0, 1, 0]  # semitone offsets from the bar's root
    for bar in range(TABLE_BARS):
        root = roots[bar]
        base = freq(root + ("1" if root in ("Bb", "A") else "2"))
        for step, off in enumerate(bass_pattern):
            f = base * 2 ** (off / 12)
            m = int(eighth * 0.9 * SR)
            note = lowpass(saw(f, m), 500 if step % 2 == 0 else 350) * env(m, 0.005, 0.05)
            place(mix, np.tanh(note * 1.6) * 0.32, int((bar * 8 + step) * eighth * SR))
        for b in (0, 2):
            place(mix, kick(0.55), int((bar * 4 + b) * beat * SR))
        if bar % 4 == 3:
            place(mix, kick(0.35), int((bar * 4 + 3.5) * beat * SR))
        for step in range(8):
            level = 0.12 if step % 2 else 0.05
            place(mix, hat(level), int((bar * 8 + step) * eighth * SR))
        if bar % 4 == 0:
            chord = {"D": ["D3", "F3", "A3"], "Bb": ["Bb2", "D3", "F3"], "A": ["A2", "C#3", "E3"]}
            for k, r in enumerate(roots[bar:bar + 4]):
                place(mix, pad(chord[r], 4 * beat, level=0.05, cutoff=700), int((bar + k) * 4 * beat * SR))
    # Pizzicato motif on the second half of each 8-bar phrase.
    motif = [("D5", 0), ("F5", 1), ("E5", 2), ("C5", 3), ("D5", 4), ("A4", 6), ("Bb4", 8), ("A4", 10),
             ("G4", 12), ("A4", 14)]
    for phrase_start in (4, 12):
        for note, eighth_index in motif:
            at = int((phrase_start * 8 + eighth_index) * eighth * SR)
            place(mix, pluck(freq(note), 0.6) * 0.22, at)
    write_ogg("table_base", normalize(mix, 0.8))


def table_tension():
    beat = 60 / TABLE_BPM
    n = int(TABLE_BARS * 4 * beat * SR)
    mix = np.zeros(n)
    for b in range(TABLE_BARS * 4):
        place(mix, heartbeat(0.7), int(b * beat * SR))
        place(mix, woodblock(0.12), int((b + 0.5) * beat * SR))
    # Tremolo strings creeping upwards every 4 bars.
    t = np.arange(n) / SR
    tremolo = 0.6 + 0.4 * np.sin(2 * np.pi * (TABLE_BPM / 60 * 4) * t)  # smooth 16th-note tremolo
    for i, note in enumerate(["A4", "Bb4", "A4", "C#5"]):
        start = int(i * 4 * 4 * beat * SR)
        m = int(4 * 4 * beat * SR)
        f = freq(note)
        s = lowpass(lowpass(saw(f, m) * 0.6 + saw(f * 1.006, m) * 0.4, 1800), 2600)
        s *= env(m, 1.5, 0.6) * np.linspace(0.6, 1.0, m)
        place(mix, s * tremolo[start:start + m] * 0.16 if start + m <= n else s * 0.16, start)
    # Low rumble: filtered three times so only the bottom end is left (no hiss).
    rumble = rng.uniform(-1, 1, n)
    for _ in range(3):
        rumble = lowpass(rumble, 110)
    rumble = rumble / max(1e-9, np.max(np.abs(rumble)))
    fade = int(0.5 * SR)  # cross-fade the noise into itself so the loop seam is smooth
    rumble[:fade] = rumble[:fade] * np.linspace(0, 1, fade) + rumble[-fade:] * np.linspace(1, 0, fade)
    rumble = rumble[:-fade]
    rumble = np.concatenate([rumble, rumble[:n - len(rumble)]])
    mix += rumble * 0.22
    write_ogg("table_tension", normalize(mix, 0.8))


if __name__ == "__main__":
    floor_theme()
    table_base()
    table_tension()
