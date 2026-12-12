#!/usr/bin/env python3
"""Synthesise every sound effect and music loop for Wobble Wheels.

Nothing is downloaded or sampled: each file is built from sine waves, shaped
noise and simple envelopes, with fixed random seeds, so running this twice
gives byte-identical files and the project owns the result outright.

    python3 tools/make_audio.py

Each racer kind (racers plan, A7) has its own engine loop and boost and
landing sounds; cars keep the originals.

Writes (16-bit PCM mono WAV):
    assets/audio/sfx/<id>.wav     44100 Hz
    assets/audio/music/<id>.wav   32000 Hz
    assets/audio/ambient/<id>.wav 32000 Hz (world ambience loops)
    assets/audio/manifest.json    id, path, seconds, loop, peak_dbfs, rms_dbfs

Loops carry a WAV 'smpl' chunk so Godot imports them with the loop flag on.
Exits 1 if any loudness or loop rule is broken.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio"
SFX_SR = 44100
MUS_SR = 32000
TAU = 2.0 * math.pi


# ---------------------------------------------------------------- helpers

def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


NOTE_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def name_to_midi(n):
    pc = NOTE_PC[n[0]]
    i = 1
    if n[i] == "#":
        pc += 1
        i += 1
    elif n[i] == "b":
        pc -= 1
        i += 1
    return 12 * (int(n[i:]) + 1) + pc


def tarr(sr, dur):
    return np.arange(int(round(dur * sr))) / sr


def rng(seed):
    return np.random.default_rng(seed)


def fft_filter(x, sr, lo=None, hi=None, order=4):
    """Zero-phase Butterworth-shaped band filter (circular, so loop-safe)."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    f[0] = 1e-3
    H = np.ones_like(f)
    if lo:
        H *= 1.0 / (1.0 + (lo / f) ** (2 * order))
    if hi:
        H *= 1.0 / (1.0 + (f / hi) ** (2 * order))
    return np.fft.irfft(X * H, len(x))


def noise(seed, n):
    x = rng(seed).standard_normal(n)
    return x / np.max(np.abs(x))


def phase(f, sr):
    if np.isscalar(f):
        return None
    return TAU * np.cumsum(f) / sr


def tone(sr, f, dur, harm, a=0.005, r=0.05, decay=None, bend=None):
    """Additive tone. f may be a scalar or per-sample array. Returns dur + r."""
    n = int(round((dur + r) * sr))
    t = np.arange(n) / sr
    if np.isscalar(f):
        ph = TAU * f * t
        fmax = f
    else:
        ph = TAU * np.cumsum(f[:n]) / sr
        fmax = float(np.max(f))
    y = np.zeros(n)
    tot = 0.0
    for k, w in harm:
        if k * fmax < 0.45 * sr:
            y += w * np.sin(k * ph)
            tot += abs(w)
    y /= max(tot, 1e-9)
    env = np.minimum(1.0, t / max(a, 1e-4))
    if decay:
        env = env * np.exp(-t / decay)
    rel = np.where(t < dur, 1.0, np.clip(1.0 - (t - dur) / max(r, 1e-4), 0, 1) ** 2)
    return y * env * rel


SINE = [(1, 1.0)]
SOFT = [(1, 1.0), (2, 0.22), (3, 0.07)]
TRI = [(1, 1.0), (3, -1 / 9), (5, 1 / 25), (7, -1 / 49)]
SQ = [(1, 1.0), (3, 0.24), (5, 0.10), (7, 0.05), (9, 0.025)]


def bell(sr, f, dur, decay=0.25, bright=1.0):
    n = int(round(dur * sr))
    t = np.arange(n) / sr
    y = np.zeros(n)
    for k, w, d in ((1.0, 1.0, 1.0), (2.0, 0.30 * bright, 1.8), (3.0, 0.12 * bright, 2.8), (4.1, 0.05 * bright, 4.0)):
        if k * f < 0.45 * sr:
            y += w * np.sin(TAU * k * f * t) * np.exp(-t * d / decay)
    y *= np.minimum(1.0, t / 0.003)
    return y / 1.5


def put(buf, start, sig, gain=1.0):
    """Mix sig into buf at sample index start (clipped at the end)."""
    s = int(start)
    e = min(len(buf), s + len(sig))
    if e > s:
        buf[s:e] += gain * sig[: e - s]


def put_wrap(buf, start, sig, gain=1.0):
    """Mix sig into buf, wrapping the tail round to the start (loop-safe)."""
    n = len(buf)
    s = int(start) % n
    i = 0
    while i < len(sig):
        k = min(len(sig) - i, n - s)
        buf[s:s + k] += gain * sig[i:i + k]
        i += k
        s = 0


def fades(x, sr, ms=3.0):
    k = max(2, int(sr * ms / 1000.0))
    x = x.copy()
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    return x


def sweep_noise(sr, dur, c0, c1, seed, peak_t=None, width=0.25, bands=12, bw=1.5):
    """Noise whose band centre glides c0 -> c1, built from cross-faded bands."""
    n = int(round(dur * sr))
    t = np.arange(n) / sr
    base = noise(seed, n)
    y = np.zeros(n)
    for i in range(bands):
        u = i / (bands - 1)
        c = c0 * (c1 / c0) ** u
        band = fft_filter(base, sr, lo=c / bw, hi=c * bw, order=2)
        band /= max(np.max(np.abs(band)), 1e-9)
        y += band * np.exp(-(((t / dur) - u) / (width / 2)) ** 2)
    return y / max(np.max(np.abs(y)), 1e-9)


def rms_db(x):
    return 20 * math.log10(max(math.sqrt(float(np.mean(x * x))), 1e-9))


def active_rms_db(x, sr):
    """RMS over the audible part: 10 ms windows within 40 dB of the loudest."""
    w = max(1, int(0.01 * sr))
    n = len(x) // w
    if n == 0:
        return rms_db(x)
    e = np.mean(x[: n * w].reshape(n, w) ** 2, axis=1)
    sel = e >= e.max() * 1e-4
    return 10 * math.log10(max(float(np.mean(e[sel])), 1e-12))


def peak_db(x):
    return 20 * math.log10(max(float(np.max(np.abs(x))), 1e-9))


def fit(x, target_db, ceil_db, measure):
    """Gain x (with a tanh ceiling) so measure(out) hits target_db."""
    c = 10 ** (ceil_db / 20.0)
    lo, hi = -3.0, 3.0
    for _ in range(50):
        mid = (lo + hi) / 2
        out = c * np.tanh((10 ** mid) * x / c)
        if measure(out) < target_db:
            lo = mid
        else:
            hi = mid
    return c * np.tanh((10 ** ((lo + hi) / 2)) * x / c)


def write_wav(path, x, sr, loop):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.round(np.clip(x, -1, 1) * 32767).astype("<i2")
    data = pcm.tobytes()
    fmt = struct.pack("<HHIIHH", 1, 1, sr, sr * 2, 2, 16)
    chunks = b"fmt " + struct.pack("<I", len(fmt)) + fmt
    chunks += b"data" + struct.pack("<I", len(data)) + data
    if loop:
        smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / sr), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<IIIIII", 0, 0, 0, len(pcm) - 1, 0, 0)
        chunks += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    path.write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)
    return pcm.astype(np.float64) / 32767.0


# ---------------------------------------------------------------- sfx

def sfx_engine_loop():
    sr = SFX_SR
    n = sr  # 1.000 s: 110 Hz, 55 Hz, 25 Hz and 5 Hz all complete whole cycles
    t = np.arange(n) / sr
    y = np.zeros(n)
    for k, w in ((1, 1.0), (2, 0.62), (3, 0.42), (4, 0.24), (5, 0.16), (6, 0.09), (7, 0.05)):
        y += w * np.sin(TAU * 110 * k * t)
    y += 0.35 * np.sin(TAU * 55 * t)
    wob = 1.0 + 0.22 * np.sin(TAU * 25 * t) + 0.07 * np.sin(TAU * 5 * t + 0.7) * np.sin(TAU * 5 * t)
    return y * wob


def sfx_skid_loop():
    sr = SFX_SR
    n = int(0.8 * sr)  # 0.8 s: 1000 Hz, 5 Hz vibrato, 2.5 Hz wobble all whole cycles
    t = np.arange(n) / sr
    hiss = fft_filter(noise(11, n), sr, lo=1800, hi=4200, order=2)
    hiss /= np.max(np.abs(hiss))
    squeal = np.sin(TAU * 1000 * t + 2.2 * np.sin(TAU * 5 * t))
    squeal += 0.3 * np.sin(TAU * 1500 * t + 1.5 * np.sin(TAU * 5 * t))
    wob = 0.8 + 0.2 * np.sin(TAU * 2.5 * t)
    return (0.55 * hiss + 0.45 * squeal) * wob


def sfx_wind_loop():
    """Air rushing past at speed (the player's own car, and later the flying
    racers' engine). 2.0 s: the circular filter makes the noise loop cleanly,
    and the 0.5 Hz and 1.5 Hz gusts complete whole cycles."""
    sr = SFX_SR
    n = 2 * sr
    t = np.arange(n) / sr
    low = fft_filter(noise(23, n), sr, lo=180, hi=900, order=2)
    high = fft_filter(noise(29, n), sr, lo=900, hi=2600, order=2)
    low /= np.max(np.abs(low))
    high /= np.max(np.abs(high))
    gust = 0.78 + 0.14 * np.sin(TAU * 0.5 * t) + 0.08 * np.sin(TAU * 1.5 * t + 1.1)
    return (0.75 * low + 0.35 * high) * gust


def sfx_countdown_beep():
    return tone(SFX_SR, 660, 0.13, SOFT, a=0.015, r=0.05)


def sfx_go():
    sr = SFX_SR
    y = np.zeros(int(0.5 * sr))
    put(y, 0, tone(sr, 784, 0.12, SOFT, a=0.012, r=0.04), 0.8)
    put(y, 0.15 * sr, tone(sr, 1047, 0.3, SOFT, a=0.012, r=0.05, decay=0.5), 1.0)
    put(y, 0.15 * sr, tone(sr, 1568, 0.3, SINE, a=0.012, r=0.05, decay=0.3), 0.35)
    return y


def arp(sr, notes, step, tail, total, bright=1.0, decay=0.3):
    y = np.zeros(int(total * sr))
    for i, m in enumerate(notes):
        put(y, i * step * sr, bell(sr, mtof(m), tail, decay=decay, bright=bright))
    return y


def sfx_lap():
    sr = SFX_SR
    return arp(sr, [72, 76, 79], 0.13, 0.3, 0.5, decay=0.18)


def sfx_final_lap():
    sr = SFX_SR
    y = arp(sr, [67, 72, 76, 79], 0.17, 0.5, 1.0, decay=0.3)
    put(y, 0.51 * sr, bell(sr, mtof(84), 0.49, decay=0.35), 0.5)
    put(y, 0.51 * sr, bell(sr, mtof(72), 0.49, decay=0.35), 0.4)
    return y


def sfx_finish_jingle():
    sr = SFX_SR
    step = 0.17
    seq = "C5 E5 G5 C6 G5 C6 E6 . D6 B5 G5 B5 C6 . . ."
    toks = seq.split()
    y = np.zeros(int(2.9 * sr))
    for i, tk in enumerate(toks):
        if tk in (".", "-"):
            continue
        m = name_to_midi(tk)
        put(y, i * step * sr, bell(sr, mtof(m), 0.7, decay=0.25))
        put(y, i * step * sr, bell(sr, mtof(m - 12), 0.7, decay=0.3), 0.25)
    t0 = 12 * step * sr
    for m, g in ((60, 0.7), (64, 0.55), (67, 0.55), (72, 0.7), (79, 0.35)):
        put(y, t0, bell(sr, mtof(m), 2.8 - 12 * step, decay=0.7), g)
    for m, d in ((60, 0.0), (67, 0.17), (76, 0.34)):  # little sparkle at the end
        put(y, t0 + (0.25 + d) * sr, bell(sr, mtof(m + 24), 0.5, decay=0.2), 0.15)
    return y


def sfx_wall_bump():
    sr = SFX_SR
    n = int(0.25 * sr)
    t = np.arange(n) / sr
    y = np.zeros(n)
    f = 70 + 80 * np.exp(-t / 0.03)
    y += np.sin(np.cumsum(TAU * f / sr)) * np.exp(-t / 0.05) * np.minimum(1, t / 0.002)
    f2 = 90 + 60 * np.exp(-t / 0.03)
    b = np.sin(np.cumsum(TAU * f2 / sr)) * np.exp(-t / 0.035) * np.minimum(1, t / 0.002)
    put(y, 0.085 * sr, b, 0.45)
    click = fft_filter(noise(21, n), sr, hi=500, order=2)
    y += 0.25 * click * np.exp(-t / 0.01)
    return y


def sfx_car_bump():
    sr = SFX_SR
    n = int(0.3 * sr)
    t = np.arange(n) / sr
    f = 200 * (1 + 0.45 * np.exp(-t / 0.09) * np.cos(TAU * 12 * t))
    y = np.sin(np.cumsum(TAU * f / sr)) + 0.25 * np.sin(np.cumsum(TAU * 2 * f / sr))
    y *= np.exp(-t / 0.09) * np.minimum(1, t / 0.003)
    th = np.sin(np.cumsum(TAU * (50 + 70 * np.exp(-t / 0.025)) / sr)) * np.exp(-t / 0.05) * np.minimum(1, t / 0.002)
    return 0.7 * y + 0.9 * th


def sfx_reset_poof():
    sr = SFX_SR
    n = int(0.5 * sr)
    y = sweep_noise(sr, 0.5, 500, 2600, 31, width=0.5)
    t = np.arange(n) / sr
    y *= np.minimum(1, t / 0.02) * np.exp(-t / 0.16)
    for i, m in enumerate((84, 88, 91, 96)):
        put(y, (0.1 + 0.07 * i) * sr, bell(sr, mtof(m), 0.3, decay=0.12), 0.18)
    return y


def sfx_boost():
    sr = SFX_SR
    n = int(0.8 * sr)
    t = np.arange(n) / sr
    y = sweep_noise(sr, 0.8, 300, 3800, 41, width=0.35)
    y *= np.sin(np.pi * np.minimum(1, t / 0.8) ** 0.8) ** 1.2
    tn = np.sin(np.cumsum(TAU * (260 + 700 * (t / 0.8) ** 1.5) / sr)) * np.sin(np.pi * t / 0.8)
    y = y + 0.35 * tn
    for i, m in enumerate((79, 83, 86, 91, 95)):
        put(y, (0.3 + 0.08 * i) * sr, bell(sr, mtof(m), 0.3, decay=0.1), 0.16)
    return y


def sfx_star():
    sr = SFX_SR
    y = np.zeros(int(0.35 * sr))
    put(y, 0, bell(sr, mtof(84), 0.3, decay=0.12))
    put(y, 0.08 * sr, bell(sr, mtof(91), 0.27, decay=0.14), 1.0)
    return y


def sfx_bonus_star():
    sr = SFX_SR
    y = np.zeros(int(0.7 * sr))
    for i, m in enumerate((72, 76, 79, 84, 88, 91, 96)):
        put(y, i * 0.055 * sr, bell(sr, mtof(m), 0.3, decay=0.14), 0.8)
    for m in (84, 88, 91, 96):
        put(y, 0.40 * sr, bell(sr, mtof(m), 0.3, decay=0.2), 0.5)
    return y


def sfx_splash():
    sr = SFX_SR
    n = int(0.6 * sr)
    t = np.arange(n) / sr
    y = fft_filter(noise(51, n), sr, lo=300, hi=2400, order=2)
    y = y / np.max(np.abs(y)) * np.minimum(1, t / 0.008) * (0.7 * np.exp(-t / 0.07) + 0.3 * np.exp(-t / 0.22))
    r = rng(52)
    for _ in range(9):
        st = r.uniform(0.04, 0.5)
        f0 = r.uniform(400, 900)
        m = int(0.07 * sr)
        tt = np.arange(m) / sr
        b = np.sin(np.cumsum(TAU * f0 * (1 + 2.5 * tt / 0.07) / sr)) * np.exp(-tt / 0.02) * np.minimum(1, tt / 0.003)
        put(y, st * sr, b, 0.3 * (1 - st))
    return y


def sfx_boing():
    sr = SFX_SR
    n = int(0.5 * sr)
    t = np.arange(n) / sr
    f = 300 * 2 ** (0.9 * np.exp(-t / 0.18) * np.cos(TAU * 8 * t) - 0.1)
    p = np.cumsum(TAU * f / sr)
    y = np.sin(p) + 0.3 * np.sin(2 * p)
    return y * np.exp(-t / 0.2) * np.minimum(1, t / 0.004)


def sfx_whoosh():
    sr = SFX_SR
    n = int(0.5 * sr)
    t = np.arange(n) / sr
    y = sweep_noise(sr, 0.5, 500, 2000, 61, width=0.5)
    return y * np.sin(np.pi * t / 0.5) ** 1.5


def sfx_land():
    sr = SFX_SR
    n = int(0.35 * sr)
    t = np.arange(n) / sr
    y = np.sin(np.cumsum(TAU * (55 + 65 * np.exp(-t / 0.03)) / sr)) * np.exp(-t / 0.07) * np.minimum(1, t / 0.002)
    r = fft_filter(noise(71, n), sr, lo=400, hi=1800, order=2)
    r /= np.max(np.abs(r))
    for st, g in ((0.05, 0.5), (0.1, 0.35), (0.16, 0.25), (0.21, 0.15)):
        m = int(0.04 * sr)
        tt = np.arange(m) / sr
        put(y, st * sr, r[: m] * np.exp(-tt / 0.012), g)
    return y


def sfx_ui_move():
    return tone(SFX_SR, 880, 0.03, SOFT, a=0.004, r=0.03)


def sfx_ui_select():
    sr = SFX_SR
    y = np.zeros(int(0.15 * sr))
    put(y, 0, tone(sr, 660, 0.05, SOFT, a=0.005, r=0.03, decay=0.08))
    put(y, 0.06 * sr, tone(sr, 990, 0.06, SOFT, a=0.005, r=0.03, decay=0.08))
    return y


