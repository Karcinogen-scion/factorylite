"""Listening previews for new layers (D99). Uses the game's loops and gains.

  python3 tools/music/preview_layers.py buildup out.mp3
      the base ensemble (cello, Core pad, piano, melody) for a loop, then each new
      layer joins for a loop (Farm, Power, Garden, Ruins), then dusk: night arrangement.
  python3 tools/music/preview_layers.py minor out.mp3
      the whole ensemble flying toward the Blight and back: a loop in major, a slow
      crossfade into the minor version for a loop, back to major; then the same at night.
  python3 tools/music/preview_layers.py variants <layer> out.mp3
      cello + Core pad, with <layer> on top cycling through its 5 variants
      (half a loop each: v0's A section, v1's B section, ...), then the same at night.
"""
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.environ.get("FL_MUSIC", os.path.join(ROOT, "assets", "music"))
SR = 22050
with open(os.path.join(MUSIC, "music.lua")) as _f:
    GAIN = {m.group(1): float(m.group(2)) for m in re.finditer(r'id = "(\w+)", gain = ([\d.]+)', _f.read())}
_cache = {}


def load(name, tmp):
    if name not in _cache:
        wav = os.path.join(tmp, name + ".wav")
        subprocess.run(["sox", os.path.join(MUSIC, name + ".ogg"), "-r", str(SR), "-c", "2", wav], check=True)
        with wave.open(wav, "rb") as w:
            d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        _cache[name] = d.reshape(-1, 2)
    return _cache[name]


def tiled(x, total):
    return np.tile(x, (total // len(x) + 2, 1))[:total]


def ramp(total, start, fade):
    env = np.zeros(total, np.float32)
    env[start:] = 1
    env[start:start + fade] = np.linspace(0, 1, min(fade, total - start))
    return env


def write(mix, out, tmp):
    tail = int(3 * SR)
    mix[-tail:] *= np.linspace(1, 0, tail)[:, None]
    mix *= 0.9 / (float(np.max(np.abs(mix))) or 1)
    wav = os.path.join(tmp, "p.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((mix * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-b:a", "128k", out], check=True)
    print("preview:", out, "%.0f s" % (len(mix) / SR))


def buildup(out, tmp):
    base, new = ["pulse", "core", "low", "lead"], ["farm", "power", "garden", "ruins"]
    L = len(load("pulse_0", tmp))
    total = L * (1 + len(new)) + L + int(L * 0.75)
    dusk0, dusk1 = L * (1 + len(new)), L * (1 + len(new)) + int(8 * SR)
    k = np.clip((np.arange(total) - dusk0) / (dusk1 - dusk0), 0, 1)
    dayW, nightW = np.cos(k * np.pi / 2)[:, None], np.sin(k * np.pi / 2)[:, None]
    mix = np.zeros((total, 2), np.float32)
    for i, layer in enumerate(base + new):
        start = 0 if layer in base else L * (1 + new.index(layer))
        env = ramp(total, start, int(0.7 * SR))[:, None]
        d, n = tiled(load(layer + "_0", tmp), total), tiled(load(layer + "_n0", tmp), total)
        mix += (d * dayW + n * nightW) * env * GAIN[layer]
    write(mix, out, tmp)


def variants(layer, out, tmp):
    L = len(load("pulse_0", tmp))
    half = L // 2
    total = half * 10                       # 5 variants by day, then 5 at night
    mix = np.zeros((total, 2), np.float32)
    for i in range(10):
        v, night = i % 5, i >= 5
        a, b = i * half, (i + 1) * half
        sfx = "n%d" % v if night else "%d" % v
        for base in ("pulse", "core"):
            mix[a:b] += tiled(load(base + ("_n0" if night else "_0"), tmp), total)[a:b] * GAIN[base] * 0.8
        mix[a:b] += tiled(load("%s_%s" % (layer, sfx), tmp), total)[a:b] * GAIN[layer]
    write(mix, out, tmp)


def minor(out, tmp):
    layers = ["pulse", "core", "lead", "low", "marimba", "drill", "belt", "farm", "power", "garden", "ruins"]
    L = len(load("pulse_0", tmp))
    total = L * 6
    t = np.arange(total)
    fade = 6 * SR                                   # the game's minor fade takes about 3 s; slower here to hear it
    def ramp_at(a, b):
        return np.clip((t - a) / (b - a), 0, 1)
    mk = ramp_at(L, L + fade) - ramp_at(2 * L, 2 * L + fade) + ramp_at(4 * L, 4 * L + fade) - ramp_at(5 * L, 5 * L + fade)
    nk = ramp_at(3 * L - fade, 3 * L)               # dusk between the two halves
    dW, nW = np.cos(nk * np.pi / 2)[:, None], np.sin(nk * np.pi / 2)[:, None]
    jW, iW = np.cos(mk * np.pi / 2)[:, None], np.sin(mk * np.pi / 2)[:, None]
    mix = np.zeros((total, 2), np.float32)
    for layer in layers:
        g = GAIN[layer] * (0.6 if layer in ("belt", "drill") else 1)
        d, n = tiled(load(layer + "_0", tmp), total), tiled(load(layer + "_n0", tmp), total)
        if os.path.exists(os.path.join(MUSIC, layer + "_m0.ogg")):
            md, mn = tiled(load(layer + "_m0", tmp), total), tiled(load(layer + "_mn0", tmp), total)
            mix += (d * dW * jW + n * nW * jW + md * dW * iW + mn * nW * iW) * g
        else:
            mix += (d * dW + n * nW) * g
    write(mix, out, tmp)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        if sys.argv[1] == "buildup":
            buildup(sys.argv[2], tmp)
        elif sys.argv[1] == "minor":
            minor(sys.argv[2], tmp)
        else:
            variants(sys.argv[2], sys.argv[3], tmp)
