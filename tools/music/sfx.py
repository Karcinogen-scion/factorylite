"""Synthesise the sound effects (docs/MUSIC.md). Pitched sounds are tuned to
D major so the factory never clashes with the music.

Output: assets/sfx/<name>.ogg (mono, 22050 Hz) + assets/sfx/sfx.lua
Run from the repo root:  python3 tools/music/sfx.py
"""
import os
import subprocess
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx")
TMP = os.environ.get("FL_TMP", "/tmp/fl_music")
SR = 22050
rng = np.random.default_rng(7)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def env(n, attack, decay_tau):
    a = max(1, int(attack * SR))
    e = np.exp(-np.arange(n) / (decay_tau * SR))
    e[:a] *= np.linspace(0, 1, a)
    return e


def lowpass(x, cutoff):
    """One-pole low-pass (cutoff may be an array for sweeps)."""
    y = np.zeros_like(x)
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    acc = 0.0
    for i in range(len(x)):
        a = 1 - np.exp(-2 * np.pi * c[i] / SR)
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def pluck(midi, dur=0.6, bright=0.5):
    """Karplus-Strong plucked string: soft, kalimba-ish."""
    n = int(dur * SR)
    period = int(SR / hz(midi))
    buf = rng.uniform(-1, 1, period) * 0.5
    buf = lowpass(buf, 4000 * bright + 500)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        j = i % period
        buf[j] = 0.5 * (buf[j] + buf[(j + 1) % period]) * 0.996
    return out * env(n, 0.002, dur / 3)


def bell(midi, dur=0.8, ratio=3.5, index=1.6):
    """Two-operator FM bell."""
    tt = t(dur)
    f = hz(midi)
    e = env(len(tt), 0.003, dur / 4)
    mod = np.sin(2 * np.pi * f * ratio * tt) * index * e
    return np.sin(2 * np.pi * f * tt + mod) * e


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR))


def seq(*parts, gap=0.0):
    """Concatenate with optional overlap (negative gap)."""
    out = np.zeros(0)
    for p in parts:
        if gap < 0 and len(out):
            ov = min(int(-gap * SR), len(out), len(p))
            out[-ov:] += p[:ov]
            out = np.concatenate([out, p[ov:]])
        else:
            out = np.concatenate([out, np.zeros(max(0, int(gap * SR))), p])
    return out


SOUNDS = {
    # building
    "place":  lambda: seq(pluck(81, 0.35), pluck(86, 0.5), gap=-0.28) * 0.8,          # A5 -> D6 bloom
    "remove": lambda: seq(pluck(86, 0.3, 0.3), pluck(81, 0.4, 0.3), gap=-0.24) * 0.6,
    "paint":  lambda: lowpass(noise(0.025), 3000) * env(int(0.025 * SR), 0.001, 0.006) * 0.9,
    "rotate": lambda: pluck(78, 0.18, 0.7) * 0.6,                                      # F#5
    # factory
    "suck":   lambda: lowpass(noise(0.14), np.linspace(400, 3500, int(0.14 * SR))) * env(int(0.14 * SR), 0.06, 0.05) * 1.2,
    "spit":   lambda: np.sin(2 * np.pi * np.cumsum(np.linspace(700, 220, int(0.06 * SR))) / SR) * env(int(0.06 * SR), 0.001, 0.02) * 0.7,
    "mine":   lambda: (lowpass(noise(0.08), 1800) * 0.8 + np.sin(2 * np.pi * 110 * t(0.08)) * 0.5) * env(int(0.08 * SR), 0.001, 0.02),
    "kit":    lambda: seq(bell(86, 0.4), bell(93, 0.4), bell(98, 0.7), gap=-0.3) * 0.5,  # D6 A6 D7: root-5th-octave fits any chord
    # one bell note: crafting kits in a row plays a melody of these, stepping
    # through root / 5th / octave of the chord playing (playtest: a tune, not noise)
    "note":   lambda: bell(86, 0.55) * 0.5,                                             # D6
    # ui
    "ui_move":   lambda: np.sin(2 * np.pi * 1760 * t(0.02)) * env(int(0.02 * SR), 0.001, 0.005) * 0.35,
    "ui_select": lambda: seq(pluck(88, 0.12), pluck(93, 0.25), gap=-0.08) * 0.55,      # E6 -> A6
    "ui_back":   lambda: seq(pluck(88, 0.12, 0.3), pluck(81, 0.2, 0.3), gap=-0.08) * 0.5,
    "error":     lambda: lowpass(np.sign(np.sin(2 * np.pi * 147 * t(0.16))), 900) * env(int(0.16 * SR), 0.002, 0.05) * 0.35,
    # threats
    "laser":  lambda: np.sin(2 * np.pi * np.cumsum(np.linspace(1800, 900, int(0.09 * SR))) / SR) * env(int(0.09 * SR), 0.001, 0.03) * 0.45,
    "hit":    lambda: (lowpass(noise(0.09), 900) + np.sin(2 * np.pi * 90 * t(0.09)) * 0.6) * env(int(0.09 * SR), 0.001, 0.025) * 0.8,
    "pop":    lambda: seq(pluck(81, 0.12, 0.8), pluck(86, 0.25, 0.6), gap=-0.08) * 0.6,                # A5 -> D6: a happy pop
    "throw":  lambda: lowpass(noise(0.06), np.linspace(2500, 600, int(0.06 * SR))) * env(int(0.06 * SR), 0.002, 0.02) * 0.9,
    # research
    "research":  lambda: seq(bell(86, 0.5), bell(90, 0.5), bell(93, 0.5), bell(98, 1.0), gap=-0.38) * 0.42,   # D F# A D
    "victory":   lambda: seq(seq(pluck(74, 0.3), pluck(78, 0.3), pluck(81, 0.3), gap=-0.18),                    # D F# A, then
                         seq(bell(86, 1.8), bell(90, 1.8, 2.0, 1.0), bell(93, 2.0), gap=-1.7) * 0.8,           # a D-major bloom
                         gap=-0.05) * 0.6,
    # day / night
    "nightfall": lambda: seq(bell(62, 1.6, 2.0, 0.8), bell(65, 1.6, 2.0, 0.8), bell(69, 2.0, 2.0, 0.8), gap=-1.2) * 0.35,  # D F A
    "daybreak":  lambda: seq(bell(74, 1.0), bell(78, 1.0), bell(81, 1.4), gap=-0.75) * 0.35,                            # D F# A
}


def write(name, x):
    os.makedirs(TMP, exist_ok=True)
    x = np.asarray(x, dtype=float)
    peak = np.max(np.abs(x)) or 1
    if peak > 0.98:
        x = x * (0.98 / peak)
    x = np.concatenate([x, np.zeros(int(0.02 * SR))])      # tiny tail of silence
    wav = os.path.join(TMP, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["oggenc", "-Q", "-q", "4", "-o", os.path.join(OUT, name + ".ogg"), wav], check=True)
    return len(x) / SR


def main():
    os.makedirs(OUT, exist_ok=True)
    lengths = {}
    for name, make in SOUNDS.items():
        lengths[name] = write(name, make())
    with open(os.path.join(OUT, "sfx.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/sfx.py: name -> length in seconds\nreturn {\n")
        for k in sorted(lengths):
            f.write('  %s = %.3f,\n' % (k, lengths[k]))
        f.write("}\n")
    print("%d sounds -> assets/sfx/" % len(lengths))


if __name__ == "__main__":
    main()