def sfx_ui_back():
    sr = SFX_SR
    y = np.zeros(int(0.15 * sr))
    put(y, 0, tone(sr, 880, 0.05, SOFT, a=0.005, r=0.03, decay=0.08))
    put(y, 0.06 * sr, tone(sr, 587, 0.06, SOFT, a=0.005, r=0.03, decay=0.08))
    return y


def sfx_ui_join():
    sr = SFX_SR
    n = int(0.3 * sr)
    t = np.arange(n) / sr
    y = np.zeros(n)
    f1 = 600 * 2 ** (t[: int(0.12 * sr)] / 0.12)
    y[: len(f1)] += np.sin(np.cumsum(TAU * f1 / sr)) * np.sin(np.pi * np.linspace(0, 1, len(f1))) ** 0.7
    put(y, 0.12 * sr, tone(sr, 1319, 0.1, SOFT, a=0.006, r=0.06, decay=0.15))
    put(y, 0.12 * sr, tone(sr, 1760, 0.1, SINE, a=0.006, r=0.06, decay=0.12), 0.3)
    return y


def sfx_ui_toggle():
    sr = SFX_SR
    n = int(0.08 * sr)
    t = np.arange(n) / sr
    y = np.sin(TAU * 1000 * t) * np.exp(-t / 0.02) * np.minimum(1, t / 0.002)
    c = fft_filter(noise(81, n), sr, lo=1500, hi=5000, order=2)
    return y + 0.15 * c * np.exp(-t / 0.004)


def sfx_slider_tick():
    sr = SFX_SR
    n = int(0.04 * sr)
    t = np.arange(n) / sr
    return np.sin(TAU * 1200 * t) * np.exp(-t / 0.008) * np.minimum(1, t / 0.0015)


def sfx_wrong_way():
    sr = SFX_SR
    y = np.zeros(int(0.5 * sr))
    put(y, 0, tone(sr, 784, 0.16, TRI + [(2, 0.3)], a=0.02, r=0.04))
    n2 = int(0.3 * sr)
    t = np.arange(n2) / sr
    f = 659 * (1 - 0.03 * t / 0.3)
    put(y, 0.2 * sr, tone(sr, f, 0.26, TRI + [(2, 0.3)], a=0.02, r=0.04, decay=0.4), 0.9)
    return y


def two_note(sr, a, b):
    y = np.zeros(int(0.25 * sr))
    put(y, 0, tone(sr, mtof(a), 0.09, SOFT, a=0.01, r=0.04))
    put(y, 0.11 * sr, tone(sr, mtof(b), 0.09, SOFT, a=0.01, r=0.05))
    return y


def sfx_pause():
    return two_note(SFX_SR, 76, 72)


def sfx_unpause():
    return two_note(SFX_SR, 72, 76)


# ---------------------------------------------------------------- racer kinds
# Racers plan, A7: an engine voice per kind and a boost and landing sound per
# kind, so a child can hear their own racer in split-screen.

def sfx_big_engine_loop():
    """A monster truck: a deeper, rumblier engine than the cars. 1.000 s: 55,
    27.5, 12 and 3 Hz all complete whole cycles."""
    sr = SFX_SR
    n = sr
    t = np.arange(n) / sr
    y = np.zeros(n)
    for k, w in ((1, 1.0), (2, 0.8), (3, 0.55), (4, 0.4), (5, 0.25), (6, 0.18), (8, 0.08)):
        y += w * np.sin(TAU * 55 * k * t)
    y += 0.5 * np.sin(TAU * 27.5 * t)
    grit = fft_filter(noise(81, n), sr, lo=80, hi=700, order=2)
    y += 0.5 * grit / np.max(np.abs(grit))
    wob = 1.0 + 0.3 * np.sin(TAU * 12 * t) + 0.1 * np.sin(TAU * 3 * t + 0.4)
    return y * wob


def sfx_jet_loop():
    """A jetpack: a steady soft hiss over a low roar, no pulsing. 2.0 s: the
    circular filter loops cleanly and the 0.5 Hz drift completes a cycle."""
    sr = SFX_SR
    n = 2 * sr
    t = np.arange(n) / sr
    hiss = fft_filter(noise(83, n), sr, lo=1500, hi=5500, order=2)
    roar = fft_filter(noise(85, n), sr, lo=70, hi=380, order=2)
    hiss /= np.max(np.abs(hiss))
    roar /= np.max(np.abs(roar))
    drift = 0.9 + 0.1 * np.sin(TAU * 0.5 * t)
    return (0.45 * hiss + 0.8 * roar) * drift


def sfx_boost_truck():
    """A truck on a boost pad: the engine revs up hard with a growl."""
    sr = SFX_SR
    n = int(round(0.8 * sr))
    t = np.arange(n) / sr
    f = 60 + 150 * (t / 0.8) ** 0.7
    p = np.cumsum(TAU * f / sr)
    y = np.sin(p) + 0.7 * np.sin(2 * p) + 0.45 * np.sin(3 * p) + 0.25 * np.sin(4 * p)
    y *= 1.0 + 0.3 * np.sin(TAU * 18 * t)
    grit = sweep_noise(sr, 0.8, 150, 900, 87, width=0.5)
    y = (0.8 * y / np.max(np.abs(y)) + 0.4 * grit) * np.minimum(1, t / 0.02) * np.sin(np.pi * np.minimum(1, t / 0.8)) ** 0.5
    return y


def sfx_boost_flyer():
    """A flying kid on a boost pad: a rising whoosh with a light chime."""
    sr = SFX_SR
    n = int(round(0.7 * sr))
    t = np.arange(n) / sr
    y = sweep_noise(sr, 0.7, 600, 5000, 89, width=0.45) * np.sin(np.pi * t / 0.7) ** 1.2
    for i, m in enumerate((84, 88, 91)):
        put(y, (0.25 + 0.07 * i) * sr, bell(sr, mtof(m), 0.25, decay=0.09), 0.14)
    return y


def sfx_boost_jet():
    """A jetpack hero on a boost pad: the jets light with a soft roar that
    swells and settles, never a bang."""
    sr = SFX_SR
    n = int(round(0.8 * sr))
    t = np.arange(n) / sr
    roar = sweep_noise(sr, 0.8, 120, 700, 91, width=0.6)
    hiss = sweep_noise(sr, 0.8, 1500, 6000, 93, width=0.6)
    env = np.minimum(1, t / 0.06) * np.exp(-np.maximum(t - 0.25, 0) / 0.3)
    return (0.8 * roar + 0.45 * hiss) * env


def sfx_land_truck():
    """A monster truck landing: a deep thud with a big springy boing."""
    sr = SFX_SR
    n = int(round(0.55 * sr))
    t = np.arange(n) / sr
    f = 150 * 2 ** (0.8 * np.exp(-t / 0.2) * np.cos(TAU * 6 * t) - 0.2)
    p = np.cumsum(TAU * f / sr)
    y = (np.sin(p) + 0.35 * np.sin(2 * p)) * np.exp(-t / 0.22) * np.minimum(1, t / 0.004)
    thud = np.sin(np.cumsum(TAU * (45 + 50 * np.exp(-t / 0.03)) / sr)) * np.exp(-t / 0.06)
    return 0.7 * y + 0.6 * thud


def sfx_land_flyer():
    """A flying kid landing: a gentle falling whoosh, no thud."""
    sr = SFX_SR
    n = int(round(0.45 * sr))
    t = np.arange(n) / sr
    y = sweep_noise(sr, 0.45, 2200, 500, 95, width=0.6)
    return y * np.sin(np.pi * t / 0.45) ** 1.3


def sfx_land_jet():
    """A jetpack hero landing: a small soft puff of jet smoke."""
    sr = SFX_SR
    n = int(round(0.3 * sr))
    t = np.arange(n) / sr
    y = fft_filter(noise(97, n), sr, lo=150, hi=1400, order=2)
    y /= np.max(np.abs(y))
    return y * np.minimum(1, t / 0.01) * np.exp(-t / 0.07)


# Ambient life (ambient life plan, phase L3): far-off sounds from the
# background, quieter than any racer sound in the bank (volume_db there) and
# unlike the boost, star and bumper sounds.

def sfx_life_plane():
    """A propeller plane passing high overhead: a soft low drone that swells
    and fades over three seconds, its pitch sinking a little as it goes."""
    sr = SFX_SR
    n = 3 * sr
    t = np.arange(n) / sr
    f = 92 * (1.0 + 0.05 * np.cos(np.pi * t / 3.0))
    p = np.cumsum(TAU * f / sr)
    hum = np.sin(p) + 0.55 * np.sin(2 * p) + 0.3 * np.sin(3 * p) + 0.15 * np.sin(5 * p)
    hum *= 1.0 + 0.12 * np.sin(TAU * 11 * t)
    air = fft_filter(noise(101, n), sr, lo=200, hi=1200, order=2)
    air /= np.max(np.abs(air))
    return (0.8 * hum / np.max(np.abs(hum)) + 0.25 * air) * np.sin(np.pi * t / 3.0) ** 1.5


def sfx_life_splash():
    """A dolphin dropping back into the sea far off: a soft low wash with a
    few round bubbles, gentler than the puddle splash."""
    sr = SFX_SR
    n = int(0.7 * sr)
    t = np.arange(n) / sr
    y = fft_filter(noise(103, n), sr, lo=120, hi=1100, order=2)
    y = y / np.max(np.abs(y)) * np.minimum(1, t / 0.03) * np.exp(-t / 0.18)
    r = rng(104)
    for _ in range(5):
        st = r.uniform(0.08, 0.45)
        f0 = r.uniform(250, 500)
        m = int(0.09 * sr)
        tt = np.arange(m) / sr
        b = np.sin(np.cumsum(TAU * f0 * (1 + 1.5 * tt / 0.09) / sr)) * np.exp(-tt / 0.03) * np.minimum(1, tt / 0.005)
        put(y, st * sr, b, 0.25 * (1 - st))
    return y


def sfx_life_gull():
    """Two gull calls far off: a falling 'kee-ow' each, softly reedy."""
    sr = SFX_SR
    n = int(0.9 * sr)
    y = np.zeros(n)
    for k, (st, f0) in enumerate(((0.0, 1500.0), (0.42, 1350.0))):
        m = int(0.36 * sr)
        tt = np.arange(m) / sr
        f = f0 * (1.0 - 0.3 * (tt / 0.36) ** 1.4) * (1.0 + 0.012 * np.sin(TAU * 28 * tt))
        p = np.cumsum(TAU * f / sr)
        call = np.sin(p) + 0.35 * np.sin(2 * p) + 0.12 * np.sin(3 * p)
        env = np.minimum(1, tt / 0.03) * np.sin(np.pi * np.minimum(1, tt / 0.36)) ** 0.8
        put(y, st * sr, call * env, 1.0 - 0.25 * k)
    return y


def sfx_crush():
    """A junk car folding under a monster truck (arena plan, A4): a dull
    metal crunch with crackles in it and a soft thud under it. Not harsh."""
    sr = SFX_SR
    n = int(0.55 * sr)
    t = np.arange(n) / sr
    body = fft_filter(noise(41, n), sr, lo=500, hi=3200, order=2)
    body /= np.max(np.abs(body))
    crackle = np.zeros(n)
    r = rng(42)
    for start in np.sort(r.uniform(0.0, 0.3, 9)):
        k = int(start * sr)
        ln = int(0.012 * sr)
        if k + ln < n:
            crackle[k:k + ln] += r.uniform(0.5, 1.0) * np.hanning(ln)
    y = body * (np.exp(-t / 0.12) * 0.6 + crackle * 0.8) * np.minimum(1, t / 0.004)
    thud = np.sin(np.cumsum(TAU * (60 + 70 * np.exp(-t / 0.03)) / sr)) * np.exp(-t / 0.08) * np.minimum(1, t / 0.002)
    return 0.8 * y + 0.9 * thud


def sfx_air_horn():
    """The arena's start horn (arena plan, A8): two friendly notes a major
    third apart, soft at the start and end, played once at GO."""
    sr = SFX_SR
    dur = 0.9
    t = np.arange(int(dur * sr)) / sr
    env = np.minimum(1, t / 0.04) * np.minimum(1, (dur - t) / 0.18)
    y = np.zeros_like(t)
    for f, g in ((311.0, 1.0), (392.0, 0.8)):
        ph = TAU * f * t + 0.03 * np.sin(TAU * 5.0 * t)
        for h, a in ((1, 1.0), (2, 0.5), (3, 0.3), (4, 0.15), (5, 0.08)):
            y += g * a * np.sin(h * ph)
    return fft_filter(y * env, sr, hi=3000, order=2)


def sfx_cheer():
    """A crowd cheering (arena plan, A8): a swell of many voices, bright in
    the middle, with claps, then dying away. Used at the finish."""
    sr = SFX_SR
    dur = 1.6
    n = int(dur * sr)
    t = np.arange(n) / sr
    voices = np.zeros(n)
    for k, (lo, hi) in enumerate(((300, 900), (700, 1700), (1500, 3200))):
        band = fft_filter(noise(51 + k, n), sr, lo=lo, hi=hi, order=2)
        voices += band / np.max(np.abs(band)) * (1.0 - 0.25 * k) * (0.8 + 0.2 * np.sin(TAU * (3 + k) * t))
    env = np.minimum(1, t / 0.25) * np.exp(-np.maximum(t - 0.55, 0) / 0.45)
    y = voices * env * 0.6
    r = rng(55)
    for start in r.uniform(0.05, 1.2, 26):
        k = int(start * sr)
        ln = int(0.02 * sr)
        if k + ln < n:
            y[k:k + ln] += r.uniform(0.2, 0.45) * fft_filter(noise(int(start * 1000), ln), sr, lo=1200, hi=6000, order=1)
    return y


# id, builder, loop, target rms (dB active), 
SFX = [
    ("engine_loop", sfx_engine_loop, True, -19.0),
    ("skid_loop", sfx_skid_loop, True, -20.0),
    ("wind_loop", sfx_wind_loop, True, -20.0),
    ("countdown_beep", sfx_countdown_beep, False, -18.0),
    ("go", sfx_go, False, -18.0),
    ("lap", sfx_lap, False, -18.0),
    ("final_lap", sfx_final_lap, False, -18.0),
    ("finish_jingle", sfx_finish_jingle, False, -18.0),
    ("wall_bump", sfx_wall_bump, False, -18.0),
    ("car_bump", sfx_car_bump, False, -18.0),
    ("reset_poof", sfx_reset_poof, False, -18.0),
    ("boost", sfx_boost, False, -18.0),
    ("star", sfx_star, False, -18.0),
    ("bonus_star", sfx_bonus_star, False, -18.0),
    ("splash", sfx_splash, False, -18.0),
    ("boing", sfx_boing, False, -18.0),
    ("whoosh", sfx_whoosh, False, -18.0),
    ("land", sfx_land, False, -18.0),
    ("ui_move", sfx_ui_move, False, -22.0),
    ("ui_select", sfx_ui_select, False, -18.0),
    ("ui_back", sfx_ui_back, False, -18.0),
    ("ui_join", sfx_ui_join, False, -18.0),
    ("ui_toggle", sfx_ui_toggle, False, -22.0),
    ("slider_tick", sfx_slider_tick, False, -26.0),
    ("wrong_way", sfx_wrong_way, False, -18.0),
    ("pause", sfx_pause, False, -18.0),
    ("unpause", sfx_unpause, False, -18.0),
    ("big_engine_loop", sfx_big_engine_loop, True, -19.0),
    ("jet_loop", sfx_jet_loop, True, -20.0),
    ("boost_truck", sfx_boost_truck, False, -18.0),
    ("boost_flyer", sfx_boost_flyer, False, -18.0),
    ("boost_jet", sfx_boost_jet, False, -18.0),
    ("land_truck", sfx_land_truck, False, -18.0),
    ("land_flyer", sfx_land_flyer, False, -18.0),
    ("land_jet", sfx_land_jet, False, -18.0),
    ("life_plane", sfx_life_plane, False, -20.0),
    ("life_splash", sfx_life_splash, False, -20.0),
    ("life_gull", sfx_life_gull, False, -20.0),
    ("crush", sfx_crush, False, -18.0),
    ("air_horn", sfx_air_horn, False, -18.0),
    ("cheer", sfx_cheer, False, -18.0),
]
QUIET = {"ui_move", "ui_toggle", "slider_tick"}  # ticks: allowed below the common target


# ---------------------------------------------------------------- music

CHORDS = {
    "C": (0, "M"), "D": (2, "M"), "E": (4, "M"), "F": (5, "M"), "G": (7, "M"),
    "Am": (9, "m"), "Em": (4, "m"), "Dm": (2, "m"),
}
BASS_OCT = {"C": 36, "D": 38, "E": 40, "F": 41, "G": 43, "Am": 45, "Em": 40, "Dm": 38}


def triad(name, base=60, in_key_g=False):
    pc, q = CHORDS[name]
    iv = (0, 4, 7) if q == "M" else (0, 3, 7)
    return [base + pc + i for i in iv]


class Song:
    def __init__(self, bpm, bars, sr=MUS_SR):
        self.sr = sr
        self.bars = bars
        self.n = int(round(bars * 4 * 60.0 / bpm * sr))
        self.spe = self.n / (bars * 8.0)  # samples per eighth note
        self.buf = np.zeros(self.n)

    def at(self, eighth):
        return int(round(eighth * self.spe))

    def secs(self, eighths):
        return eighths * self.spe / self.sr

    def note(self, eighth, midi, len8, harm, gain=1.0, a=0.006, r=0.12, decay=None, gate=0.92):
        sig = tone(self.sr, mtof(midi), self.secs(len8) * gate, harm, a=a, r=r, decay=decay)
        put_wrap(self.buf, self.at(eighth), sig, gain)

    def melody(self, bars_str, harm, gain, octave_shift=0, **kw):
        for b, line in enumerate(bars_str):
            toks = line.split()
            i = 0
            while i < len(toks):
                if toks[i] in ("-", "."):
                    i += 1
                    continue
                j = i + 1
                while j < len(toks) and toks[j] == ".":
                    j += 1
                self.note(b * 8 + i, name_to_midi(toks[i]) + octave_shift, j - i, harm, gain, **kw)
                i = j

    def hit(self, eighth, sig, gain=1.0):
        put_wrap(self.buf, self.at(eighth), sig, gain)


