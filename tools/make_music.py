#!/usr/bin/env python3
"""Musik latar menu & pilih misi (sintesis) -> assets/ui/audio/*.wav. Butuh numpy."""
import os, sys, wave
import numpy as np
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
rng = np.random.default_rng(3)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

def tone(m, dur, kind="tri", vib=0.0, a=0.01, r=0.15, vol=1.0):
    n = int(SR * (dur + r)); t = np.arange(n) / SR
    f = hz(m) * (1 + vib * np.sin(2 * np.pi * 5.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "tri":   x = 2 / np.pi * np.arcsin(np.sin(ph))
    elif kind == "saw":
        x = 2 * ((ph / (2 * np.pi)) % 1) - 1
        k = 18; x = np.convolve(x, np.ones(k) / k, mode="same")
    elif kind == "bell": x = np.sin(ph) + 0.4 * np.sin(2.76 * ph) * np.exp(-t * 4) + 0.2 * np.sin(5.4 * ph) * np.exp(-t * 8)
    else: x = np.sin(ph)
    e = np.ones(n); na = max(1, int(a * SR)); e[:na] = np.linspace(0, 1, na)
    nr = int(r * SR); e[int(dur * SR):] = np.linspace(1, 0, n - int(dur * SR)) if n > int(dur * SR) else 1
    if kind == "bell": e *= np.exp(-t * 2.2)
    return x * e * vol

def kick():
    t = np.arange(int(SR * 0.28)) / SR
    f = 120 * np.exp(-t * 18) + 42
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11)

def snare():
    t = np.arange(int(SR * 0.2)) / SR
    return (rng.standard_normal(len(t)) * 0.7 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t * 18)

def hat():
    t = np.arange(int(SR * 0.05)) / SR
    x = rng.standard_normal(len(t)); x = x - np.convolve(x, np.ones(6) / 6, mode="same")
    return x * np.exp(-t * 60)

class Track:
    def __init__(self, bars, bpm):
        self.beat = 60.0 / bpm
        self.total = int(bars * 4 * self.beat * SR)
        self.buf = np.zeros(self.total + SR * 3)
    def put(self, x, beat_pos, vol=1.0):
        i = int(beat_pos * self.beat * SR)
        self.buf[i:i + len(x)] += x[: len(self.buf) - i] * vol
    def finish(self, vol=0.85):
        b = self.buf
        tail = b[self.total:]
        out = b[: self.total].copy()
        out[: len(tail)] += tail[: len(out)]
        out = out - np.mean(out)
        out = np.tanh(out * 1.2) / np.max(np.abs(np.tanh(out * 1.2))) * vol
        return out

CH = {  # (bass, [tones])
    "Am": (45, [57, 60, 64, 69, 72]),
    "F":  (41, [53, 57, 60, 65, 69]),
    "C":  (48, [48, 52, 55, 60, 64]),
    "G":  (43, [55, 59, 62, 67, 71]),
}
PROG = ["Am", "F", "C", "G"]

def save(name, x):
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

def menu_theme():
    bars = 16; T = Track(bars, 104)
    pats = [[3, None, 1, None, 2, None, 4, 2], [4, None, 3, None, 2, None, 1, 0], [1, None, 2, None, 3, None, 2, 1], [2, None, 4, None, 3, None, 2, 0]]
    for bar in range(bars):
        name = PROG[bar % 4]; bass, tones = CH[name]; b0 = bar * 4
        # pad
        for m in tones[:3]:
            T.put(tone(m, 4 * 0.96, "sin", a=0.4, r=0.5, vol=0.16), b0)
            T.put(tone(m + 0.08, 4 * 0.96, "tri", a=0.5, r=0.5, vol=0.08), b0)
        # bass
        for k in range(8):
            T.put(tone(bass if k % 4 != 3 else bass + 7, 0.45, "saw", a=0.005, r=0.1, vol=0.26), b0 + k * 0.5)
        # drum
        for k in (0, 2): T.put(kick(), b0 + k, 0.7)
        for k in (1, 3): T.put(snare(), b0 + k, 0.22)
        for k in range(8): T.put(hat(), b0 + k * 0.5, 0.10 if k % 2 else 0.16)
        # lead (bar >= 4)
        if bar >= 4:
            pat = pats[(bar // 1) % 4]
            for k, idx in enumerate(pat):
                if idx is None: continue
                T.put(tone(tones[idx] + 12, 0.42, "tri", vib=0.004, a=0.01, r=0.2, vol=0.22), b0 + k * 0.5)
        # arpeggio chimes on beat 1 of every 2nd bar
        if bar % 2 == 0:
            T.put(tone(tones[2] + 12, 1.5, "bell", vol=0.12), b0)
    save("menu_theme", T.finish())

def select_theme():
    bars = 12; T = Track(bars, 82)
    for bar in range(bars):
        name = PROG[bar % 4]; bass, tones = CH[name]; b0 = bar * 4
        for m in tones[:3]:
            T.put(tone(m, 3.9, "sin", a=0.6, r=0.7, vol=0.15), b0)
        T.put(tone(bass, 3.8, "sin", a=0.2, r=0.4, vol=0.3), b0)
        order = [0, 1, 2, 3, 2, 1, 2, 4]
        for k, idx in enumerate(order):
            T.put(tone(tones[idx] + 12 if idx < 3 else tones[idx], 0.5, "bell", vol=0.11), b0 + k * 0.5)
        if bar % 4 == 0: T.put(kick(), b0, 0.35)
        for k in (1, 3): T.put(hat(), b0 + k, 0.1)
    save("select_theme", T.finish(0.8))

menu_theme(); select_theme()
print(sorted(os.listdir(OUT)))
