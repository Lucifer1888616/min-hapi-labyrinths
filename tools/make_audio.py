#!/usr/bin/env python3
"""Synthesises every song and sound effect. All material is original; nothing is sampled.
Needs numpy and ffmpeg. Deterministic."""
import pathlib, subprocess, wave
import numpy as np

SR = 32000
ROOT = pathlib.Path(__file__).resolve().parent.parent / "assets"
rng = np.random.default_rng(7)

# Scales, in semitones from the root.
HIJAZ = [0, 1, 4, 5, 7, 8, 10]      # the "Egyptian" colour
HARM = [0, 2, 3, 5, 7, 8, 11]
MAJP = [0, 2, 4, 7, 9]
PHRY = [0, 1, 3, 5, 7, 8, 10]

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def deg(root, scale, d): return root + 12 * (d // len(scale)) + scale[d % len(scale)]
def t_(n): return np.arange(n) / SR

def env(n, a=0.005, r=0.05, hold=1.0, decay=0.0):
    e = np.full(n, hold)
    if decay: e *= np.exp(-t_(n) * decay)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] *= np.linspace(0, 1, min(na, n))[:n]
    e[-nr:] *= np.linspace(1, 0, min(nr, n))[-n:]
    return e

def saw(f, n, phase=0.0): return 2 * ((t_(n) * f + phase) % 1) - 1
def sq(f, n, duty=0.5): return np.where((t_(n) * f) % 1 < duty, 1.0, -1.0)
def sine(f, n): return np.sin(2 * np.pi * f * t_(n))

def lp(x, cut):
    """One-pole low-pass."""
    k = 1 - np.exp(-2 * np.pi * cut / SR)
    y = np.empty_like(x); v = 0.0
    for i, s in enumerate(x.tolist()):
        v += k * (s - v); y[i] = v
    return y

def kick(n=int(.22 * SR)):
    f = 120 * np.exp(-t_(n) * 22) + 42
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, .001, .03, decay=12)

def snare(n=int(.18 * SR)):
    noise = rng.uniform(-1, 1, n)
    noise -= lp(noise, 1400)
    return (noise * 0.8 + sine(186, n) * 0.5) * env(n, .001, .02, decay=22)

def hat(open_=False):
    n = int((.14 if open_ else .045) * SR)
    x = rng.uniform(-1, 1, n)
    x -= lp(x, 5200)
    return x * env(n, .001, .01, decay=18 if open_ else 70)

def tom(f, n=int(.2 * SR)):
    fr = f * (1 + 0.6 * np.exp(-t_(n) * 30))
    return (np.sin(2 * np.pi * np.cumsum(fr) / SR) + rng.uniform(-.2, .2, n) * np.exp(-t_(n) * 60)) * env(n, .001, .02, decay=14)

def pluck(m, dur):
    """Karplus-Strong string: the oud / harp voice."""
    n = int(dur * SR); p = max(2, int(SR / hz(m)))
    buf = list(lp(rng.uniform(-1, 1, p), 4200))
    out = np.empty(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = 0.497 * (v + buf[(i + 1) % p])
    return out * env(n, .001, .03)

def flute(m, dur):
    n = int(dur * SR); f = hz(m)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t_(n)) * np.clip(t_(n) * 3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    breath = lp(rng.uniform(-1, 1, n), 2500) * 0.18
    return (np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph) + breath) * env(n, .05, .09)

def pad(notes, dur):
    n = int(dur * SR); out = np.zeros(n)
    for m in notes:
        for det in (-0.09, 0.0, 0.08):
            out += saw(hz(m + det), n, rng.random())
    return lp(out / (len(notes) * 2), 1500) * env(n, .35, .5)

def bass(m, dur, grit=False):
    n = int(dur * SR); f = hz(m)
    x = sine(f, n) + 0.4 * lp(sq(f, n, .35), 900 if grit else 450)
    if grit: x = np.tanh(x * 2.6)
    return x * env(n, .004, .02, decay=2.0)

def bell(m, dur):
    n = int(dur * SR); f = hz(m)
    return (sine(f, n) + .5 * sine(f * 2.76, n) * np.exp(-t_(n) * 6) + .25 * sine(f * 5.4, n) * np.exp(-t_(n) * 12)) * env(n, .002, .05, decay=4)