def drum_kit(sr):
    r = rng(101)
    t = np.arange(int(0.3 * sr)) / sr
    kick = np.sin(np.cumsum(TAU * (45 + 90 * np.exp(-t / 0.025)) / sr)) * np.exp(-t / 0.09) * np.minimum(1, t / 0.002)
    n = int(0.2 * sr)
    tt = np.arange(n) / sr
    sn = fft_filter(r.standard_normal(n), sr, lo=1200, hi=5000, order=2)
    sn = sn / np.max(np.abs(sn)) * np.exp(-tt / 0.07)
    sn = 0.6 * sn + 0.5 * np.sin(TAU * 190 * tt) * np.exp(-tt / 0.045)
    nh = int(0.1 * sr)
    th = np.arange(nh) / sr
    h = fft_filter(r.standard_normal(nh), sr, lo=5500, hi=10500, order=2)
    h = h / np.max(np.abs(h))
    hat = h * np.exp(-th / 0.018) * np.minimum(1, th / 0.001)
    ohat = h * np.exp(-th / 0.05) * np.minimum(1, th / 0.001)
    return {"kick": kick, "snare": fades(sn, sr, 2), "hat": hat, "ohat": ohat}


KEYMAP_RACE = ["C", "G", "Am", "F", "C", "G", "F", "G", "C", "G", "Am", "F", "F", "C", "F", "G"]

RACE_LEAD = [
    "E5 . G5 . C6 . G5 E5", "D5 . G5 . B5 . G5 D5", "E5 . A5 . C6 . A5 E5", "F5 . A5 . C6 . A5 G5",
    "G5 . E5 G5 C6 . D6 C6", "B5 . G5 B5 D6 . B5 G5", "A5 . F5 A5 C6 . A5 F5", "G5 . A5 B5 D6 . . .",
    "E5 . G5 . C6 . G5 E5", "D5 . G5 . B5 . G5 D5", "E5 . A5 . C6 . A5 E5", "F5 A5 C6 A5 G5 . E5 .",
    "A5 . C6 . A5 . F5 .", "G5 . E5 . G5 . C6 .", "A5 . C6 A5 F5 . A5 .", "B5 . D6 . B5 G5 D5 .",
]


def bass_pattern(song, bar, chord, harm, gain, style):
    root = BASS_OCT[chord]
    pat = ((0, root, 1), (2, root, 1), (3, root + 12, 1), (4, root, 1), (6, root, 1), (7, root + 7, 1)) if style == "bounce" \
        else ((0, root, 2), (2, root, 2), (4, root + 7, 2), (6, root, 2))
    for e, m, ln in pat:
        song.note(bar * 8 + e, m, ln, harm, gain, a=0.008, r=0.06, gate=0.8)


def make_race(layer):
    s = Song(140, 16)
    kit = drum_kit(s.sr)
    if not layer:
        s.melody(RACE_LEAD, SQ, 0.30, a=0.008, r=0.08)
        s.melody(RACE_LEAD, TRI, 0.18, octave_shift=-12, a=0.008, r=0.08)
        for b, c in enumerate(KEYMAP_RACE):
            bass_pattern(s, b, c, TRI + [(2, 0.4)], 0.55, "bounce")
            for e in (0, 4):
                s.hit(b * 8 + e, kit["kick"], 0.9)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.45)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.10 if e % 2 else 0.14)
            if b % 8 == 7:
                for e in (6.5, 7, 7.5):
                    s.hit(b * 8 + e, kit["snare"], 0.3)
    else:
        for b, c in enumerate(KEYMAP_RACE):
            tr = triad(c, 60)
            # counter-melody: gentle quarter-note line in the chord tones
            line = [tr[1], tr[2], tr[0] + 12, tr[2]] if b % 2 == 0 else [tr[2], tr[1], tr[0] + 12, tr[1]]
            if b % 8 == 7:
                line = [tr[2], tr[1], tr[0] + 12, tr[2] + 2]
            for q, m in enumerate(line):
                s.note(b * 8 + 2 * q, m, 2, TRI, 0.30, a=0.01, r=0.1, gate=0.85)
            # sparkly sixteenth-note arpeggio
            for k in range(16):
                m = [tr[0], tr[1], tr[2], tr[1]][k % 4] + 12
                s.note(b * 8 + k / 2, m, 0.5, SOFT, 0.13, a=0.004, r=0.04, decay=0.08, gate=0.9)
            # sixteenth hats and open hats on the off-beats
            for k in range(16):
                s.hit(b * 8 + k / 2, kit["hat"], 0.10 if k % 2 else 0.13)
            for e in (1, 3, 5, 7):
                s.hit(b * 8 + e, kit["ohat"], 0.10)
    return s.buf


MENU_CHORDS = ["G", "Em", "C", "D", "G", "Em", "C", "D", "C", "G", "Am", "D", "G", "Em", "C", "D"]
MENU_LEAD = [
    "D5 . . . B4 . D5 .", "E5 . . . G5 . E5 .", "G5 . E5 . C5 . E5 .", "D5 . . . F#5 . A5 .",
    "B5 . . . A5 . G5 .", "G5 . E5 . G5 . B5 .", "C6 . . . B5 . G5 .", "A5 . F#5 . D5 . . .",
    "E5 . G5 . C6 . G5 .", "B5 . D6 . B5 . G5 .", "A5 . E5 . C6 . A5 .", "F#5 . A5 . D6 . A5 .",
    "D5 . G5 . B5 . G5 .", "E5 . G5 . B5 . G5 E5", "E5 . G5 . C6 . B5 A5", "A5 . F#5 . A5 . D5 .",
]
G_ROOTS = {"G": 43, "Em": 40, "C": 36, "D": 38, "Am": 45}
G_TRIADS = {"G": (67, 71, 74), "Em": (64, 67, 71), "C": (60, 64, 67), "D": (62, 66, 69), "Am": (57, 60, 64)}


def make_menu():
    s = Song(100, 16)
    kit = drum_kit(s.sr)
    s.melody(MENU_LEAD, TRI, 0.45, a=0.02, r=0.25)
    s.melody(MENU_LEAD, SINE, 0.20, octave_shift=-12, a=0.02, r=0.25)
    for b, c in enumerate(MENU_CHORDS):
        root = G_ROOTS[c]
        s.note(b * 8, root, 3, SOFT, 0.6, a=0.015, r=0.2, gate=0.9)
        s.note(b * 8 + 4, root + 7, 3, SOFT, 0.5, a=0.015, r=0.2, gate=0.9)
        tr = G_TRIADS[c]
        for k in range(8):  # soft pluck comping
            s.note(b * 8 + k, tr[[0, 1, 2, 1][k % 4]], 1, SOFT, 0.13, a=0.006, r=0.1, decay=0.25, gate=0.9)
        s.hit(b * 8, kit["kick"], 0.55)
        s.hit(b * 8 + 4, kit["kick"], 0.4)
        for e in (1, 3, 5, 7):
            s.hit(b * 8 + e, kit["hat"], 0.10)
        s.hit(b * 8 + 6, kit["snare"], 0.14)
    return s.buf


RES_CHORDS = ["C", "F", "C", "G", "C", "F", "G", "C"]
RES_LEAD = [
    "C5 E5 G5 . C6 . G5 .", "A5 . C6 . A5 . F5 .", "G5 . E5 G5 C6 . E6 .", "D6 . B5 . G5 . D5 .",
    "E5 G5 C6 . E6 . C6 .", "C6 . A5 . F5 A5 C6 .", "B5 . D6 . G5 B5 D6 .", "C6 . G5 . E5 . C5 .",
]


def make_results():
    s = Song(120, 8)
    kit = drum_kit(s.sr)
    for b, line in enumerate(RES_LEAD):
        toks = line.split()
        i = 0
        while i < len(toks):
            if toks[i] in (".", "-"):
                i += 1
                continue
            j = i + 1
            while j < len(toks) and toks[j] == ".":
                j += 1
            m = name_to_midi(toks[i])
            put_wrap(s.buf, s.at(b * 8 + i), bell(s.sr, mtof(m), s.secs(j - i) + 0.6, decay=0.35), 0.35)
            put_wrap(s.buf, s.at(b * 8 + i), tone(s.sr, mtof(m), s.secs(j - i) * 0.9, SQ, a=0.008, r=0.1), 0.17)
            i = j
    for b, c in enumerate(RES_CHORDS):
        tr = triad(c, 60)
        root = BASS_OCT[c]
        for e, m in ((0, root), (2, root), (4, root + 7), (6, root + 12)):
            s.note(b * 8 + e, m, 2, TRI + [(2, 0.4)], 0.55, a=0.008, r=0.06, gate=0.8)
        for e in (0, 4):
            s.hit(b * 8 + e, kit["kick"], 0.9)
        for e in (2, 6):
            s.hit(b * 8 + e, kit["snare"], 0.4)
        for e in range(8):
            s.hit(b * 8 + e, kit["hat"], 0.09 if e % 2 else 0.12)
        # bell sparkle on the off-beats
        for e, m in ((1, tr[2] + 12), (3, tr[1] + 12), (5, tr[2] + 12), (7, tr[0] + 24)):
            put_wrap(s.buf, s.at(b * 8 + e), bell(s.sr, mtof(m), 0.4, decay=0.15), 0.07)
    return s.buf


# Beach world (content plan Part B): a sunny steel-pan tune over a bouncing
# bass and shakers. Its layer adds a marimba counter-line and congas.
BEACH_CHORDS = ["C", "F", "G", "C", "Am", "F", "G", "G", "C", "F", "G", "Em", "Am", "F", "G", "C"]
BEACH_LEAD = [
    "E5 . G5 . C6 . G5 .", "A5 . . F5 A5 . C6 .", "B5 . D6 . B5 . G5 .", "C6 . . . G5 . E5 .",
    "E5 . A5 . C6 . A5 .", "F5 . A5 . C6 . D6 .", "B5 . G5 . D5 . G5 .", "B5 . . . D6 . . .",
    "G5 . C6 . E6 . C6 .", "F5 A5 C6 . A5 . F5 .", "G5 B5 D6 . B5 . G5 .", "E5 . G5 . B5 . G5 .",
    "A5 . C6 . E6 . C6 .", "F5 . A5 . C6 . A5 .", "D6 . B5 . G5 . B5 .", "C6 . . . . . . .",
]


def make_beach(layer):
    s = Song(116, 16)
    kit = drum_kit(s.sr)
    if not layer:
        for b, line in enumerate(BEACH_LEAD):
            toks = line.split()
            i = 0
            while i < len(toks):
                if toks[i] in (".", "-"):
                    i += 1
                    continue
                j = i + 1
                while j < len(toks) and toks[j] == ".":
                    j += 1
                m = name_to_midi(toks[i])
                # Steel pan: a bright bell plus a soft sine body.
                put_wrap(s.buf, s.at(b * 8 + i), bell(s.sr, mtof(m), s.secs(j - i) + 0.4, decay=0.28, bright=1.3), 0.42)
                put_wrap(s.buf, s.at(b * 8 + i), tone(s.sr, mtof(m), s.secs(j - i) * 0.8, SOFT, a=0.006, r=0.1), 0.12)
                i = j
        for b, c in enumerate(BEACH_CHORDS):
            root = BASS_OCT[c]
            for e, m, ln in ((0, root, 1.5), (3, root + 7, 1), (4, root + 12, 1.5), (7, root + 7, 1)):
                s.note(b * 8 + e, m, ln, TRI + [(2, 0.35)], 0.55, a=0.008, r=0.06, gate=0.8)
            tr = triad(c, 60)
            for e in (2, 6):  # off-beat chord skank
                for m in tr:
                    s.note(b * 8 + e, m, 1, SOFT, 0.07, a=0.004, r=0.05, decay=0.12, gate=0.7)
            s.hit(b * 8, kit["kick"], 0.75)
            s.hit(b * 8 + 4, kit["kick"], 0.55)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.08 if e % 2 else 0.11)
            s.hit(b * 8 + 6, kit["snare"], 0.22)
    else:
        for b, c in enumerate(BEACH_CHORDS):
            tr = triad(c, 72)
            for k in range(8):  # marimba counter-line in eighths
                m = [tr[0], tr[2], tr[1], tr[2]][k % 4]
                put_wrap(s.buf, s.at(b * 8 + k), bell(s.sr, mtof(m), 0.35, decay=0.09, bright=0.4), 0.16)
            for e, f in ((1, 240.0), (3, 180.0), (5, 240.0), (6.5, 180.0), (7, 180.0)):  # congas
                t = np.arange(int(0.18 * s.sr)) / s.sr
                conga = np.sin(TAU * f * t * (1 + 0.15 * np.exp(-t / 0.02))) * np.exp(-t / 0.07)
                put_wrap(s.buf, s.at(b * 8 + e), conga, 0.22)
            for k in range(16):
                s.hit(b * 8 + k / 2, kit["hat"], 0.07 if k % 2 else 0.09)
    return s.buf


# Paris (content plan Part C): a bouncy café musette, a reedy two-voice
# "accordion" lead over an oom-pah bass. Its layer adds a pizzicato
# counter-line and a tambourine.
PARIS_CHORDS = ["Am", "Dm", "G", "C", "F", "Dm", "E", "E", "Am", "Dm", "G", "C", "F", "Dm", "E", "Am"]
PARIS_LEAD = [
    "E5 . A5 . C6 B5 A5 .", "F5 . A5 . D6 C6 A5 .", "G5 . B5 . D6 C6 B5 .", "C6 . . . E5 . G5 .",
    "A5 . C6 . F6 E6 C6 .", "D6 . C6 . A5 . F5 .", "G#5 . B5 . E6 D6 B5 .", "E5 . . . G#5 . B5 .",
    "C6 . B5 . A5 . E5 .", "D6 . C6 . A5 . F5 .", "D6 . B5 . G5 . D5 .", "E5 . G5 . C6 . E6 .",
    "F6 . E6 . C6 . A5 .", "F6 . D6 . A5 . F5 .", "E6 . D6 . B5 . G#5 .", "A5 . . . . . . .",
]
PARIS_TRIADS = {"Am": (57, 60, 64), "Dm": (62, 65, 69), "G": (55, 59, 62), "C": (60, 64, 67), "F": (60, 65, 69), "E": (56, 59, 64)}
PARIS_ROOTS = {"Am": 45, "Dm": 38, "G": 43, "C": 36, "F": 41, "E": 40}
REED = [(1, 1.0), (2, 0.45), (3, 0.32), (4, 0.18), (5, 0.12), (6, 0.06)]


def make_paris(layer):
    s = Song(128, 16)
    kit = drum_kit(s.sr)
    if not layer:
        s.melody(PARIS_LEAD, REED, 0.22, a=0.02, r=0.08)
        # The second reed, a hair sharp, gives the accordion's shimmer.
        for b, line in enumerate(PARIS_LEAD):
            toks = line.split()
            i = 0
            while i < len(toks):
                if toks[i] in (".", "-"):
                    i += 1
                    continue
                j = i + 1
                while j < len(toks) and toks[j] == ".":
                    j += 1
                m = name_to_midi(toks[i])
                put_wrap(s.buf, s.at(b * 8 + i), tone(s.sr, mtof(m) * 1.006, s.secs(j - i) * 0.92, REED, a=0.02, r=0.08), 0.16)
                i = j
        for b, c in enumerate(PARIS_CHORDS):
            root = PARIS_ROOTS[c]
            tr = PARIS_TRIADS[c]
            for e, m in ((0, root), (4, root + 7)):
                s.note(b * 8 + e, m, 1.5, TRI + [(2, 0.3)], 0.6, a=0.008, r=0.06, gate=0.8)
            for e in (2, 6):
                for m in tr:
                    s.note(b * 8 + e, m, 1, REED, 0.06, a=0.01, r=0.05, gate=0.6)
            s.hit(b * 8, kit["kick"], 0.6)
            s.hit(b * 8 + 4, kit["kick"], 0.45)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.18)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.06 if e % 2 else 0.08)
    else:
        for b, c in enumerate(PARIS_CHORDS):
            tr = PARIS_TRIADS[c]
            for k in range(8):  # pizzicato line
                m = [tr[0], tr[1], tr[2], tr[1]][k % 4] + 12
                s.note(b * 8 + k, m, 0.5, SOFT, 0.17, a=0.003, r=0.04, decay=0.07, gate=0.8)
            for e in (1, 3, 5, 7):  # tambourine jingles
                t = np.arange(int(0.12 * s.sr)) / s.sr
                jingle = fft_filter(rng(300 + e).standard_normal(len(t)), s.sr, lo=6000, hi=11000, order=2)
                jingle = jingle / np.max(np.abs(jingle)) * np.exp(-t / 0.04)
                put_wrap(s.buf, s.at(b * 8 + e), jingle, 0.09)
    return s.buf


def lead_notes(lines):
    """(eighth, midi, length in eighths) for each note of a lead written as
    one string per bar, '.' holding the previous note and '-' a rest."""
    for b, line in enumerate(lines):
        toks = line.split()
        i = 0
        while i < len(toks):
            if toks[i] in (".", "-"):
                i += 1
                continue
            j = i + 1
            while j < len(toks) and toks[j] == ".":
                j += 1
            yield b * 8 + i, name_to_midi(toks[i]), j - i
            i = j


def drum_hit(sr, f, dur, decay, bend=0.15):
    """A tuned drum (log drum, tom, conga): a sine that drops in pitch."""
    t = np.arange(int(dur * sr)) / sr
    return np.sin(TAU * f * t * (1 + bend * np.exp(-t / 0.02))) * np.exp(-t / decay) * np.minimum(1, t / 0.001)


