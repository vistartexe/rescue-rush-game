#!/usr/bin/env python3
"""Membuat efek suara Level 2 (sintesis) -> assets/level2/audio/*.wav. Butuh numpy."""
import os, sys, wave
import numpy as np
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "level2", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.standard_normal(int(SR * d))
def lp(x, k):   # low-pass sederhana (moving average)
    k = max(1, int(k)); return np.convolve(x, np.ones(k) / k, mode="same")
def env(x, a=0.005, r=0.1, curve=1.0):
    n = len(x); e = np.ones(n)
    na = int(a * SR); nr = int(r * SR)
    if na: e[:na] = np.linspace(0, 1, na)
    if nr: e[-nr:] *= np.linspace(1, 0, nr) ** curve
    return x * e
def decay(x, tau): return x * np.exp(-np.arange(len(x)) / SR / tau)
def sine(f, d): return np.sin(2 * np.pi * f * t(d))
def loopify(x, fade=0.25):
    n = int(fade * SR); y = x.copy()
    w = np.linspace(0, 1, n)
    y[:n] = x[:n] * w + x[-n:] * (1 - w)
    return y[:-n]
def save(name, x, vol=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * vol
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

# gemuruh gempa (loop)
d = 4.0
x = lp(noise(d), 40) * 3 + sine(38, d) * 0.9 + sine(55, d) * 0.5 * (1 + 0.5 * np.sin(2 * np.pi * 3 * t(d)))
x *= 0.7 + 0.3 * np.sin(2 * np.pi * 7 * t(d))
save("rumble_loop", loopify(x, 0.3), 0.85)
# gempa besar (sekali)
d = 3.0
x = (lp(noise(d), 30) * 3 + sine(33, d) * 0.9 + lp(noise(d), 4) * 0.25 * (np.sin(2 * np.pi * 9 * t(d)) > 0))
x = env(x, 0.15, 1.0)
save("quake_big", x, 0.9)
# runtuhan / benturan
d = 0.9
x = lp(noise(d), 6) * 2.2 + sine(60, d) * 1.2 + noise(d) * 0.35
save("crash", env(decay(x, 0.25), 0.002, 0.2), 0.95)
x = noise(0.35); x = lp(x, 3) + sine(90, 0.35) * 0.8
save("rock_hit", env(decay(x, 0.07), 0.001, 0.1), 0.9)
# remah beton
d = 0.8
x = noise(d) * (rng.random(int(SR * d)) > 0.93) * 1.0
x = lp(x, 2) + lp(noise(d), 8) * 0.8
save("crumble", env(decay(x, 0.3), 0.002, 0.3), 0.85)
# peringatan batu jatuh
d = 0.5
x = np.concatenate([env(sine(880, 0.12) + 0.4 * sine(1760, 0.12), 0.005, 0.03),
                    np.zeros(int(0.04 * SR)),
                    env(sine(880, 0.12) + 0.4 * sine(1760, 0.12), 0.005, 0.03)])
save("warning_beep", x, 0.5)
# ambil barang
x = np.concatenate([env(sine(660, 0.09), 0.003, 0.04), env(sine(990, 0.16) + 0.3 * sine(1980, 0.16), 0.003, 0.12)])
save("pickup", decay(x, 0.3), 0.6)
# dentang logam (linggis)
d = 0.35
x = sum(sine(f, d) * a for f, a in ((1180, 1), (1930, 0.6), (3170, 0.4), (520, 0.5))) + noise(d) * 0.15
save("clank", env(decay(x, 0.07), 0.001, 0.1), 0.8)
# derit pintu
d = 0.9
f = 180 + 120 * np.sin(2 * np.pi * 2.2 * t(d)) + 60 * t(d)
x = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.6 + lp(noise(d), 3) * 1.2
save("door_creak", env(x * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t(d))), 0.05, 0.25), 0.55)
# papan dipasang
d = 0.4
x = sine(95, d) * 1.2 + lp(noise(d), 5) * 1.5
save("plank_place", env(decay(x, 0.09), 0.001, 0.1), 0.9)
# tangga
x = lp(noise(0.12), 3) + sine(240, 0.12) * 0.4
save("ladder", env(decay(x, 0.03), 0.001, 0.04), 0.5)
# langkah & lompat
x = lp(noise(0.1), 8) + sine(110, 0.1) * 0.5
save("step", env(decay(x, 0.025), 0.001, 0.04), 0.45)
f = 300 + 700 * t(0.14)
save("jump", env(np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.6, 0.005, 0.07), 0.4)
# ketik dialog
save("blip", env(sine(720, 0.035), 0.002, 0.02), 0.35)
# gendong / angkat korban
x = lp(noise(0.25), 14) * 1.5 + sine(150, 0.25) * 0.4
save("carry", env(x, 0.04, 0.12), 0.5)
# radio berdering (telepon kuno)
ring = (sine(1400, 0.45) + sine(1700, 0.45)) * (np.sin(2 * np.pi * 22 * t(0.45)) > -0.2)
x = np.concatenate([ring, np.zeros(int(0.15 * SR)), ring])
save("radio_ring", env(x, 0.005, 0.05), 0.45)
# statis radio (loop)
d = 3.0
x = noise(d) - lp(noise(d), 6)
m = rng.random(int(d * 20) + 1).repeat(int(SR / 20))[: len(x)]
x *= 0.6 + 0.4 * m
save("radio_static", loopify(x, 0.2), 0.3)
# angin & debu (loop)
d = 5.0
x = lp(noise(d), 60) * 6 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.35 * t(d))) + lp(noise(d), 18) * 0.5
save("wind_loop", loopify(x, 0.4), 0.5)
# terluka
d = 0.35
f = 220 - 120 * t(d)
x = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.7 + noise(d) * 0.2
save("hurt", env(x, 0.003, 0.2), 0.7)
# korban bebas / selamat (naik tiga nada)
x = np.concatenate([env(sine(f, 0.12) + 0.3 * sine(f * 2, 0.12), 0.004, 0.06) for f in (523, 659, 784)])
save("freed", x, 0.55)
# detak langkah cepat saat gempa susulan: sirine pendek
f = 500 + 300 * np.sin(2 * np.pi * 3 * t(1.2))
save("aftershock_alert", env(np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5, 0.02, 0.2), 0.4)
# tombol dialog
save("select", env(sine(520, 0.06) + sine(780, 0.06) * 0.5, 0.003, 0.03), 0.4)
print(sorted(os.listdir(OUT)))
