#!/usr/bin/env python3
"""Synthesises every JellyPebble sound effect and the music loop from scratch.

All audio is generated here (no samples, no third-party assets), so the game
ships with fully original sound. Output: assets/audio/*.wav (16-bit mono).
Run:  python3 tools/gen_audio.py
"""
import math, os, random, struct, wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
TAU = 2 * math.pi


def note(n):
    """MIDI note -> Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


def buf(seconds):
    return [0.0] * int(seconds * SR)


def add(dst, src, at=0.0, gain=1.0):
    o = int(at * SR)
    for i, v in enumerate(src):
        j = o + i
        if j < len(dst):
            dst[j] += v * gain


def env_ad(i, n, attack, decay_k):
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    return a * math.exp(-decay_k * t)


def bell(freq, dur, decay=6.0, partials=((1, 1.0), (2.0, 0.35), (3.01, 0.12)), attack=0.004):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        v = sum(a * math.sin(TAU * freq * m * t) * math.exp(-decay * m * 0.6 * t) for m, a in partials)
        out.append(v * env_ad(i, n, attack, decay * 0.4))
    return out


def sweep(f0, f1, dur, decay=18.0, attack=0.003, shape="sine"):
    n = int(dur * SR)
    out, ph = [], 0.0
    for i in range(n):
        f = f0 * (f1 / f0) ** (i / max(n - 1, 1))
        ph += TAU * f / SR
        s = math.sin(ph) if shape == "sine" else (math.sin(ph) + 0.25 * math.sin(2 * ph))
        out.append(s * env_ad(i, n, attack, decay))
    return out


def noise(dur, decay=20.0, lp=0.15, seed=1):
    rnd = random.Random(seed)
    n = int(dur * SR)
    out, y = [], 0.0
    for i in range(n):
        y += lp * (rnd.uniform(-1, 1) - y)
        out.append(y * env_ad(i, n, 0.002, decay))
    return out


def fade_edges(x, ms=4):
    k = int(ms / 1000 * SR)
    for i in range(min(k, len(x))):
        x[i] *= i / k
        x[-1 - i] *= i / k
    return x


def write(name, data, peak=0.85):
    m = max(1e-9, max(abs(v) for v in data))
    g = peak / m
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v * g)) * 32767)) for v in data))
    print(f"  {name}.wav  {len(data) / SR:.2f}s")


# ---------------------------------------------------------------- effects

def make_drop():
    x = buf(0.18)
    add(x, sweep(520, 240, 0.16, decay=22))
    add(x, noise(0.05, decay=60, lp=0.3, seed=3), gain=0.15)
    write("drop", fade_edges(x), 0.6)


# pentatonic ladder, one step per pebble level: bigger pebble = higher, richer chime
MERGE_NOTES = [72, 74, 76, 79, 81, 84, 86, 88, 91, 93]


def make_merges():
    for lvl in range(1, 11):
        f = note(MERGE_NOTES[lvl - 1])
        dur = 0.35 + lvl * 0.06
        x = buf(dur + 0.05)
        # soft "bloop" pop: upward pitch flick
        add(x, sweep(f * 0.35, f * 0.7, 0.07, decay=30), gain=0.6)
        rich = min(1.0, 0.15 + lvl * 0.08)
        add(x, bell(f, dur, decay=7.5 - lvl * 0.35,
                    partials=((1, 1.0), (2.0, 0.3 * rich + 0.1), (3.01, 0.15 * rich), (4.2, 0.06 * rich))), at=0.012)
        if lvl >= 6:  # sparkle octave for the big ones
            add(x, bell(f * 2, dur * 0.7, decay=9), at=0.05, gain=0.25)
        write(f"merge_{lvl}", fade_edges(x), 0.55 + lvl * 0.025)


def make_chain():
    x = buf(0.5)
    for k, n in enumerate([84, 88, 91]):
        add(x, bell(note(n), 0.3, decay=10), at=k * 0.06, gain=0.7)
    write("chain", fade_edges(x), 0.7)


def make_levelup():
    x = buf(1.0)
    for k, n in enumerate([79, 84, 88, 91, 96]):
        add(x, bell(note(n), 0.5, decay=6), at=k * 0.07, gain=0.6)
    add(x, noise(0.6, decay=5, lp=0.05, seed=9), at=0.1, gain=0.05)
    write("levelup", fade_edges(x), 0.75)


def make_click():
    x = buf(0.06)
    add(x, sweep(1100, 700, 0.05, decay=60))
    write("click", fade_edges(x), 0.35)


def make_coin():
    x = buf(0.32)
    add(x, bell(note(95), 0.15, decay=18, partials=((1, 1), (2.7, 0.3))), gain=0.7)
    add(x, bell(note(100), 0.25, decay=12, partials=((1, 1), (2.7, 0.3))), at=0.07)
    write("coin", fade_edges(x), 0.5)


def make_gameover():
    x = buf(1.3)
    for k, n in enumerate([72, 68, 65]):
        add(x, bell(note(n), 0.7, decay=4, partials=((1, 1), (2, 0.2))), at=k * 0.22, gain=0.8)
    add(x, sweep(220, 110, 0.9, decay=3), at=0.45, gain=0.25)
    write("gameover", fade_edges(x), 0.6)


def make_victory():
    x = buf(1.6)
    for k, n in enumerate([72, 76, 79, 84]):
        add(x, bell(note(n), 0.5, decay=6), at=k * 0.11, gain=0.7)
    for n in [72, 76, 79, 84, 88]:
        add(x, bell(note(n), 1.1, decay=2.6), at=0.48, gain=0.35)
    write("victory", fade_edges(x), 0.75)


def make_smash():
    x = buf(0.35)
    add(x, sweep(180, 60, 0.25, decay=14), gain=0.9)
    add(x, noise(0.25, decay=16, lp=0.35, seed=5), gain=0.5)
    write("smash", fade_edges(x), 0.7)


def make_booster():
    x = buf(0.6)
    add(x, noise(0.45, decay=4, lp=0.08, seed=7), gain=0.5)
    add(x, sweep(300, 1200, 0.4, decay=5), gain=0.25)
    add(x, bell(note(91), 0.3, decay=10), at=0.32, gain=0.6)
    write("booster", fade_edges(x), 0.6)


# ---------------------------------------------------------------- music

def make_music():
    """Soft 8-bar loop: pad chords + pentatonic plucks + bass, 84 BPM."""
    bpm = 84
    beat = 60 / bpm
    bars = 8
    total = bars * 4 * beat
    x = buf(total + 2.0)  # tail wraps to the start for a seamless loop
    chords = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]  # C Am F G
    rnd = random.Random(42)
    penta = [72, 74, 76, 79, 81, 84]
    for bar in range(bars):
        ch = chords[(bar // 2) % 4]
        t0 = bar * 4 * beat
        if bar % 2 == 0:
            # pad: slow attack sines, slightly detuned
            dur = 8 * beat
            n = int(dur * SR)
            for m in ch:
                f = note(m)
                pad = []
                for i in range(n):
                    t = i / SR
                    a = min(1.0, t / 1.2) * min(1.0, (dur - t) / 1.0)
                    pad.append(a * (math.sin(TAU * f * t) + 0.5 * math.sin(TAU * f * 1.003 * t)))
                add(x, pad, at=t0, gain=0.05)
            # bass
            add(x, bell(note(ch[0] - 24), 3.2, decay=1.1, partials=((1, 1), (2, 0.25))), at=t0, gain=0.22)
            add(x, bell(note(ch[0] - 24), 3.0, decay=1.1, partials=((1, 1), (2, 0.25))), at=t0 + 4 * beat, gain=0.18)
        # plucks on eighth notes, sparse and chord-aware
        for e in range(8):
            if rnd.random() < 0.55:
                choices = [p for p in penta if (p % 12) in [c % 12 for c in ch]] or penta
                n_ = rnd.choice(choices)
                add(x, bell(note(n_), 0.6, decay=7, partials=((1, 1), (2, 0.2))), at=t0 + e * beat / 2,
                    gain=0.09 + rnd.random() * 0.05)
    loop_n = int(total * SR)
    for i in range(len(x) - loop_n):  # wrap tail
        x[i] += x[loop_n + i]
    x = x[:loop_n]
    write("music_loop", x, 0.5)


if __name__ == "__main__":
    make_drop(); make_merges(); make_chain(); make_levelup(); make_click(); make_coin()
    make_gameover(); make_victory(); make_smash(); make_booster(); make_music()