def jingle(sr, seed, dur, decay, lo=6000, hi=11000):
    """A shaker, tambourine or sleigh-bell hit: filtered noise with a tail."""
    t = np.arange(int(dur * sr)) / sr
    x = fft_filter(rng(seed).standard_normal(len(t)), sr, lo=lo, hi=hi, order=2)
    return x / np.max(np.abs(x)) * np.exp(-t / decay) * np.minimum(1, t / 0.002)


# Jungle (content plan Part B): a marimba tune over log drums and shakers.
# Its layer adds a kalimba arpeggio and a tom groove.
JUNGLE_CHORDS = ["Am", "G", "F", "G", "Am", "G", "F", "E", "Am", "Dm", "G", "C", "F", "G", "E", "Am"]
JUNGLE_LEAD = [
    "A5 . C6 A5 E5 . A5 .", "G5 . B5 G5 D5 . G5 .", "F5 . A5 C6 A5 . F5 .", "G5 . B5 . D6 . B5 .",
    "C6 . A5 C6 E6 . C6 .", "B5 . G5 B5 D6 . B5 .", "A5 . F5 A5 C6 . D6 .", "B5 . G#5 . E5 . . .",
    "E6 . C6 . A5 . C6 .", "D6 . A5 . F5 . A5 .", "D6 . B5 . G5 . B5 .", "C6 . G5 . E5 . G5 .",
    "A5 . C6 . F6 . C6 .", "B5 . D6 . G6 . D6 .", "G#5 . B5 . E6 . D6 .", "C6 . . . A5 . . .",
]
MINOR_TRIADS = {"Am": (57, 60, 64), "Dm": (62, 65, 69), "G": (55, 59, 62), "C": (60, 64, 67),
                "F": (60, 65, 69), "E": (56, 59, 64), "Em": (59, 64, 67), "D": (62, 66, 69)}
MINOR_ROOTS = {"Am": 45, "Dm": 38, "G": 43, "C": 36, "F": 41, "E": 40, "Em": 40, "D": 38}


def make_jungle(layer):
    s = Song(124, 16)
    kit = drum_kit(s.sr)
    if not layer:
        for e8, m, ln in lead_notes(JUNGLE_LEAD):
            # Marimba: a soft bell with a quick decay and a woody body.
            put_wrap(s.buf, s.at(e8), bell(s.sr, mtof(m), s.secs(ln) + 0.3, decay=0.16, bright=0.5), 0.5)
            put_wrap(s.buf, s.at(e8), tone(s.sr, mtof(m) / 2, s.secs(ln) * 0.6, SOFT, a=0.004, r=0.08, decay=0.12), 0.12)
        for b, c in enumerate(JUNGLE_CHORDS):
            root = MINOR_ROOTS[c]
            for e, f, g in ((0.5, mtof(root), 0.4), (3, mtof(root), 0.3), (5, mtof(root + 7), 0.28)):  # log drums
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f * 2, 0.35, 0.12, 0.1), g)
            s.hit(b * 8, kit["kick"], 0.45)
            s.hit(b * 8 + 4, kit["kick"], 0.35)
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 700 + e, 0.09, 0.025, 4000, 9000), 0.07 if e % 2 else 0.1)
    else:
        for b, c in enumerate(JUNGLE_CHORDS):
            tr = MINOR_TRIADS[c]
            for k in range(16):  # kalimba arpeggio in sixteenths
                m = [tr[0], tr[1], tr[2], tr[1] + 12][k % 4] + 12
                put_wrap(s.buf, s.at(b * 8 + k / 2), bell(s.sr, mtof(m), 0.3, decay=0.08, bright=0.25), 0.1)
            for e, f in ((1, 200.0), (2.5, 150.0), (3.5, 150.0), (6, 200.0), (7, 120.0)):  # toms
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.22, 0.08), 0.2)
    return s.buf


# Space (content plan Part B): a floaty synth arpeggio over soft pads and a
# slow pulse. Its layer adds a high twinkle line and a gentle hat groove.
SPACE_CHORDS = ["C", "Am", "F", "G", "C", "Am", "F", "G", "Am", "F", "C", "G", "Am", "F", "G", "C"]
SPACE_LEAD = [
    "G5 . . . E5 . C6 .", "A5 . . . E5 . C6 .", "A5 . . . C6 . F6 .", "D6 . . . B5 . G5 .",
    "E6 . . . C6 . G5 .", "E6 . . . C6 . A5 .", "F6 . . . C6 . A5 .", "G5 . . . . . . .",
    "C6 . . . A5 . E6 .", "C6 . . . A5 . F5 .", "E5 . G5 . C6 . E6 .", "D6 . . . B5 . . .",
    "C6 . E6 . A6 . E6 .", "C6 . A5 . F5 . A5 .", "B5 . D6 . G6 . D6 .", "C6 . . . . . . .",
]


def make_space(layer):
    s = Song(112, 16)
    kit = drum_kit(s.sr)
    if not layer:
        for e8, m, ln in lead_notes(SPACE_LEAD):
            # A glassy lead: sine with a soft fifth above, slow in and out.
            put_wrap(s.buf, s.at(e8), tone(s.sr, mtof(m), s.secs(ln) * 0.95, SOFT, a=0.03, r=0.3), 0.3)
            put_wrap(s.buf, s.at(e8), bell(s.sr, mtof(m) * 2, 0.6, decay=0.2, bright=0.3), 0.08)
        for b, c in enumerate(SPACE_CHORDS):
            tr = triad(c, 60)
            for m in tr:  # a pad held across the bar
                s.note(b * 8, m - 12, 8, SINE, 0.09, a=0.4, r=0.6, gate=0.95)
            for k in range(8):  # pulsing arpeggio
                m = [tr[0], tr[1], tr[2], tr[1]][k % 4]
                s.note(b * 8 + k, m, 1, TRI, 0.1, a=0.005, r=0.08, decay=0.18, gate=0.8)
            root = BASS_OCT[c]
            for e in (0, 3, 4, 7):
                s.note(b * 8 + e, root, 1, TRI, 0.45, a=0.01, r=0.08, gate=0.7)
            s.hit(b * 8, kit["kick"], 0.55)
            s.hit(b * 8 + 4, kit["kick"], 0.4)
            s.hit(b * 8 + 6, kit["snare"], 0.12)
    else:
        for b, c in enumerate(SPACE_CHORDS):
            tr = triad(c, 84)
            for k, e in enumerate((0, 1.5, 3, 4.5, 6)):  # twinkles
                put_wrap(s.buf, s.at(b * 8 + e), bell(s.sr, mtof(tr[k % 3]), 0.5, decay=0.12, bright=0.2), 0.12)
            for k in range(16):
                s.hit(b * 8 + k / 2, kit["hat"], 0.06 if k % 2 else 0.09)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["ohat"], 0.08)
    return s.buf


# Arctic (content plan Part B): a music-box tune with sleigh bells over a
# plucked bass. Its layer adds a celesta counter-line and a skating snare.
ARCTIC_CHORDS = ["G", "Em", "C", "D", "G", "Em", "Am", "D", "C", "D", "G", "Em", "C", "D", "G", "G"]
ARCTIC_LEAD = [
    "B5 . D6 . G6 . D6 .", "B5 . G5 . E5 . G5 .", "C6 . E6 . G6 . E6 .", "D6 . F#6 . A6 . F#6 .",
    "G6 . . . D6 . B5 .", "E6 . . . B5 . G5 .", "A5 . C6 . E6 . C6 .", "D6 . . . . . . .",
    "E6 . D6 . C6 . G5 .", "F#6 . E6 . D6 . A5 .", "G6 . D6 . B5 . D6 .", "E6 . B5 . G5 . B5 .",
    "C6 . E6 . G6 . E6 .", "D6 . F#6 . A6 . F#6 .", "G6 . . . D6 . B5 .", "G5 . . . . . . .",
]


def make_arctic(layer):
    s = Song(120, 16)
    kit = drum_kit(s.sr)
    if not layer:
        for e8, m, ln in lead_notes(ARCTIC_LEAD):
            put_wrap(s.buf, s.at(e8), bell(s.sr, mtof(m), s.secs(ln) + 0.6, decay=0.3, bright=0.8), 0.32)
        for b, c in enumerate(ARCTIC_CHORDS):
            root = G_ROOTS[c]
            for e, m in ((0, root), (3, root + 7), (4, root + 12), (6, root + 7)):  # plucked bass
                s.note(b * 8 + e, m, 1.5, SOFT, 0.55, a=0.004, r=0.1, decay=0.3, gate=0.9)
            tr = G_TRIADS[c]
            for e in (2, 6):
                for m in tr:
                    s.note(b * 8 + e, m - 12, 1, SOFT, 0.06, a=0.006, r=0.06, decay=0.2, gate=0.7)
            s.hit(b * 8, kit["kick"], 0.5)
            s.hit(b * 8 + 4, kit["kick"], 0.4)
            for e in range(8):  # sleigh bells
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 800 + e % 3, 0.18, 0.06, 5000, 12000), 0.08 if e % 2 else 0.11)
    else:
        for b, c in enumerate(ARCTIC_CHORDS):
            tr = G_TRIADS[c]
            for k in range(8):  # celesta counter-line
                m = [tr[2], tr[1], tr[0], tr[1]][k % 4] + 12
                put_wrap(s.buf, s.at(b * 8 + k + 0.5), bell(s.sr, mtof(m), 0.3, decay=0.1, bright=1.2), 0.06)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.2)
            for e in (3.5, 7.5):
                s.hit(b * 8 + e, kit["snare"], 0.08)
    return s.buf


# London (content plan Part C): a jaunty brass-band march over oom-pah tuba
# and a snare. Its layer adds a chime counter-line and snare rolls.
LONDON_CHORDS = ["G", "C", "G", "D", "G", "C", "D", "G", "Em", "C", "G", "D", "C", "G", "D", "G"]
LONDON_LEAD = [
    "D5 . G5 . B5 . G5 .", "E5 . G5 . C6 . G5 .", "B5 . A5 . G5 . D5 .", "A5 . . . F#5 . D5 .",
    "D5 . G5 . B5 . D6 .", "E6 . C6 . G5 . E5 .", "D5 . F#5 . A5 . C6 .", "B5 . . . G5 . . .",
    "B5 . E6 . B5 . G5 .", "C6 . E6 . G5 . E5 .", "D5 . G5 . B5 . G5 .", "A5 . F#5 . D5 . A5 .",
    "C6 . E6 . C6 . G5 .", "B5 . D6 . B5 . G5 .", "A5 . C6 . F#5 . A5 .", "G5 . . . . . . .",
]
BRASS = [(1, 1.0), (2, 0.6), (3, 0.42), (4, 0.25), (5, 0.15), (6, 0.08)]


def make_london(layer):
    s = Song(132, 16)
    kit = drum_kit(s.sr)
    if not layer:
        s.melody(LONDON_LEAD, BRASS, 0.24, a=0.03, r=0.08)
        s.melody(LONDON_LEAD, BRASS, 0.12, octave_shift=-12, a=0.03, r=0.08)
        for b, c in enumerate(LONDON_CHORDS):
            root = G_ROOTS[c]
            for e, m in ((0, root), (4, root + 7)):  # tuba
                s.note(b * 8 + e, m - 12 if m >= 43 else m, 1.5, BRASS, 0.5, a=0.02, r=0.06, gate=0.8)
            tr = G_TRIADS[c]
            for e in (2, 6):
                for m in tr:
                    s.note(b * 8 + e, m - 12, 1, BRASS, 0.05, a=0.015, r=0.05, gate=0.6)
            s.hit(b * 8, kit["kick"], 0.6)
            s.hit(b * 8 + 4, kit["kick"], 0.45)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.3)
            s.hit(b * 8 + 7, kit["snare"], 0.12)
    else:
        for b, c in enumerate(LONDON_CHORDS):
            tr = G_TRIADS[c]
            for e, k in ((0, 2), (2, 1), (4, 0), (6, 1)):  # chimes
                put_wrap(s.buf, s.at(b * 8 + e), bell(s.sr, mtof(tr[k] + 12), 0.8, decay=0.3, bright=0.7), 0.1)
            for k in range(8):  # a snare roll into each half bar
                s.hit(b * 8 + 3 + k / 4, kit["snare"], 0.04 + 0.01 * k)
                s.hit(b * 8 + 7 + k / 8, kit["snare"], 0.03 + 0.005 * k)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.06)
    return s.buf


# New York (content plan Part C): a swinging big-band tune, a muted-horn lead
# over a walking bass and piano stabs. Its layer adds a sax counter-line and a
# ride cymbal.
NY_CHORDS = ["C", "Am", "Dm", "G", "C", "Am", "Dm", "G", "F", "F", "C", "Am", "Dm", "G", "C", "G"]
NY_LEAD = [
    "E5 . G5 . A5 . G5 E5", "C6 . A5 . E5 . C5 .", "D5 . F5 . A5 . C6 .", "B5 . . . G5 . D5 .",
    "E5 . G5 . A5 . G5 E5", "C6 . A5 . E6 . C6 .", "D6 . C6 . A5 . F5 .", "G5 . . . . . . .",
    "A5 . C6 . F6 . C6 .", "A5 . F5 . C5 . F5 .", "G5 . C6 . E6 . C6 .", "A5 . E5 . C6 . A5 .",
    "F5 . A5 . D6 . A5 .", "G5 . B5 . D6 . F6 .", "E6 . . . C6 . G5 .", "D6 . B5 . G5 . . .",
]
HORN = [(1, 1.0), (2, 0.35), (3, 0.3), (4, 0.12), (5, 0.08)]


def make_new_york(layer):
    s = Song(136, 16)
    kit = drum_kit(s.sr)
    swing = 0.33  # each off-beat eighth lands a third of an eighth late
    if not layer:
        for e8, m, ln in lead_notes(NY_LEAD):
            e = e8 + (swing if e8 % 1 == 0 and int(e8) % 2 else 0)
            put_wrap(s.buf, s.at(e), tone(s.sr, mtof(m), s.secs(ln) * 0.85, HORN, a=0.02, r=0.07), 0.3)
        for b, c in enumerate(NY_CHORDS):
            root = MINOR_ROOTS[c]
            tr = MINOR_TRIADS[c]
            walk = (root, root + 4 if c in ("C", "F", "G") else root + 3, root + 7, root + 9 if b % 2 else root + 5)
            for q, m in enumerate(walk):  # walking bass in quarters
                s.note(b * 8 + 2 * q, m, 2, SOFT, 0.6, a=0.006, r=0.06, decay=0.4, gate=0.85)
            for e in (1 + swing, 5 + swing):  # piano stabs on the swung off-beats
                for m in tr:
                    s.note(b * 8 + e, m, 0.8, SOFT, 0.08, a=0.004, r=0.08, decay=0.2, gate=0.8)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.16)
            s.hit(b * 8, kit["kick"], 0.45)
            for e in (0, 2, 3 + swing, 4, 6, 7 + swing):
                s.hit(b * 8 + e, kit["hat"], 0.08)
    else:
        for b, c in enumerate(NY_CHORDS):
            tr = MINOR_TRIADS[c]
            for e, k in ((0, 2), (3 + swing, 1), (4, 0), (6, 1)):  # sax counter-line
                s.note(b * 8 + e, tr[k] + 12, 1.5, REED, 0.12, a=0.03, r=0.08, gate=0.8)
            for e in (0, 2, 3 + swing, 4, 6, 7 + swing):  # ride
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 900 + int(e), 0.4, 0.15, 3500, 9000), 0.06)
    return s.buf


# --- Phase 3 worlds and cities (content plan Part E) -------------------------
# Each theme is a lead over a groove; its final-lap layer adds a counter-line
# and busier percussion, like the themes above. All tunes are original.

def _lead(s, lines, voice, gain, shift=0):
    for e8, m, ln in lead_notes(lines):
        voice(s, e8, m + shift, ln, gain)


def _v_bell(s, e8, m, ln, g):
    put_wrap(s.buf, s.at(e8), bell(s.sr, mtof(m), s.secs(ln) + 0.4, decay=0.25, bright=0.6), g)


def _v_tone(harm, a=0.01, r=0.1):
    def v(s, e8, m, ln, g):
        put_wrap(s.buf, s.at(e8), tone(s.sr, mtof(m), s.secs(ln) * 0.9, harm, a=a, r=r), g)
    return v


def _v_pluck(s, e8, m, ln, g):
    put_wrap(s.buf, s.at(e8), tone(s.sr, mtof(m), s.secs(ln) * 0.9, SOFT, a=0.003, r=0.08, decay=0.22), g)


def _layer_common(s, kit, chords, triads, voice, gain, hat=0.07, pattern=(2, 1, 0, 1)):
    for b, c in enumerate(chords):
        tr = triads[c]
        for q, k in enumerate(pattern):
            voice(s, b * 8 + 2 * q + 1, tr[k] + 12, 1, gain)
        for k in range(16):
            s.hit(b * 8 + k / 2, kit["hat"], hat if k % 2 else hat * 1.4)


# Desert Canyon: a twangy guitar lead with a clip-clop woodblock and a
# loping bass.
DESERT_CHORDS = ["Am", "Am", "G", "G", "F", "F", "E", "E", "Am", "Am", "G", "G", "F", "G", "E", "Am"]
DESERT_LEAD = [
    "A5 . . C6 E6 . D6 C6", "A5 . . . E5 . . .", "G5 . . B5 D6 . C6 B5", "G5 . . . D5 . . .",
    "F5 . A5 . C6 . A5 .", "F5 . . . C6 . A5 .", "E5 . G#5 . B5 . D6 .", "E6 . . . . . . .",
    "C6 . . E6 A6 . G6 E6", "A5 . . . C6 . . .", "B5 . . D6 G6 . F6 D6", "G5 . . . B5 . . .",
    "A5 . C6 . F6 . C6 .", "B5 . D6 . G6 . D6 .", "G#5 . B5 . E6 . D6 .", "A5 . . . . . . .",
]
TWANG = [(1, 1.0), (2, 0.5), (3, 0.35), (4, 0.2), (6, 0.1)]