class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.x = np.zeros((self.n, 2))
    def add(self, sig, at, vol=1.0, pan=0.0):
        """Adds, wrapping tails round to the start so the loop is seamless."""
        i = int(at * SR) % self.n
        l, r = vol * np.sqrt((1 - pan) / 2), vol * np.sqrt((1 + pan) / 2)
        first = min(len(sig), self.n - i)
        self.x[i:i + first, 0] += sig[:first] * l
        self.x[i:i + first, 1] += sig[:first] * r
        rest = sig[first:first + self.n]
        self.x[:len(rest), 0] += rest * l
        self.x[:len(rest), 1] += rest * r
    def echo(self, delay, gain):
        self.x += np.roll(self.x[:, ::-1], int(delay * SR), axis=0) * gain

def write(path, x):
    x = x / max(1e-9, np.abs(x).max()) * 0.85
    path.parent.mkdir(parents=True, exist_ok=True)
    wav = path.with_suffix(".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if path.suffix == ".ogg":
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", str(path)], check=True)
        wav.unlink()

def song(name, bpm, bars, root, scale, prog, drums, lead="pluck", bass_pat=None, lead_vol=.45, pad_vol=.28, seed=1, arp=False):
    r = np.random.default_rng(seed)
    beat = 60 / bpm; bar = beat * 4; m = Mix(bar * bars)
    # A two-bar motif, repeated and answered, so the tune is memorable.
    def motif():
        out, pos, d = [], 0.0, int(r.integers(0, 5))
        while pos < 8 - 1e-9:
            length = float(r.choice([.5, .5, .5, 1.0, 1.5]))
            length = min(length, 8 - pos)
            if r.random() > .16: out.append((pos, length, d))
            d = int(np.clip(d + r.choice([-2, -1, -1, 1, 1, 2, 3, -3]), -2, 9))
            pos += length
        return out
    a, b = motif(), motif()
    for i in range(bars):
        start = i * bar; chord = prog[i % len(prog)]
        notes = [deg(root, scale, chord + k) for k in (0, 2, 4)]
        m.add(pad(notes, bar * 1.05), start, pad_vol, -0.2)
        for step, ch in enumerate(drums["k"]):
            at = start + step * beat / 4
            if ch == "x": m.add(kick(), at, .9)
            if drums["s"][step] == "x": m.add(snare(), at, .55, .05)
            if drums["s"][step] == "g": m.add(snare(), at, .18, -.1)
            h = drums["h"][step]
            if h in "xo": m.add(hat(h == "o"), at, .22, .35)
            if drums.get("t", "." * 16)[step] != ".": m.add(tom(95 if drums["t"][step] == "l" else 150), at, .45, -.35)
        for step, ch in enumerate(bass_pat or "x.....x...x.....") :
            if ch != ".":
                off = {"x": 0, "o": 12, "f": 7}[ch]
                m.add(bass(deg(root - 24, scale, chord) + off, beat * .45, grit=bpm >= 160), start + step * beat / 4, .55)
        if arp:
            for step in range(8):
                m.add(bell(notes[step % 3] + 12, beat * .6), start + step * beat / 2, .09, .5 if step % 2 else -.5)
        # Melody enters after an intro, rests now and then.
        if i >= 2 and i % 2 == 0:
            tune = a if (i // 4) % 2 == 0 else b
            for pos, length, d in tune:
                note = deg(root + 12, scale, d + chord if pos % 4 == 0 else d)
                dur = length * beat
                sig = {"pluck": lambda: pluck(note, dur + .25), "flute": lambda: flute(note, dur * .95), "bell": lambda: bell(note + 12, dur + .4)}[lead]()
                m.add(sig, start + pos * beat, lead_vol, 0.15)
    m.echo(beat * .75, .16)
    write(ROOT / "music" / f"{name}.ogg", m.x)
    print("music", name, f"{bar * bars:.1f}s")

BREAK = {"k": "x.........x..x..", "s": "....x..g.g..x..g", "h": "x.x.x.x.x.x.x.o."}
HOUSE = {"k": "x...x...x...x...", "s": "....x.......x...", "h": "..o...o...o...o.", "t": "...h......l..h.."}
JUNGLE = {"k": "x.x.......xx....", "s": "....x..x.x..x..x", "h": "xxxxxxxxxxxxxxxo"}
DNB = {"k": "x.........x.....", "s": "....x.......x...", "h": "x.xxx.x.x.xxx.xx", "t": "..............l."}
FRAME = {"k": "x.......x.......", "s": "................", "h": "....x.......x...", "t": "......h.....l.h."}

song("title", 92, 16, 52, HIJAZ, [0, 0, 1, 0, 5, 5, 1, 0], FRAME, "flute", "x...............", .5, .4, 3, True)
song("sanctuary", 138, 24, 52, HIJAZ, [0, 0, 1, 1, 3, 3, 1, 0], BREAK, "pluck", "x..x..o...x..f..", .5, .22, 11)
song("temple", 126, 24, 50, HARM, [0, 5, 3, 4], HOUSE, "pluck", "x.o.x.o.x.o.f.o.", .45, .24, 5)
song("garden", 124, 24, 55, MAJP, [0, 3, 1, 4], HOUSE, "flute", "..x...o...x...f.", .42, .25, 9, True)
song("sanctum", 166, 32, 49, PHRY, [0, 0, 1, 0], JUNGLE, "bell", "x.......x..x....", .3, .42, 21)
song("boss", 172, 32, 40 + 12, HARM, [0, 0, 1, 0, 0, 0, 5, 4], DNB, "pluck", "x.x.o.x.x.x.f.x.", .4, .2, 33)

# Victory jingle.
m = Mix(3.6)
for i, d in enumerate([0, 2, 4, 7, 4, 7, 9]):
    m.add(pluck(deg(64, HIJAZ, d), 1.2), i * .16, .6, -.2)
    m.add(bell(deg(76, HIJAZ, d), 1.0), i * .16, .25, .3)
m.add(pad([52, 56, 59, 64], 2.2), 1.1, .6)
m.echo(.22, .2)
m.x *= env(m.n, .001, .4)[:, None]
write(ROOT / "music" / "victory.ogg", m.x)

def sfx(name, x): write(ROOT / "sounds" / f"{name}.wav", x)
def sweep(f0, f1, dur, wave_=np.sin, decay=3.0):
    n = int(dur * SR); f = np.linspace(f0, f1, n)
    return wave_(2 * np.pi * np.cumsum(f) / SR) * env(n, .003, .03, decay=decay)
def seq(parts, gap):
    n = int(gap * SR); out = np.zeros(n * len(parts) + max(map(len, parts)))
    for i, p in enumerate(parts): out[i * n:i * n + len(p)] += p
    return out
soft_sq = lambda p: np.tanh(np.sin(p) * 3)

sfx("spark", bell(88, .09) * .35)
sfx("ankh", seq([bell(deg(72, HIJAZ, d), .35) for d in (0, 2, 4, 7, 9)], .06))
sfx("eat", sweep(260, 1500, .22, soft_sq) * .6)
sfx("death", seq([sweep(700 - i * 90, 560 - i * 90, .13, soft_sq) for i in range(6)], .11))
sfx("push", lp(rng.uniform(-1, 1, int(.22 * SR)), 500) * env(int(.22 * SR), .02, .06))
sfx("gate", seq([tom(70, int(.3 * SR)), bell(64, .5) * .5, bell(71, .6) * .5], .12))
sfx("teleport", sweep(1800, 200, .35) + sweep(400, 2400, .35) * .6)
sfx("shrine", seq([flute(deg(67, HIJAZ, d), .3) for d in (0, 4, 7)], .14))
sfx("item", seq([bell(84, .2), bell(91, .3)], .07))
sfx("cage", seq([hat(True), bell(79, .3), bell(83, .3), bell(86, .5)], .07))
sfx("shield", sweep(1200, 300, .3, soft_sq) * .5 + hat(True)[0] * 0)
sfx("exit", seq([pad([64 + k, 68 + k, 71 + k], .5) for k in (0, 5, 12)], .18))
sfx("phase", sweep(200, 900, .25) * sine(37, int(.25 * SR)))
sfx("telegraph", sweep(150, 320, .5, soft_sq, 0.5))
sfx("charge", lp(rng.uniform(-1, 1, int(.5 * SR)), 900) * env(int(.5 * SR), .05, .2) + sweep(120, 80, .5) * .5)
sfx("stun", seq([bell(60, .6), bell(67, .6), bell(72, .8)], .05))
sfx("thud", kick() + lp(rng.uniform(-1, 1, int(.22 * SR)), 300) * env(int(.22 * SR)))
sfx("move", bell(76, .07) * .5)
sfx("select", seq([bell(76, .12), bell(83, .18)], .05))
sfx("back", seq([bell(76, .1), bell(69, .16)], .05))
sfx("denied", sweep(180, 120, .2, soft_sq) * .5)
sfx("voice_khepru", seq([sweep(500, 900, .09), sweep(900, 650, .11), sweep(700, 1100, .08)], .09) * .7)
sfx("voice_goddess", pad([64, 71, 76], .7))
sfx("ready", seq([pluck(64, .3), pluck(68, .3), pluck(71, .3), pluck(76, .6)], .12))
print("effects done")
