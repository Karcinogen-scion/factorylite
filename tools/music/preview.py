"""Render a listening preview of the adaptive ensemble: the piano pulse alone,
then one instrument joining per loop, as if flying toward a growing factory.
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
    wav = os.path.join(tmp, "%s_%d.wav" % (layer, v))
    subprocess.run(["sox", os.path.join(MUSIC, "%s_%d.ogg" % (layer, v)), "-r", str(SR), "-c", "2", wav], check=True)
    with wave.open(wav, "rb") as w:
        d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
    return d.reshape(-1, 2)


def main():
    out = sys.argv[1]
    v = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    with tempfile.TemporaryDirectory() as tmp:
        loops = {l: load(l, v, tmp) for l in ORDER}
        L = len(loops[ORDER[0]])
        sections = len(ORDER) + 1                 # one loop per new instrument + a final full loop
        mix = np.zeros((L * sections, 2), np.float32)
        fade = int(0.7 * SR)
        for i, layer in enumerate(ORDER):
            track = np.tile(loops[layer], (sections, 1)) * GAIN[layer]
            env = np.zeros(len(track), np.float32)
            start = i * L
            env[start:] = 1
            env[start:start + fade] = np.linspace(0, 1, fade)          # fade in as you approach
            mix += track * env[:, None]
        # gentle fade-out over the last loop
        tail = L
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