def make_desert(layer):
    s = Song(118, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, DESERT_LEAD, _v_pluck, 0.42)
        _lead(s, DESERT_LEAD, _v_tone(TWANG, 0.004, 0.06), 0.1, -12)
        for b, c in enumerate(DESERT_CHORDS):
            root = MINOR_ROOTS[c]
            for e, m in ((0, root), (3, root + 7), (4, root), (6, root + 7)):
                s.note(b * 8 + e, m, 1.5, SOFT, 0.5, a=0.005, r=0.08, decay=0.3, gate=0.85)
            for e in (0, 1.5, 2, 4, 5.5, 6):  # clip-clop woodblocks
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, 900.0 if e % 2 else 700.0, 0.08, 0.025, 0.05), 0.16)
            s.hit(b * 8, kit["kick"], 0.5)
            s.hit(b * 8 + 4, kit["kick"], 0.4)
    else:
        _layer_common(s, kit, DESERT_CHORDS, MINOR_TRIADS, _v_tone(TWANG, 0.006, 0.08), 0.12)
        for b in range(16):
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.16)
    return s.buf


# Volcano: big island drums and a bright steel-drum lead.
VOLCANO_CHORDS = ["C", "F", "G", "C", "Am", "F", "G", "G", "C", "F", "G", "Am", "F", "G", "C", "C"]
VOLCANO_LEAD = [
    "G5 . E5 G5 C6 . G5 .", "A5 . F5 A5 C6 . A5 .", "B5 . G5 B5 D6 . B5 .", "C6 . . . G5 . . .",
    "E6 . C6 . A5 . C6 .", "F6 . C6 . A5 . F5 .", "D6 . B5 . G5 . B5 .", "D6 . . . . . . .",
    "E6 . D6 C6 G5 . C6 .", "F6 . E6 D6 A5 . C6 .", "G6 . F6 D6 B5 . D6 .", "E6 . C6 . A5 . . .",
    "F6 . E6 . C6 . A5 .", "G6 . F6 . D6 . B5 .", "C6 . E6 . G6 . E6 .", "C6 . . . . . . .",
]


def make_volcano(layer):
    s = Song(126, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, VOLCANO_LEAD, _v_bell, 0.42)
        for b, c in enumerate(VOLCANO_CHORDS):
            root = BASS_OCT[c]
            for e, m in ((0, root), (2.5, root), (4, root + 7), (6, root + 12)):
                s.note(b * 8 + e, m, 1.2, SOFT, 0.5, a=0.005, r=0.06, decay=0.25, gate=0.8)
            for e, f, g in ((0, 90.0, 0.55), (3, 120.0, 0.35), (4, 90.0, 0.45), (6.5, 150.0, 0.3)):  # big drums
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.45, 0.16, 0.2), g)
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 1300 + e, 0.09, 0.025, 4000, 9000), 0.06 if e % 2 else 0.09)
    else:
        _layer_common(s, kit, VOLCANO_CHORDS, G_TRIADS | {"C": (60, 64, 67), "F": (65, 69, 72), "Am": (57, 60, 64), "G": (55, 59, 62)}, _v_bell, 0.12)
        for b in range(16):
            for e, f in ((1, 200.0), (2.5, 160.0), (5, 200.0), (7, 130.0)):
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.22, 0.08), 0.18)
    return s.buf


# Candy Land: a bouncy toy-piano and glockenspiel tune over a skipping beat.
CANDY_CHORDS = ["C", "Am", "F", "G", "C", "Am", "F", "G", "F", "G", "C", "Am", "F", "G", "C", "C"]
CANDY_LEAD = [
    "E6 . G6 E6 C6 . E6 .", "A5 . C6 A5 E5 . A5 .", "F5 . A5 C6 F6 . C6 .", "G5 . B5 D6 G6 . . .",
    "E6 G6 E6 C6 G5 . C6 .", "A5 C6 A5 E5 C5 . E5 .", "F5 A5 C6 F6 A6 . F6 .", "G6 . F6 . D6 . B5 .",
    "A5 . C6 . F6 . E6 .", "D6 . B5 . G5 . B5 .", "C6 . E6 . G6 . E6 .", "A5 . C6 . E6 . C6 .",
    "F6 . E6 . C6 . A5 .", "G5 . A5 . B5 . D6 .", "C6 . G5 . E5 . G5 .", "C6 . . . . . . .",
]
C_TRIADS = {"C": (60, 64, 67), "Am": (57, 60, 64), "F": (60, 65, 69), "G": (59, 62, 67), "Dm": (62, 65, 69), "Em": (59, 64, 67), "E": (56, 59, 64)}


def make_candy(layer):
    s = Song(132, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, CANDY_LEAD, _v_tone(SOFT, 0.003, 0.08), 0.32)
        _lead(s, CANDY_LEAD, _v_bell, 0.1, 12)
        for b, c in enumerate(CANDY_CHORDS):
            root = BASS_OCT[c]
            for e, m in ((0, root), (1.5, root + 12), (3, root + 7), (4, root), (5.5, root + 12), (7, root + 7)):
                s.note(b * 8 + e, m, 1, TRI, 0.45, a=0.005, r=0.05, gate=0.7)
            s.hit(b * 8, kit["kick"], 0.55)
            s.hit(b * 8 + 3, kit["kick"], 0.35)
            s.hit(b * 8 + 4, kit["snare"], 0.3)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.08)
    else:
        _layer_common(s, kit, CANDY_CHORDS, C_TRIADS, _v_bell, 0.11, hat=0.06)
        for b in range(16):
            s.hit(b * 8 + 6, kit["snare"], 0.18)
            for e in (1, 5):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 1400 + e, 0.15, 0.05, 5000, 11000), 0.07)
    return s.buf


# Toy Room: a wind-up music box and a tin-toy march with a ticking clock.
TOY_CHORDS = ["F", "C", "G", "C", "F", "C", "G", "G", "Am", "F", "C", "G", "F", "G", "C", "C"]
TOY_LEAD = [
    "A5 . C6 . F6 . C6 .", "G5 . C6 . E6 . C6 .", "B5 . D6 . G6 . D6 .", "C6 . . . G5 . . .",
    "A5 C6 F6 C6 A5 . F5 .", "G5 C6 E6 C6 G5 . E5 .", "D6 . B5 . G5 . B5 .", "D6 . . . . . . .",
    "E6 . C6 . A5 . C6 .", "F6 . C6 . A5 . F5 .", "E6 . G6 . C6 . G5 .", "D6 . B5 . G5 . . .",
    "C6 . F6 . A6 . F6 .", "B5 . D6 . G6 . D6 .", "C6 . E6 . G6 . E6 .", "C6 . . . . . . .",
]


def make_toy_room(layer):
    s = Song(120, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, TOY_LEAD, _v_bell, 0.4)
        for b, c in enumerate(TOY_CHORDS):
            root = BASS_OCT[c]
            for e, m in ((0, root + 12), (4, root + 19)):  # oom-pah in a toy register
                s.note(b * 8 + e, m, 1.5, TRI, 0.38, a=0.006, r=0.06, gate=0.75)
            for e in (2, 6):
                for m in C_TRIADS[c]:
                    s.note(b * 8 + e, m, 1, SOFT, 0.05, a=0.004, r=0.05, decay=0.15, gate=0.7)
            for e in range(8):  # the clock ticks
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, 1800.0 if e % 2 else 1400.0, 0.04, 0.01, 0.0), 0.08)
            s.hit(b * 8, kit["kick"], 0.4)
            s.hit(b * 8 + 4, kit["snare"], 0.18)
    else:
        _layer_common(s, kit, TOY_CHORDS, C_TRIADS, _v_tone(SOFT, 0.004, 0.06), 0.12, hat=0.05)
        for b in range(16):
            for k in range(4):  # a tin-drum roll
                s.hit(b * 8 + 6 + k / 4, kit["snare"], 0.05 + 0.02 * k)
    return s.buf


# Tokyo: a night-time synth tune, pulsing bass and a bright arpeggio.
TOKYO_CHORDS = ["Am", "F", "C", "G", "Am", "F", "C", "E", "F", "G", "Em", "Am", "F", "G", "Am", "Am"]
TOKYO_LEAD = [
    "E5 . A5 . C6 . B5 A5", "C6 . . . A5 . F5 .", "G5 . C6 . E6 . D6 C6", "B5 . . . G5 . D5 .",
    "E5 . A5 . C6 . E6 .", "F6 . E6 . C6 . A5 .", "G5 . C6 . E6 . G6 .", "G#5 . . . B5 . . .",
    "A5 . C6 . F6 . E6 .", "D6 . B5 . G5 . B5 .", "B5 . E6 . G6 . E6 .", "C6 . A5 . E5 . . .",
    "A5 . C6 . F6 . A6 .", "G6 . F6 . D6 . B5 .", "C6 . B5 . A5 . E5 .", "A5 . . . . . . .",
]


def make_tokyo(layer):
    s = Song(138, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, TOKYO_LEAD, _v_tone(SQ, 0.006, 0.07), 0.24)
        for b, c in enumerate(TOKYO_CHORDS):
            root = MINOR_ROOTS[c]
            for e in range(8):  # pulsing eighth-note bass
                s.note(b * 8 + e, root + (12 if e % 2 else 0), 1, TRI, 0.42, a=0.004, r=0.04, gate=0.6)
            s.hit(b * 8, kit["kick"], 0.6)
            s.hit(b * 8 + 4, kit["kick"], 0.6)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.32)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.09)
    else:
        for b, c in enumerate(TOKYO_CHORDS):
            tr = MINOR_TRIADS[c]
            for k in range(16):
                m = [tr[0], tr[1], tr[2], tr[1] + 12][k % 4] + 12
                s.note(b * 8 + k / 2, m, 0.5, SOFT, 0.11, a=0.003, r=0.03, decay=0.07, gate=0.9)
            for e in (1, 3, 5, 7):
                s.hit(b * 8 + e, kit["ohat"], 0.09)
    return s.buf


# Sydney: a sunny ukulele-and-whistle tune over a beach shuffle.
SYDNEY_CHORDS = ["G", "C", "D", "G", "Em", "C", "D", "D", "C", "G", "Am", "D", "G", "C", "D", "G"]
SYDNEY_LEAD = [
    "B5 . D6 . G6 . D6 .", "C6 . E6 . G6 . E6 .", "D6 . F#6 . A6 . F#6 .", "G6 . . . D6 . B5 .",
    "B5 . E6 . G6 . E6 .", "C6 . E6 . G6 . A6 .", "F#6 . D6 . A5 . D6 .", "F#6 . . . . . . .",
    "E6 . C6 . G5 . C6 .", "D6 . B5 . G5 . B5 .", "C6 . A5 . E5 . A5 .", "D6 . F#6 . A6 . F#6 .",
    "G6 . D6 . B5 . D6 .", "E6 . C6 . G5 . C6 .", "F#6 . A6 . F#6 . D6 .", "G6 . . . . . . .",
]


def make_sydney(layer):
    s = Song(124, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, SYDNEY_LEAD, _v_tone(SINE + [(2, 0.08)], 0.02, 0.1), 0.3, -12)
        for b, c in enumerate(SYDNEY_CHORDS):
            for e in (0, 1.5, 3, 4, 5.5, 7):  # ukulele strums
                for k, m in enumerate(G_TRIADS[c]):
                    s.note(b * 8 + e + k * 0.04, m - 12, 1, SOFT, 0.07, a=0.003, r=0.06, decay=0.18, gate=0.8)
            root = G_ROOTS[c]
            for e, m in ((0, root), (3, root + 7), (4, root + 12), (6, root + 7)):
                s.note(b * 8 + e, m, 1.5, SOFT, 0.5, a=0.005, r=0.08, decay=0.3, gate=0.85)
            s.hit(b * 8, kit["kick"], 0.5)
            s.hit(b * 8 + 4, kit["snare"], 0.22)
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 1500 + e, 0.09, 0.025, 4000, 9000), 0.07)
    else:
        _layer_common(s, kit, SYDNEY_CHORDS, G_TRIADS, _v_bell, 0.1, hat=0.05)
        for b in range(16):
            for e, f in ((1, 240.0), (3.5, 180.0), (5, 240.0)):  # bongos
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.18, 0.06), 0.18)
    return s.buf


# Rome: an accordion waltz-feel tarantella in 4/4 with mandolin tremolo.
ROME_CHORDS = ["Am", "Dm", "E", "Am", "Am", "Dm", "E", "E", "Dm", "Am", "E", "Am", "Dm", "Am", "E", "Am"]
ROME_LEAD = [
    "A5 B5 C6 B5 A5 . E5 .", "D6 E6 F6 E6 D6 . A5 .", "B5 C6 D6 C6 B5 . G#5 .", "A5 . . . E5 . . .",
    "C6 D6 E6 D6 C6 . A5 .", "F6 E6 D6 E6 F6 . D6 .", "E6 D6 C6 B5 G#5 . B5 .", "E6 . . . . . . .",
    "D6 . F6 . A6 . F6 .", "C6 . E6 . A6 . E6 .", "B5 . D6 . G#6 . E6 .", "C6 . A5 . E5 . . .",
    "D6 . F6 . D6 . A5 .", "C6 . E6 . C6 . A5 .", "B5 . D6 . E6 . G#5 .", "A5 . . . . . . .",
]
ACCORDION = [(1, 1.0), (2, 0.7), (3, 0.5), (4, 0.3), (5, 0.2), (6, 0.12), (8, 0.06)]


def make_rome(layer):
    s = Song(134, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, ROME_LEAD, _v_tone(ACCORDION, 0.02, 0.06), 0.2)
        for b, c in enumerate(ROME_CHORDS):
            root = MINOR_ROOTS[c]
            tr = MINOR_TRIADS[c]
            for e in (0, 4):
                s.note(b * 8 + e, root, 1.5, SOFT, 0.5, a=0.005, r=0.08, decay=0.3, gate=0.8)
            for e in (2, 6):
                for m in tr:
                    s.note(b * 8 + e, m - 12, 1, ACCORDION, 0.04, a=0.01, r=0.04, gate=0.6)
            s.hit(b * 8, kit["kick"], 0.45)
            s.hit(b * 8 + 4, kit["kick"], 0.35)
            for e in range(8):  # tambourine
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 1600 + e, 0.12, 0.04, 5000, 11000), 0.07 if e % 2 else 0.1)
    else:
        for b, c in enumerate(ROME_CHORDS):
            tr = MINOR_TRIADS[c]
            for k in range(16):  # mandolin tremolo on the chord's top note
                s.note(b * 8 + k / 2, tr[2 if k < 8 else 1] + 12, 0.5, SOFT, 0.08, a=0.002, r=0.02, decay=0.05, gate=0.9)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.16)
    return s.buf


# Cairo: a reedy lead over hand drums and a drone, golden-hour warm.
CAIRO_CHORDS = ["Dm", "Dm", "C", "Dm", "Dm", "Dm", "C", "C", "Dm", "C", "Dm", "Am", "Dm", "C", "Dm", "Dm"]
CAIRO_LEAD = [
    "D5 . E5 F5 A5 . G5 F5", "E5 . F5 E5 D5 . . .", "C5 . E5 G5 C6 . A5 G5", "A5 . . . F5 . E5 .",
    "D5 . F5 A5 D6 . C6 A5", "A5 . G5 F5 E5 . D5 .", "G5 . A5 . C6 . G5 .", "E5 . . . . . . .",
    "F5 . A5 . D6 . C6 .", "E5 . G5 . C6 . G5 .", "F5 . A5 . F5 . D5 .", "E5 . A5 . C6 . A5 .",
    "D6 . C6 . A5 . F5 .", "E5 . G5 . C6 . E5 .", "F5 . E5 . D5 . E5 .", "D5 . . . . . . .",
]


def make_cairo(layer):
    s = Song(116, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, CAIRO_LEAD, _v_tone(REED, 0.03, 0.08), 0.28)
        for b, c in enumerate(CAIRO_CHORDS):
            root = MINOR_ROOTS[c]
            s.note(b * 8, root, 8, SOFT, 0.18, a=0.3, r=0.4, gate=0.98)  # drone
            for e, f, g in ((0, 110.0, 0.5), (1.5, 330.0, 0.22), (3, 330.0, 0.2), (4, 110.0, 0.4), (5.5, 330.0, 0.2), (7, 440.0, 0.15)):
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.2, 0.07 if f > 200 else 0.15, 0.1), g)
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 1700 + e, 0.09, 0.03, 4000, 9000), 0.06)
    else:
        _layer_common(s, kit, CAIRO_CHORDS, MINOR_TRIADS, _v_pluck, 0.14, hat=0.04)
        for b in range(16):
            for k in range(4):
                put_wrap(s.buf, s.at(b * 8 + 6 + k / 4), drum_hit(s.sr, 330.0, 0.15, 0.05, 0.1), 0.08 + 0.02 * k)
    return s.buf


# Dino Valley: a wooden marimba tune over big friendly footstep drums.
DINO_CHORDS = ["C", "F", "C", "G", "Am", "F", "G", "G", "F", "C", "Dm", "G", "C", "F", "G", "C"]
DINO_LEAD = [
    "E5 . G5 . C6 . G5 .", "F5 . A5 . C6 . A5 .", "E5 G5 C6 . E6 . C6 .", "D6 . . . B5 . G5 .",
    "C6 . E6 . A6 . E6 .", "A5 . C6 . F6 . C6 .", "B5 . D6 . G6 . F6 .", "D6 . . . . . . .",
    "C6 . A5 . F5 . A5 .", "G5 . C6 . E6 . G6 .", "F6 . D6 . A5 . D6 .", "B5 . G5 . D6 . . .",
    "E6 . G6 . C6 . G5 .", "A5 . C6 . F6 . A6 .", "G6 . F6 . D6 . B5 .", "C6 . . . . . . .",
]


