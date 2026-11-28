"""Render a listening preview of the adaptive ensemble: the cello alone, then one
instrument joining every half loop, as if flying toward a growing factory, then
dusk: the whole ensemble crossfades into the night arrangement.
Uses the same loops and gains as the game.

  python3 tools/music/preview.py out.mp3 [variant]
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MUSIC = os.environ.get("FL_MUSIC", os.path.join(ROOT, "assets", "music"))
SR = 22050
import re

# mix levels: read from the game's own music data so the preview always matches
with open(os.path.join(MUSIC, "music.lua")) as _f:
    GAIN = {m.group(1): float(m.group(2)) for m in re.finditer(r'id = "(\w+)", gain = ([\d.]+)', _f.read())}
# build-up order: the beat carrier alone first, then one instrument per loop
PREFERRED = ["pulse", "piano", "core", "low", "bass", "marimba", "drill", "belt", "lead"]
ORDER = [l for l in PREFERRED if l in GAIN]


def load(layer, v, tmp):
    wav = os.path.join(tmp, "%s_%s.wav" % (layer, v))
    subprocess.run(["sox", os.path.join(MUSIC, "%s_%s.ogg" % (layer, v)), "-r", str(SR), "-c", "2", wav], check=True)
    with wave.open(wav, "rb") as w:
        d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
    return d.reshape(-1, 2)


def main():
    out = sys.argv[1]
    v = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    with tempfile.TemporaryDirectory() as tmp:
        day = {l: load(l, v, tmp) for l in ORDER}
        night = {l: load(l, "n%d" % v, tmp) for l in ORDER}
        L = len(day[ORDER[0]])
        half = L // 2
        build = half * len(ORDER)                    # one instrument per half loop
        total = build + L + int(L * 1.5)              # ...a full loop of everything, then night
        reps = total // L + 2
        mix = np.zeros((total, 2), np.float32)
        fade = int(0.7 * SR)
        dusk0, dusk1 = build + L, build + L + int(8 * SR)
        k = np.clip((np.arange(total) - dusk0) / (dusk1 - dusk0), 0, 1)
        dayW, nightW = np.cos(k * np.pi / 2), np.sin(k * np.pi / 2)
        for i, layer in enumerate(ORDER):
            env = np.zeros(total, np.float32)
            start = i * half
            env[start:] = 1
            env[start:start + fade] = np.linspace(0, 1, fade)
            d = np.tile(day[layer], (reps, 1))[:total] * GAIN[layer]
            n = np.tile(night[layer], (reps, 1))[:total] * GAIN[layer]
            mix += (d * dayW[:, None] + n * nightW[:, None]) * env[:, None]
        tail = int(4 * SR)
        mix[-tail:] *= np.linspace(1, 0, tail)[:, None]
        peak = float(np.max(np.abs(mix))) or 1
        mix *= 0.9 / peak
        wav = os.path.join(tmp, "preview.wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((mix * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-b:a", "128k", out], check=True)
    print("preview:", out, "%.0f s" % (len(mix) / SR))


if __name__ == "__main__":
    main()