def make_dino(layer):
    s = Song(112, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, DINO_LEAD, _v_pluck, 0.42)
        for b, c in enumerate(DINO_CHORDS):
            root = BASS_OCT[c]
            for e, m in ((0, root), (3, root + 7), (4, root + 12), (6, root + 7)):
                s.note(b * 8 + e, m, 1.5, TRI, 0.42, a=0.006, r=0.08, gate=0.8)
            for e in (2, 6):
                for m in C_TRIADS[c]:
                    s.note(b * 8 + e, m - 12, 1, SOFT, 0.05, a=0.004, r=0.05, decay=0.2, gate=0.7)
            for e in (0, 4):  # big soft footsteps
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, 70.0, 0.35, 0.16, 0.3), 0.5)
            s.hit(b * 8 + 2, kit["snare"], 0.14)
            s.hit(b * 8 + 6, kit["snare"], 0.14)
    else:
        _layer_common(s, kit, DINO_CHORDS, C_TRIADS, _v_bell, 0.1, hat=0.05)
        for b in range(16):
            for e, f in ((1, 160.0), (5, 120.0), (7, 160.0)):  # log drums
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.2, 0.07), 0.16)
    return s.buf


# Underwater: a slow, floaty tune, soft round bass and a bubbling arpeggio.
SEA_CHORDS = ["F", "C", "Dm", "C", "F", "C", "G", "G", "Am", "F", "C", "G", "F", "G", "C", "C"]
SEA_LEAD = [
    "A5 . . . C6 . . .", "G5 . . . E5 . . .", "F5 . A5 . D6 . . .", "C6 . . . G5 . . .",
    "A5 . C6 . F6 . . .", "E6 . . . C6 . . .", "D6 . B5 . G5 . . .", "B5 . . . . . . .",
    "C6 . . . E6 . . .", "C6 . . . A5 . . .", "G5 . C6 . E6 . . .", "D6 . . . B5 . . .",
    "C6 . . . A5 . . .", "B5 . . . D6 . . .", "E6 . D6 . C6 . . .", "C6 . . . . . . .",
]


def make_underwater(layer):
    s = Song(100, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, SEA_LEAD, _v_tone(SINE + [(2, 0.12), (3, 0.04)], 0.06, 0.25), 0.34)
        for b, c in enumerate(SEA_CHORDS):
            root = BASS_OCT[c]
            s.note(b * 8, root, 3, SINE, 0.5, a=0.03, r=0.2, gate=0.9)
            s.note(b * 8 + 4, root + 7, 3, SINE, 0.4, a=0.03, r=0.2, gate=0.9)
            for k, m in enumerate(C_TRIADS[c]):  # a bubbling arpeggio
                s.note(b * 8 + 1 + k, m + 12, 1, SOFT, 0.08, a=0.003, r=0.06, decay=0.15, gate=0.8)
                s.note(b * 8 + 5 + k, m + 12, 1, SOFT, 0.06, a=0.003, r=0.06, decay=0.15, gate=0.8)
            s.hit(b * 8, kit["kick"], 0.32)
            s.hit(b * 8 + 4, kit["snare"], 0.1)
    else:
        _layer_common(s, kit, SEA_CHORDS, C_TRIADS, _v_bell, 0.1, hat=0.035)
        for b in range(16):
            for k in range(3):  # bubble pops rising in pitch
                s.note(b * 8 + 6 + k * 0.5, 84 + 3 * k, 0.4, SINE, 0.06, a=0.002, r=0.03, decay=0.04)
    return s.buf


# Dubai: a sunset tune, an oud-like pluck, a reed answer and hand drums.
DUBAI_CHORDS = ["Dm", "C", "Dm", "Am", "Dm", "C", "G", "Am", "F", "C", "Dm", "Am", "Dm", "C", "Am", "Dm"]
DUBAI_LEAD = [
    "D5 E5 F5 . A5 . F5 .", "E5 . G5 . C6 . G5 .", "F5 . A5 . D6 . C6 A5", "A5 . . . E5 . . .",
    "D5 . F5 . A5 . D6 .", "C6 . G5 . E5 . G5 .", "B5 . D6 . G5 . B5 .", "A5 . . . . . . .",
    "C6 . A5 . F5 . A5 .", "G5 . E5 . C5 . E5 .", "F5 . D6 . A5 . F5 .", "E5 . A5 . C6 . . .",
    "D6 . C6 . A5 . F5 .", "E5 . G5 . C6 . G5 .", "A5 . E5 . C5 . E5 .", "D5 . . . . . . .",
]


def make_dubai(layer):
    s = Song(122, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, DUBAI_LEAD, _v_tone(TWANG, 0.004, 0.08), 0.3)
        for b, c in enumerate(DUBAI_CHORDS):
            root = MINOR_ROOTS[c]
            for e, m in ((0, root), (1.5, root + 12), (3, root + 7), (4, root), (6, root + 7)):
                s.note(b * 8 + e, m, 1, SOFT, 0.42, a=0.004, r=0.06, decay=0.25, gate=0.8)
            for e, f, g in ((0, 110.0, 0.45), (2, 330.0, 0.2), (3, 330.0, 0.16), (4, 110.0, 0.4), (6, 330.0, 0.2), (7, 440.0, 0.14)):
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.2, 0.07 if f > 200 else 0.15, 0.1), g)
    else:
        _layer_common(s, kit, DUBAI_CHORDS, MINOR_TRIADS, _v_tone(REED, 0.02, 0.06), 0.08, hat=0.04)
        for b in range(16):
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e), jingle(s.sr, 2100 + e, 0.09, 0.03, 4000, 9000), 0.06)
    return s.buf


# Agra: a sunrise raga-flavoured tune, a sitar-like lead over a drone
# and light tabla-style taps.
AGRA_CHORDS = ["Am", "Am", "G", "Am", "F", "G", "Am", "Am", "Dm", "Am", "G", "Am", "F", "G", "E", "Am"]
AGRA_LEAD = [
    "A5 . B5 C6 E6 . C6 B5", "A5 . . . E5 . . .", "D6 . C6 B5 G5 . B5 .", "A5 . . . . . E5 .",
    "F5 . A5 . C6 . A5 .", "G5 . B5 . D6 . B5 .", "C6 . B5 . A5 . E5 .", "A5 . . . . . . .",
    "D6 . F6 . E6 . D6 .", "C6 . B5 . A5 . . .", "B5 . D6 . G6 . D6 .", "E6 . . . C6 . A5 .",
    "C6 . A5 . F5 . A5 .", "B5 . G5 . D6 . B5 .", "G#5 . B5 . E6 . B5 .", "A5 . . . . . . .",
]
SITAR = [(1, 1.0), (2, 0.55), (3, 0.45), (4, 0.3), (5, 0.25), (7, 0.12), (9, 0.08)]


def make_agra(layer):
    s = Song(110, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, AGRA_LEAD, _v_tone(SITAR, 0.003, 0.12), 0.24, -12)
        for b, c in enumerate(AGRA_CHORDS):
            s.note(b * 8, 45, 8, SOFT, 0.16, a=0.3, r=0.4, gate=0.98)  # the A drone
            s.note(b * 8, 52, 8, SOFT, 0.1, a=0.3, r=0.4, gate=0.98)
            root = MINOR_ROOTS[c]
            s.note(b * 8, root, 2, TRI, 0.38, a=0.006, r=0.1, gate=0.8)
            s.note(b * 8 + 4, root + 7, 2, TRI, 0.3, a=0.006, r=0.1, gate=0.8)
            for e, f, g in ((0, 90.0, 0.4), (1, 520.0, 0.14), (2.5, 520.0, 0.12), (3, 700.0, 0.1), (4, 90.0, 0.3), (5, 520.0, 0.14), (6.5, 700.0, 0.12)):
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.18, 0.05 if f > 200 else 0.14, 0.15), g)
    else:
        _layer_common(s, kit, AGRA_CHORDS, MINOR_TRIADS, _v_pluck, 0.12, hat=0.03)
        for b in range(16):
            for e in range(8):
                put_wrap(s.buf, s.at(b * 8 + e + 0.5), drum_hit(s.sr, 620.0, 0.1, 0.03, 0.15), 0.07)
    return s.buf


# Mumbai: a bright night-drive tune, a brassy lead over a dhol-style beat.
MUMBAI_CHORDS = ["C", "G", "Am", "F", "C", "G", "F", "G", "Am", "F", "C", "G", "F", "G", "C", "C"]
MUMBAI_LEAD = [
    "E5 G5 C6 . E6 . D6 C6", "B5 . D6 . G6 . D6 .", "C6 . E6 . A6 . E6 .", "F6 . E6 . C6 . A5 .",
    "G5 . C6 . E6 . G6 .", "F6 . D6 . B5 . D6 .", "C6 . A5 . F5 . A5 .", "B5 . . . . . . .",
    "A5 . C6 . E6 . C6 .", "A5 . C6 . F6 . C6 .", "G5 . C6 . E6 . G6 .", "F6 . D6 . B5 . . .",
    "A5 . C6 . F6 . A6 .", "G6 . F6 . D6 . B5 .", "C6 . E6 . G6 . E6 .", "C6 . . . . . . .",
]


def make_mumbai(layer):
    s = Song(130, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, MUMBAI_LEAD, _v_tone(HORN, 0.01, 0.06), 0.24)
        for b, c in enumerate(MUMBAI_CHORDS):
            root = BASS_OCT[c]
            for e in (0, 1.5, 3, 4, 5.5, 7):
                s.note(b * 8 + e, root + (12 if e in (1.5, 5.5) else 0), 1, TRI, 0.38, a=0.004, r=0.05, gate=0.6)
            for e, f, g in ((0, 80.0, 0.5), (1.5, 80.0, 0.3), (2, 300.0, 0.22), (4, 80.0, 0.45), (5.5, 80.0, 0.3), (6, 300.0, 0.22), (7, 300.0, 0.14)):
                put_wrap(s.buf, s.at(b * 8 + e), drum_hit(s.sr, f, 0.2, 0.06 if f > 200 else 0.14, 0.2), g)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.07)
    else:
        _layer_common(s, kit, MUMBAI_CHORDS, C_TRIADS, _v_tone(SQ, 0.004, 0.05), 0.07, hat=0.05)
        for b in range(16):
            for k in range(4):
                put_wrap(s.buf, s.at(b * 8 + 6 + k / 4), drum_hit(s.sr, 300.0, 0.12, 0.04, 0.2), 0.08 + 0.02 * k)
    return s.buf


# Rio de Janeiro: a sunny samba-style tune, a whistle-like lead, a deep
# surdo pulse and a busy shaker.
RIO_CHORDS = ["G", "Em", "C", "D", "G", "Em", "Am", "D", "C", "D", "G", "Em", "C", "D", "G", "G"]
RIO_LEAD = [
    "D6 . B5 D6 . G6 . D6", "E6 . B5 . G5 . B5 .", "E6 . C6 E6 . G6 . E6", "F#6 . . . D6 . A5 .",
    "D6 . B5 D6 . G6 . B6", "G6 . E6 . B5 . E6 .", "C6 . E6 . A6 . E6 .", "F#6 . . . . . . .",
    "G6 . E6 . C6 . E6 .", "F#6 . D6 . A5 . D6 .", "B5 . D6 . G6 . D6 .", "E6 . B5 . G5 . . .",
    "E6 . G6 . C6 . E6 .", "D6 . F#6 . A6 . F#6 .", "G6 . D6 . B5 . D6 .", "G6 . . . . . . .",
]


def make_rio(layer):
    s = Song(128, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, RIO_LEAD, _v_tone(SINE + [(2, 0.06)], 0.015, 0.08), 0.26, -12)
        for b, c in enumerate(RIO_CHORDS):
            root = G_ROOTS[c]
            for e, m in ((0, root), (3, root + 7), (4, root), (7, root + 7)):
                s.note(b * 8 + e, m, 1, SOFT, 0.45, a=0.005, r=0.06, decay=0.25, gate=0.8)
            for e in (1, 2.5, 5, 6.5):  # guitar-like chord stabs
                for k, m in enumerate(G_TRIADS[c]):
                    s.note(b * 8 + e + k * 0.03, m - 12, 0.5, SOFT, 0.06, a=0.003, r=0.04, decay=0.1, gate=0.8)
            put_wrap(s.buf, s.at(b * 8 + 4), drum_hit(s.sr, 60.0, 0.4, 0.2, 0.2), 0.5)  # surdo
            put_wrap(s.buf, s.at(b * 8), drum_hit(s.sr, 75.0, 0.3, 0.1, 0.2), 0.3)
            for e in range(16):
                put_wrap(s.buf, s.at(b * 8 + e / 2), jingle(s.sr, 1300 + e, 0.06, 0.02, 5000, 11000), 0.06 if e % 2 else 0.09)
    else:
        _layer_common(s, kit, RIO_CHORDS, G_TRIADS, _v_bell, 0.09, hat=0.03)
        for b in range(16):
            for e, f in ((0.5, 900.0), (1.5, 700.0), (3, 900.0), (4.5, 700.0), (6, 900.0)):  # agogo-ish bells
                s.note(b * 8 + e, 84 if f > 800 else 79, 0.4, SOFT, 0.05, a=0.002, r=0.03, decay=0.08)
    return s.buf


# San Francisco: a foggy-morning swing tune, piano-ish chords, a walking
# bass and a cable-car bell at the end of each phrase.
SF_CHORDS = ["C", "Am", "Dm", "G", "C", "Am", "Dm", "G", "F", "C", "Dm", "G", "C", "Am", "G", "C"]
SF_LEAD = [
    "E5 . G5 . C6 . B5 A5", "A5 . C6 . E6 . C6 .", "D6 . F6 . A5 . . .", "B5 . D6 . G6 . F6 .",
    "E6 . C6 . G5 . E5 .", "A5 . C6 . E6 . A6 .", "F6 . D6 . A5 . D6 .", "G5 . . . . . . .",
    "A5 . C6 . F6 . A6 .", "G6 . E6 . C6 . E6 .", "F6 . D6 . A5 . F5 .", "G5 . B5 . D6 . F6 .",
    "E6 . G6 . C6 . E6 .", "C6 . A5 . E5 . A5 .", "B5 . D6 . G6 . D6 .", "C6 . . . . . . .",
]


def make_san_francisco(layer):
    s = Song(124, 16)
    kit = drum_kit(s.sr)
    if not layer:
        _lead(s, SF_LEAD, _v_pluck, 0.38)
        for b, c in enumerate(SF_CHORDS):
            root = BASS_OCT[c]
            for e, m in ((0, root), (2, root + 4 if CHORDS[c][1] == "M" else root + 3), (4, root + 7), (6, root + 9)):
                s.note(b * 8 + e, m, 2, TRI, 0.4, a=0.006, r=0.08, gate=0.85)
            for e in (1, 3.5, 5, 7.5):
                for m in C_TRIADS[c]:
                    s.note(b * 8 + e, m, 0.5, SOFT, 0.05, a=0.003, r=0.05, decay=0.12, gate=0.7)
            s.hit(b * 8, kit["kick"], 0.38)
            s.hit(b * 8 + 4, kit["snare"], 0.16)
            for e in range(8):
                s.hit(b * 8 + e + (0.33 if e % 2 else 0.0), kit["hat"], 0.07 if e % 2 else 0.1)
            if b % 4 == 3:  # the cable-car bell
                put_wrap(s.buf, s.at(b * 8 + 6), bell(s.sr, 1318.5, 0.6, decay=0.2, bright=0.6), 0.12)
                put_wrap(s.buf, s.at(b * 8 + 6.5), bell(s.sr, 1318.5, 0.6, decay=0.2, bright=0.6), 0.1)
    else:
        _layer_common(s, kit, SF_CHORDS, C_TRIADS, _v_tone(HORN, 0.01, 0.06), 0.07, hat=0.04)
        for b in range(16):
            s.hit(b * 8 + 2, kit["snare"], 0.08)
            s.hit(b * 8 + 6, kit["snare"], 0.08)
    return s.buf


# id, builder, target rms
MUSIC = [
    ("music_menu", make_menu, -20.0),
    ("music_race", lambda: make_race(False), -20.0),
    ("music_race_layer", lambda: make_race(True), -23.0),
    ("music_results", make_results, -20.0),
    ("music_beach", lambda: make_beach(False), -20.0),
    ("music_beach_layer", lambda: make_beach(True), -23.0),
    ("music_paris", lambda: make_paris(False), -20.0),
    ("music_paris_layer", lambda: make_paris(True), -23.0),
    ("music_jungle", lambda: make_jungle(False), -20.0),
    ("music_jungle_layer", lambda: make_jungle(True), -24.5),
    ("music_space", lambda: make_space(False), -20.0),
    ("music_space_layer", lambda: make_space(True), -23.0),
    ("music_arctic", lambda: make_arctic(False), -20.0),
    ("music_arctic_layer", lambda: make_arctic(True), -24.5),
    ("music_london", lambda: make_london(False), -20.0),
    ("music_london_layer", lambda: make_london(True), -23.0),
    ("music_new_york", lambda: make_new_york(False), -20.0),
    ("music_new_york_layer", lambda: make_new_york(True), -23.0),
    ("music_desert_canyon", lambda: make_desert(False), -20.0),
    ("music_desert_canyon_layer", lambda: make_desert(True), -23.0),
    ("music_volcano", lambda: make_volcano(False), -20.0),
    ("music_volcano_layer", lambda: make_volcano(True), -23.0),
    ("music_candy_land", lambda: make_candy(False), -20.0),
    ("music_candy_land_layer", lambda: make_candy(True), -23.0),
    ("music_toy_room", lambda: make_toy_room(False), -20.0),
    ("music_toy_room_layer", lambda: make_toy_room(True), -23.0),
    ("music_tokyo", lambda: make_tokyo(False), -20.0),
    ("music_tokyo_layer", lambda: make_tokyo(True), -23.0),
    ("music_sydney", lambda: make_sydney(False), -20.0),
    ("music_sydney_layer", lambda: make_sydney(True), -23.0),
    ("music_rome", lambda: make_rome(False), -20.0),
    ("music_rome_layer", lambda: make_rome(True), -23.0),
    ("music_cairo", lambda: make_cairo(False), -20.0),
    ("music_cairo_layer", lambda: make_cairo(True), -23.0),
    ("music_dino_valley", lambda: make_dino(False), -20.0),
    ("music_dino_valley_layer", lambda: make_dino(True), -23.0),
    ("music_underwater", lambda: make_underwater(False), -20.0),
    ("music_underwater_layer", lambda: make_underwater(True), -23.0),
    ("music_dubai", lambda: make_dubai(False), -20.0),
    ("music_dubai_layer", lambda: make_dubai(True), -23.0),
    ("music_agra", lambda: make_agra(False), -20.0),
    ("music_agra_layer", lambda: make_agra(True), -23.0),
    ("music_mumbai", lambda: make_mumbai(False), -20.0),
    ("music_mumbai_layer", lambda: make_mumbai(True), -23.0),
    ("music_rio", lambda: make_rio(False), -20.0),
    ("music_rio_layer", lambda: make_rio(True), -23.0),
    ("music_san_francisco", lambda: make_san_francisco(False), -20.0),
    ("music_san_francisco_layer", lambda: make_san_francisco(True), -23.0),
    ("music_arena", lambda: make_arena(False), -20.0),
    ("music_arena_layer", lambda: make_arena(True), -23.0),
]

ARENA_CHORDS = ["Em", "C", "D", "Em", "Em", "C", "D", "D", "C", "D", "Em", "Em", "C", "D", "Em", "D"]
ARENA_LEAD = [
    "E5 . . G5 . . E5 .", "G5 . . A5 . . G5 .", "F#5 . . A5 . . D6 .", "B5 . . . G5 . E5 .",
    "E5 . . G5 . . B5 .", "C6 . . B5 . . G5 .", "A5 . . F#5 . . D5 .", "F#5 . A5 . D6 . . .",
    "G5 . . E5 . . C6 .", "A5 . . F#5 . . D6 .", "B5 . . G5 . . E5 .", "G5 . B5 . E6 . . .",
    "E6 . . C6 . . G5 .", "F#6 . . D6 . . A5 .", "G6 . . E6 . . B5 .", "F#6 . . . D6 . . .",
]


def make_arena(layer):
    """Monster truck arenas (arena plan, A8): heavier drums than the circuits,
    a stomping kick on every beat, chunky low power chords and a bold lead.
    The final-lap layer adds stomp-stomp-clap, tom fills and a high riff."""
    s = Song(132, 16)
    kit = drum_kit(s.sr)
    tom = drum_hit(s.sr, 120.0, 0.35, 0.12)
    tom_lo = drum_hit(s.sr, 85.0, 0.4, 0.14)
    clap_n = int(0.15 * s.sr)
    clap = fft_filter(noise(1401, clap_n), s.sr, lo=900, hi=5000, order=2)
    clap = clap / np.max(np.abs(clap)) * np.exp(-np.arange(clap_n) / s.sr / 0.04)
    if not layer:
        s.melody(ARENA_LEAD, SQ, 0.26, a=0.01, r=0.1)
        for b, c in enumerate(ARENA_CHORDS):
            root = BASS_OCT[c]
            # Power chord: root and fifth, low and buzzy, on a driving rhythm.
            for e in (0, 1.5, 3, 4, 5.5, 7):
                for m in (root + 12, root + 19):
                    s.note(b * 8 + e, m, 1, SQ, 0.12, a=0.004, r=0.05, gate=0.7)
            for e in range(0, 8, 2):
                s.note(b * 8 + e, root, 2, TRI + [(2, 0.5)], 0.5, a=0.006, r=0.05, gate=0.85)
            for e in (0, 2, 4, 6):
                s.hit(b * 8 + e, kit["kick"], 1.0)
            for e in (2, 6):
                s.hit(b * 8 + e, kit["snare"], 0.6)
            for e in range(8):
                s.hit(b * 8 + e, kit["hat"], 0.09 if e % 2 else 0.13)
            if b % 4 == 3:
                for e, d in ((6, tom), (6.5, tom), (7, tom_lo), (7.5, tom_lo)):
                    s.hit(b * 8 + e, d, 0.45)
    else:
        for b, c in enumerate(ARENA_CHORDS):
            tr = triad(c, 72)
            for e, m in ((0, tr[0]), (1, tr[2]), (2, tr[1]), (3, tr[2]), (4, tr[0] + 12), (5, tr[2]), (6, tr[1]), (7, tr[2])):
                s.note(b * 8 + e, m, 1, SOFT, 0.14, a=0.004, r=0.05, decay=0.1, gate=0.8)
            # Stomp, stomp, clap.
            for e in (0, 1, 4, 5):
                s.hit(b * 8 + e, tom_lo, 0.3)
            for e in (2, 6):
                s.hit(b * 8 + e, clap, 0.4)
            for k in range(16):
                s.hit(b * 8 + k / 2, kit["hat"], 0.08 if k % 2 else 0.11)
    return s.buf


# Theme id, tempo and bars of every racing theme with a final-lap layer.
RACING_THEMES = [("race", 140, 16), ("beach", 116, 16), ("paris", 128, 16), ("jungle", 124, 16),
                 ("space", 112, 16), ("arctic", 120, 16), ("london", 132, 16), ("new_york", 136, 16),
                 ("desert_canyon", 118, 16), ("volcano", 126, 16), ("candy_land", 132, 16), ("toy_room", 120, 16),
                 ("tokyo", 138, 16), ("sydney", 124, 16), ("rome", 134, 16), ("cairo", 116, 16),
                 ("dino_valley", 112, 16), ("underwater", 100, 16), ("dubai", 122, 16), ("agra", 110, 16),
                 ("mumbai", 130, 16), ("rio", 128, 16), ("san_francisco", 124, 16), ("arena", 132, 16)]

# Pairs that play together: a theme and its final-lap layer.
LAYERED = [(f"music_{t}", f"music_{t}_layer") for t, _, _ in RACING_THEMES]


# ---------------------------------------------------------------- ambience

AMB_SR = 32000
AMB_SECONDS = 12.0


def amb_waves():
    """Waves on a beach: three slow swells of surf every 12 s, a soft wash
    between them and a couple of distant gulls. Circular filtering and
    put_wrap keep the loop seamless."""
    n = int(AMB_SECONDS * AMB_SR)
    t = np.arange(n) / AMB_SR
    wash = fft_filter(rng(501).standard_normal(n), AMB_SR, lo=120, hi=1800, order=2)
    surf = fft_filter(rng(502).standard_normal(n), AMB_SR, lo=400, hi=5200, order=2)
    wash /= np.max(np.abs(wash))
    surf /= np.max(np.abs(surf))
    swell = 0.5 - 0.5 * np.cos(TAU * t * 3.0 / AMB_SECONDS)
    buf = wash * (0.35 + 0.25 * swell) + surf * swell ** 3 * 0.7
    for start, seed in ((2.6, 0), (7.9, 1)):
        gn = int(0.45 * AMB_SR)
        gt = np.arange(gn) / AMB_SR
        f = 1500 + 700 * np.sin(np.pi * gt / 0.45) - 500 * gt
        gull = np.sin(TAU * np.cumsum(f) / AMB_SR) * np.sin(np.pi * gt / 0.45) ** 2
        put_wrap(buf, int(start * AMB_SR), gull, 0.12 - 0.03 * seed)
    return buf


def amb_city():
    """A calm city street: a low traffic hum, cars swishing past now and then
    and a bicycle bell. Gentle, never a horn or a siren."""
    n = int(AMB_SECONDS * AMB_SR)
    t = np.arange(n) / AMB_SR
    hum = fft_filter(rng(601).standard_normal(n), AMB_SR, lo=40, hi=420, order=2)
    hum /= np.max(np.abs(hum))
    buf = hum * 0.55
    hiss = fft_filter(rng(602).standard_normal(n), AMB_SR, lo=500, hi=3500, order=2)
    hiss /= np.max(np.abs(hiss))
    for centre, width in ((1.5, 1.2), (5.2, 1.6), (9.4, 1.0)):
        d = np.minimum(np.abs(t - centre), AMB_SECONDS - np.abs(t - centre))
        buf += hiss * np.exp(-(d / (width / 2.0)) ** 2) * 0.45
    for start in (3.4, 3.62):
        put_wrap(buf, int(start * AMB_SR), bell(AMB_SR, 2350.0, 0.9, decay=0.18, bright=0.6), 0.16)
    return buf


def amb_noise(seed, lo, hi):
    """A loop-long band of noise scaled to a peak of 1 (circular, so seamless)."""
    x = fft_filter(rng(seed).standard_normal(int(AMB_SECONDS * AMB_SR)), AMB_SR, lo=lo, hi=hi, order=2)
    return x / np.max(np.abs(x))


def loop_swell(t, cycles, phase=0.0):
    """0..1, smooth, a whole number of cycles per loop so the seam matches."""
    return 0.5 - 0.5 * np.cos(TAU * (t * cycles / AMB_SECONDS + phase))


def chirp(dur, f0, f1, wobble=0.0, rate=30.0):
    gt = np.arange(int(dur * AMB_SR)) / AMB_SR
    f = f0 + (f1 - f0) * gt / dur + wobble * np.sin(TAU * rate * gt)
    return np.sin(TAU * np.cumsum(f) / AMB_SR) * np.sin(np.pi * gt / dur) ** 2


def amb_jungle():
    """A rainforest: a leafy hiss that breathes, a soft insect drone and
    birds calling back and forth."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    buf = amb_noise(701, 300, 3000) * (0.3 + 0.15 * loop_swell(t, 2))
    buzz = np.sin(TAU * 3800 * t) * (0.5 + 0.5 * np.sin(TAU * 40 * t)) * loop_swell(t, 3, 0.2)
    buf += amb_noise(702, 3200, 4600) * 0.1 + buzz * 0.03
    for start, f0, f1, g in ((0.8, 2400, 3100, 0.12), (1.1, 2600, 3300, 0.1), (4.6, 1700, 1300, 0.12),
                             (6.2, 3000, 2200, 0.09), (6.45, 3000, 2200, 0.08), (9.3, 1500, 1900, 0.12)):
        put_wrap(buf, int(start * AMB_SR), chirp(0.18, f0, f1, 120, 25), g)
    return buf


def amb_space():
    """Inside a moon base: a low hum from the machines, a slow air whoosh
    and soft computer bleeps."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    hum = np.sin(TAU * 55 * t) * 0.5 + np.sin(TAU * 110 * t) * 0.2 + np.sin(TAU * 82.5 * t) * 0.15
    buf = hum * (0.7 + 0.3 * loop_swell(t, 1)) + amb_noise(801, 150, 900) * 0.35 * loop_swell(t, 2, 0.25)
    for start, f in ((2.0, 1320.0), (2.15, 1760.0), (7.4, 990.0), (7.55, 1320.0), (7.7, 1760.0)):
        put_wrap(buf, int(start * AMB_SR), bell(AMB_SR, f, 0.25, decay=0.06, bright=0.1), 0.1)
    return buf


def amb_wind():
    """An Arctic wind: gusts that rise and fall, a whistle on the strongest
    one and squeaky snow underneath."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    gust = 0.35 + 0.4 * loop_swell(t, 2) + 0.25 * loop_swell(t, 3, 0.4)
    buf = amb_noise(901, 150, 1200) * gust + amb_noise(902, 1200, 3500) * gust ** 3 * 0.35
    whistle = np.sin(TAU * np.cumsum(900 + 120 * np.sin(TAU * t / AMB_SECONDS * 2)) / AMB_SR)
    buf += whistle * loop_swell(t, 2) ** 6 * 0.06
    return buf


def amb_london():
    """A London street in light rain: a soft traffic hum, rain pattering,
    cars swishing through puddles and a bicycle bell. No horns or sirens."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    buf = amb_noise(1001, 40, 420) * 0.45 + amb_noise(1002, 2500, 8000) * 0.18
    drops = rng(1003)
    for start in drops.uniform(0, AMB_SECONDS, 60):
        put_wrap(buf, int(start * AMB_SR), jingle(AMB_SR, int(start * 1000), 0.03, 0.006, 2000, 7000), 0.08)
    swish = amb_noise(1004, 600, 4500)
    for centre, width in ((2.0, 1.4), (7.0, 1.8)):
        d = np.minimum(np.abs(t - centre), AMB_SECONDS - np.abs(t - centre))
        buf += swish * np.exp(-(d / (width / 2.0)) ** 2) * 0.4
    for start in (9.6, 9.82):
        put_wrap(buf, int(start * AMB_SR), bell(AMB_SR, 2350.0, 0.9, decay=0.18, bright=0.6), 0.14)
    return buf


def amb_rain():
    """Steady light rain for the weather (weather and laps plan, A5): a soft
    hiss of rain on the ground, a lower patter that breathes slowly and
    single drops ticking close by. No thunder, no wind howl."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    buf = amb_noise(1201, 2500, 9000) * 0.3 * (0.85 + 0.15 * loop_swell(t, 2))
    buf += amb_noise(1202, 300, 1600) * 0.32 * (0.8 + 0.2 * loop_swell(t, 3, 0.3))
    drops = rng(1203)
    for start in drops.uniform(0, AMB_SECONDS, 90):
        put_wrap(buf, int(start * AMB_SR), jingle(AMB_SR, int(start * 1000) + 7, 0.025, 0.005, 1800, 6500),
                 float(drops.uniform(0.04, 0.09)))
    return buf


def amb_snow():
    """Falling snow for the weather (weather and laps plan, A5): a soft, low
    hush of air that breathes slowly, with a faint airy shimmer on top. No
    whistle and no gusts, so it sits quietly under any world's own sound."""
    t = _amb_t()
    buf = amb_noise(1211, 150, 1100) * 0.5 * (0.75 + 0.25 * loop_swell(t, 2, 0.2))
    buf += amb_noise(1212, 2500, 7000) * 0.06 * (0.7 + 0.3 * loop_swell(t, 3, 0.6))
    return buf


def amb_harbour():
    """New York harbour: water lapping on the wall, a calm traffic hum from
    the bridge and gulls. No horns or sirens."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    buf = amb_noise(1101, 40, 380) * 0.35
    lap = amb_noise(1102, 200, 2200)
    for k in range(6):  # six laps of water on the harbour wall
        centre = (k + 0.3) * AMB_SECONDS / 6.0
        d = np.minimum(np.abs(t - centre), AMB_SECONDS - np.abs(t - centre))
        buf += lap * np.exp(-(d / 0.35) ** 2) * (0.45 if k % 2 else 0.35)
    for start, g in ((3.1, 0.12), (3.5, 0.09), (8.8, 0.1)):
        gn = int(0.45 * AMB_SR)
        gt = np.arange(gn) / AMB_SR
        f = 1500 + 700 * np.sin(np.pi * gt / 0.45) - 500 * gt
        put_wrap(buf, int(start * AMB_SR), np.sin(TAU * np.cumsum(f) / AMB_SR) * np.sin(np.pi * gt / 0.45) ** 2, g)
    return buf


def _amb_t():
    return np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR


def _gust(buf, t, centre, width, sig, gain):
    d = np.minimum(np.abs(t - centre), AMB_SECONDS - np.abs(t - centre))
    return buf + sig * np.exp(-(d / (width / 2.0)) ** 2) * gain


def amb_desert():
    """Hot desert air: a dry breeze that rises and falls, sand hissing on
    the gusts, crickets and a far-off hawk call."""
    t = _amb_t()
    gust = 0.35 + 0.4 * loop_swell(t, 2, 0.1)
    buf = amb_noise(1201, 120, 900) * gust + amb_noise(1202, 2500, 6000) * gust ** 2 * 0.25
    buf += np.sin(TAU * 4400 * t) * (0.5 + 0.5 * np.sign(np.sin(TAU * 18 * t))) * loop_swell(t, 4) * 0.02
    for start in (3.2, 9.0):
        put_wrap(buf, int(start * AMB_SR), chirp(0.7, 2600, 1900, 60, 12), 0.08)
    return buf


def amb_volcano():
    """A volcano: a deep rumble that swells, lava bubbling and popping, and
    a steam hiss now and then."""
    t = _amb_t()
    buf = amb_noise(1301, 25, 160) * (0.6 + 0.3 * loop_swell(t, 1)) + amb_noise(1302, 160, 600) * 0.15
    pops = rng(1303)
    for start in pops.uniform(0, AMB_SECONDS, 26):
        put_wrap(buf, int(start * AMB_SR), drum_hit(AMB_SR, pops.uniform(90, 220), 0.12, 0.04, 0.4), 0.18)
    buf = _gust(buf, t, 6.5, 1.6, amb_noise(1304, 2500, 8000), 0.2)
    return buf


def amb_candy():
    """Candy Land: a soft sugary breeze, a music-box tinkle far away and
    gentle chimes."""
    t = _amb_t()
    buf = amb_noise(1401, 200, 1600) * (0.25 + 0.15 * loop_swell(t, 2))
    for start, f in ((1.0, 1568.0), (1.4, 1976.0), (5.2, 1319.0), (5.6, 1760.0), (9.1, 2093.0), (9.5, 1568.0)):
        put_wrap(buf, int(start * AMB_SR), bell(AMB_SR, f, 0.9, decay=0.25, bright=0.4), 0.09)
    return buf


def amb_toy_room():
    """A quiet bedroom: a clock ticking, a soft room hum and a wind-up toy
    whirring once."""
    t = _amb_t()
    buf = amb_noise(1501, 60, 400) * 0.18 + amb_noise(1502, 400, 2000) * 0.05
    for k in range(int(AMB_SECONDS * 2)):
        put_wrap(buf, int(k * 0.5 * AMB_SR), drum_hit(AMB_SR, 2200.0 if k % 2 else 1700.0, 0.03, 0.008, 0.0), 0.2)
    whirr = np.sin(TAU * np.cumsum(180 + 40 * np.sin(TAU * 7 * t)) / AMB_SR) * amb_noise(1503, 300, 3000)
    buf = _gust(buf, t, 7.0, 1.2, whirr, 0.25)
    return buf


def amb_tokyo():
    """A city at night: traffic hum, a soft electric buzz from the signs,
    a crossing's chirping walk tone and a train passing far off. No horns."""
    t = _amb_t()
    buf = amb_noise(1601, 40, 400) * 0.4 + np.sin(TAU * 120 * t) * 0.03
    for k in range(8):
        put_wrap(buf, int((2.0 + k * 0.32) * AMB_SR), chirp(0.12, 2800, 3300), 0.06)
    buf = _gust(buf, t, 8.5, 3.0, amb_noise(1602, 200, 1500), 0.35)
    return buf


def amb_sydney():
    """A harbour beach in the morning: surf rolling in, water lapping, and
    gulls and a kookaburra-like laugh far off."""
    t = _amb_t()
    buf = amb_noise(1701, 60, 300) * 0.2
    surf = amb_noise(1702, 300, 5000)
    for k in range(4):
        buf = _gust(buf, t, (k + 0.4) * AMB_SECONDS / 4.0, 1.6, surf, 0.4 if k % 2 else 0.32)
    for start in (2.4, 2.75, 3.1):
        put_wrap(buf, int(start * AMB_SR), chirp(0.25, 1300, 1700, 200, 18), 0.08)
    put_wrap(buf, int(7.8 * AMB_SR), chirp(0.5, 1500, 1100, 100, 9), 0.08)
    return buf


def amb_rome():
    """A piazza: a fountain splashing, a murmur of people, a scooter going
    by and a church-style bell once far away."""
    t = _amb_t()
    buf = amb_noise(1801, 800, 6000) * 0.22 + amb_noise(1802, 150, 700) * (0.15 + 0.1 * loop_swell(t, 3))
    scoot = np.sin(TAU * np.cumsum(140 + 30 * (t / AMB_SECONDS)) / AMB_SR) * 0.5 + amb_noise(1803, 200, 1200) * 0.5
    buf = _gust(buf, t, 4.0, 2.0, scoot, 0.25)
    put_wrap(buf, int(9.5 * AMB_SR), bell(AMB_SR, 660.0, 2.0, decay=0.6, bright=0.5), 0.1)
    return buf


def amb_cairo():
    """A riverside market at golden hour: a warm murmur, the Nile lapping,
    a wooden cart rolling by and a camel grunt far off."""
    t = _amb_t()
    buf = amb_noise(1901, 150, 900) * (0.25 + 0.1 * loop_swell(t, 2)) + amb_noise(1902, 200, 2000) * 0.08
    lap = amb_noise(1903, 200, 2200)
    for k in range(4):
        buf = _gust(buf, t, (k + 0.2) * AMB_SECONDS / 4.0, 0.7, lap, 0.25)
    for k in range(10):
        put_wrap(buf, int((5.0 + k * 0.18) * AMB_SR), drum_hit(AMB_SR, 300.0, 0.06, 0.02, 0.1), 0.08)
    put_wrap(buf, int(9.8 * AMB_SR), chirp(0.5, 140, 110, 30, 25), 0.15)
    return buf


def amb_dino():
    """A warm valley: leaves rustling, a lazy insect buzz, birds, and a
    friendly long low call from a dinosaur far away."""
    t = _amb_t()
    buf = amb_noise(2001, 300, 3000) * (0.2 + 0.12 * loop_swell(t, 2)) + amb_noise(2002, 60, 300) * 0.1
    buf += np.sin(TAU * 220 * t) * (0.5 + 0.5 * np.sin(TAU * 0.5 * t)) * loop_swell(t, 3) * 0.015
    for start in (1.5, 1.8, 6.2, 10.4):
        put_wrap(buf, int(start * AMB_SR), chirp(0.2, 2400, 3100, 150, 20), 0.07)
    put_wrap(buf, int(4.0 * AMB_SR), chirp(1.6, 160, 120, 8, 4), 0.18)
    return buf


def amb_underwater():
    """Under the sea: a deep soft hush, slow swells and bubbles rising now
    and then; a whale-like song far off."""
    t = _amb_t()
    buf = amb_noise(2101, 30, 250) * (0.45 + 0.25 * loop_swell(t, 2)) + amb_noise(2102, 250, 900) * 0.06
    pops = rng(2103)
    for start in pops.uniform(0, AMB_SECONDS, 22):
        f0 = pops.uniform(500, 900)
        put_wrap(buf, int(start * AMB_SR), chirp(0.06, f0, f0 * 1.6), 0.08)
    put_wrap(buf, int(7.0 * AMB_SR), chirp(2.2, 300, 420, 25, 1.5), 0.08)
    return buf


def amb_dubai():
    """A warm evening by the sea: a soft desert breeze, small waves, a city
    hum far off and a few seabirds."""
    t = _amb_t()
    buf = amb_noise(2201, 120, 900) * (0.3 + 0.2 * loop_swell(t, 2)) + amb_noise(2202, 40, 300) * 0.12
    lap = amb_noise(2203, 300, 3000)
    for k in range(3):
        buf = _gust(buf, t, (k + 0.3) * AMB_SECONDS / 3.0, 1.2, lap, 0.2)
    for start in (2.6, 2.9, 8.4):
        put_wrap(buf, int(start * AMB_SR), chirp(0.25, 1400, 1800, 200, 16), 0.06)
    return buf


def amb_agra():
    """A garden at sunrise: a still calm, water trickling in the channel,
    morning birds and a rickshaw putt-putting by far away."""
    t = _amb_t()
    buf = amb_noise(2301, 900, 6000) * 0.12 + amb_noise(2302, 100, 600) * (0.12 + 0.06 * loop_swell(t, 2))
    for start in (0.8, 1.05, 1.3, 5.5, 5.8, 9.6, 9.85):
        put_wrap(buf, int(start * AMB_SR), chirp(0.14, 3000, 3600, 200, 25), 0.06)
    putt = np.sin(TAU * np.cumsum(95 + 10 * np.sin(TAU * 0.25 * t)) / AMB_SR) * (0.5 + 0.5 * np.sign(np.sin(TAU * 11 * t)))
    buf = _gust(buf, t, 7.5, 2.5, putt * amb_noise(2303, 80, 900), 0.3)
    return buf


def amb_mumbai():
    """A sea front at night: waves on the sea wall, a warm traffic hum, a
    breeze and people chatting far along the promenade. No horns."""
    t = _amb_t()
    buf = amb_noise(2401, 40, 350) * 0.32 + amb_noise(2402, 300, 1500) * (0.08 + 0.05 * loop_swell(t, 3))
    surf = amb_noise(2403, 250, 4500)
    for k in range(4):
        buf = _gust(buf, t, (k + 0.6) * AMB_SECONDS / 4.0, 1.4, surf, 0.3 if k % 2 else 0.24)
    return buf


def amb_rio():
    """A sunny beach front: surf rolling in, a happy crowd murmur, a
    vendor's whistle once and seabirds."""
    t = _amb_t()
    buf = amb_noise(2501, 200, 1500) * (0.15 + 0.05 * loop_swell(t, 2))
    surf = amb_noise(2502, 300, 5500)
    for k in range(4):
        buf = _gust(buf, t, (k + 0.1) * AMB_SECONDS / 4.0, 1.7, surf, 0.38 if k % 2 else 0.3)
    put_wrap(buf, int(5.3 * AMB_SR), chirp(0.3, 2600, 2700, 120, 30), 0.05)
    for start in (8.6, 8.95):
        put_wrap(buf, int(start * AMB_SR), chirp(0.25, 1300, 1700, 200, 18), 0.06)
    return buf


def amb_san_francisco():
    """A foggy morning on the bay: a cool wind, water lapping, gulls, a
    cable-car bell clanging once and a far-off foghorn."""
    t = _amb_t()
    buf = amb_noise(2601, 100, 800) * (0.25 + 0.15 * loop_swell(t, 1)) + amb_noise(2602, 300, 2500) * 0.06
    for start in (1.2, 1.5):
        put_wrap(buf, int(start * AMB_SR), chirp(0.3, 1500, 1200, 100, 12), 0.06)
    for k in range(3):
        put_wrap(buf, int((4.5 + k * 0.22) * AMB_SR), bell(AMB_SR, 1318.5, 0.5, decay=0.15, bright=0.6), 0.06)
    horn = np.sin(TAU * 98 * t) + 0.4 * np.sin(TAU * 196 * t)
    buf = _gust(buf, t, 9.0, 1.6, horn, 0.07)
    return buf


def amb_crowd(seed, dome):
    """An arena crowd (arena plan, A8): a big murmur that breathes, now and
    then a wave of claps and a happy whoop. Under a dome it is warmer and
    rounder, with a little echo."""
    t = np.arange(int(AMB_SECONDS * AMB_SR)) / AMB_SR
    buf = amb_noise(seed, 250, 1400 if dome else 2200) * (0.5 + 0.2 * loop_swell(t, 2))
    buf += amb_noise(seed + 1, 900, 3000) * 0.18 * loop_swell(t, 3, 0.3)
    r = rng(seed + 2)
    for centre in (2.5, 8.2):
        for start in r.uniform(centre - 0.8, centre + 0.8, 40):
            ln = int(0.018 * AMB_SR)
            clap = fft_filter(r.standard_normal(ln), AMB_SR, lo=1000, hi=5000, order=1) * np.hanning(ln)
            put_wrap(buf, int(start * AMB_SR), clap, 0.18)
    for start, f0, f1 in ((5.0, 500, 900), (10.6, 450, 820)):
        put_wrap(buf, int(start * AMB_SR), chirp(0.4, f0, f1, 20, 6), 0.1)
    if dome:
        echo = np.roll(buf, int(0.09 * AMB_SR)) * 0.35 + np.roll(buf, int(0.21 * AMB_SR)) * 0.18
        buf = fft_filter(buf + echo, AMB_SR, hi=2600, order=2)
    return buf


AMBIENT = [
    ("ambient_waves", amb_waves, -26.0),
    ("ambient_city", amb_city, -28.0),
    ("ambient_jungle", amb_jungle, -27.0),
    ("ambient_space", amb_space, -28.0),
    ("ambient_wind", amb_wind, -27.0),
    ("ambient_london", amb_london, -28.0),
    ("ambient_harbour", amb_harbour, -27.0),
    ("ambient_rain", amb_rain, -29.0),
    ("ambient_snow", amb_snow, -31.0),
    ("ambient_desert", amb_desert, -27.0),
    ("ambient_volcano", amb_volcano, -27.0),
    ("ambient_candy", amb_candy, -28.0),
    ("ambient_toy_room", amb_toy_room, -29.0),
    ("ambient_tokyo", amb_tokyo, -28.0),
    ("ambient_sydney", amb_sydney, -27.0),
    ("ambient_rome", amb_rome, -28.0),
    ("ambient_cairo", amb_cairo, -28.0),
    ("ambient_dino", amb_dino, -27.0),
    ("ambient_underwater", amb_underwater, -27.0),
    ("ambient_dubai", amb_dubai, -28.0),
    ("ambient_agra", amb_agra, -28.0),
    ("ambient_mumbai", amb_mumbai, -28.0),
    ("ambient_rio", amb_rio, -27.0),
    ("ambient_san_francisco", amb_san_francisco, -28.0),
    ("ambient_crowd", lambda: amb_crowd(1501, False), -25.0),
    ("ambient_crowd_dome", lambda: amb_crowd(1511, True), -25.0),
]


# ---------------------------------------------------------------- main

def seam_ok(x):
    """Wrap jump no bigger than the largest neighbouring jump near the seam."""
    d = np.abs(np.diff(x))
    wrap = abs(float(x[0] - x[-1]))
    near = max(float(d[:300].max()), float(d[-300:].max()))
    return wrap, near, wrap <= 1.5 * near + 1e-6


def main():
    entries = []
    fails = []
    data = {}

    # sound effects: engine first, it sets the peak ceiling for the rest
    engine_peak = None
    for sid, fn, loop, target in SFX:
        raw = fn()
        if not loop:
            raw = fades(raw, SFX_SR, 2.0)
        ceil = -3.0 if engine_peak is None else min(-3.0, engine_peak + 6.0 - 0.3)
        out = fit(raw / max(np.max(np.abs(raw)), 1e-9), target, ceil, lambda v: active_rms_db(v, SFX_SR))
        if not loop:
            out = fades(out, SFX_SR, 2.0)
        q = write_wav(OUT / "sfx" / f"{sid}.wav", out, SFX_SR, loop)
        if sid == "engine_loop":
            engine_peak = peak_db(q)
        data[sid] = (q, SFX_SR, loop, "sfx")

    # music
    for mid, fn, target in MUSIC:
        raw = fn()
        out = fit(raw / np.max(np.abs(raw)), target, -3.2, rms_db)
        q = write_wav(OUT / "music" / f"{mid}.wav", out, MUS_SR, True)
        data[mid] = (q, MUS_SR, True, "music")

    # world ambience loops
    for aid, fn, target in AMBIENT:
        raw = fn()
        out = fit(raw / np.max(np.abs(raw)), target, -9.0, rms_db)
        q = write_wav(OUT / "ambient" / f"{aid}.wav", out, AMB_SR, True)
        data[aid] = (q, AMB_SR, True, "ambient")

    # report and rules
    print(f"{'id':18s} {'sec':>6s} {'loop':>5s} {'peak':>7s} {'rms':>7s}  seam")
    for sid, (q, sr, loop, kind) in data.items():
        pk = peak_db(q)
        rm = active_rms_db(q, sr) if kind == "sfx" else rms_db(q)
        sec = len(q) / sr
        seam = ""
        if loop:
            wrap, near, ok = seam_ok(q)
            seam = f"wrap {wrap:.4f} / near {near:.4f} {'ok' if ok else 'CLICK'}"
            if not ok:
                fails.append(f"{sid}: loop seam jump {wrap:.4f} > neighbours {near:.4f}")
        print(f"{sid:18s} {sec:6.3f} {str(loop):>5s} {pk:7.2f} {rm:7.2f}  {seam}")
        entries.append({
            "id": sid,
            "path": f"assets/audio/{kind}/{sid}.wav",
            "seconds": round(sec, 4),
            "loop": loop,
            "peak_dbfs": round(pk, 2),
            "rms_dbfs": round(rm, 2),
        })
        if pk > -3.0 + 0.01:
            fails.append(f"{sid}: peak {pk:.2f} dBFS above -3")
        if kind == "sfx":
            lo = -30.0 if sid in QUIET else -21.0
            if not (lo <= rm <= -15.0):
                fails.append(f"{sid}: rms {rm:.2f} outside [{lo}, -15]")
            if pk > engine_peak + 6.0 + 0.01:
                fails.append(f"{sid}: peak {pk:.2f} more than 6 dB above engine_loop ({engine_peak:.2f})")
        elif kind == "ambient":
            # A bed under the engines and music: quiet, and no louder than -9.
            if not (-32.0 <= rm <= -22.0):
                fails.append(f"{sid}: rms {rm:.2f} outside [-32, -22]")
            if pk > -9.0 + 0.01:
                fails.append(f"{sid}: peak {pk:.2f} dBFS above -9")
        else:
            lo = -26.0 if sid.endswith("_layer") else -23.0
            if not (lo <= rm <= -17.0):
                fails.append(f"{sid}: rms {rm:.2f} outside [{lo}, -17]")

    exp = {"engine_loop": 1.0, "skid_loop": 0.8, "wind_loop": 2.0, "countdown_beep": 0.18, "go": 0.5, "lap": 0.5,
           "final_lap": 1.0, "finish_jingle": 2.9, "wall_bump": 0.25, "car_bump": 0.3,
           "reset_poof": 0.5, "boost": 0.8, "star": 0.35, "bonus_star": 0.7, "splash": 0.6,
           "boing": 0.5, "whoosh": 0.5, "land": 0.35, "ui_move": 0.06, "ui_select": 0.15,
           "ui_back": 0.15, "ui_join": 0.3, "ui_toggle": 0.08, "slider_tick": 0.04,
           "wrong_way": 0.5, "pause": 0.25, "unpause": 0.25,
           "big_engine_loop": 1.0, "jet_loop": 2.0, "boost_truck": 0.8, "boost_flyer": 0.7,
           "boost_jet": 0.8, "land_truck": 0.55, "land_flyer": 0.45, "land_jet": 0.3,
           "life_plane": 3.0, "life_splash": 0.7, "life_gull": 0.9,
           "crush": 0.55, "air_horn": 0.9, "cheer": 1.6}
    for sid, sec in exp.items():
        got = len(data[sid][0]) / SFX_SR
        if abs(got - sec) > 0.06 + 0.1 * sec:
            fails.append(f"{sid}: duration {got:.3f}s, expected about {sec}s")

    for main_id, layer_id in LAYERED:
        if len(data[main_id][0]) != len(data[layer_id][0]):
            fails.append(f"{main_id} and {layer_id} differ in length")
            continue
        mix = data[main_id][0] + data[layer_id][0]
        print(f"{main_id} + layer together: peak {peak_db(mix):.2f} dBFS, rms {rms_db(mix):.2f} dBFS")
        if peak_db(mix) > -3.0:
            fails.append(f"{main_id} + layer mix peak {peak_db(mix):.2f} dBFS above -3")
    lengths = [("music_menu", 100, 16), ("music_results", 120, 8)] + [(f"music_{t}", bpm, bars) for t, bpm, bars in RACING_THEMES]
    for mid, bpm, bars in lengths:
        want = int(round(bars * 4 * 60.0 / bpm * MUS_SR))
        if len(data[mid][0]) != want:
            fails.append(f"{mid}: {len(data[mid][0])} samples, expected {want}")

    (OUT / "manifest.json").write_text(json.dumps({"sounds": entries}, indent=2) + "\n")
    print(f"race samples: {len(data['music_race'][0])}, layer samples: {len(data['music_race_layer'][0])}")
    if fails:
        print("\nRULES BROKEN:")
        for f in fails:
            print("  -", f)
        return 1
    print("\nAll audio rules pass.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
