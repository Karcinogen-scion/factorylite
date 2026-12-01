"""Side-by-side previews: a part as it's recorded now (FluidR3 loops) against the same
notes played from MuseScore General samples the way the sequenced engine plays them
(nearest recorded note pitched, soft release, a little room). Only the compared part
changes; the cello and Core pad underneath are the same recorded loops in both.

  python3 tools/music/compare.py garden  out_dir     Garden layer (glockenspiel / kalimba)
  python3 tools/music/compare.py ehorn   out_dir     the English horn trial (Ruins and Core parts)
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402
import sampler as S  # noqa: E402

SR = C.SR                                   # 22050, like the loops
MUSIC = os.path.join(C.ROOT, "assets", "music")
LOOP = C.LOOP_SAMPLES
HALF = LOOP // 2
EXTRA = {"glock": dict(program=9, hold=1.2, release=0.4), "kalimba": dict(program=108, hold=1.2, release=0.35),
         "ehorn": dict(program=69, hold=2.0, release=0.35)}


def read(path):
    with tempfile.TemporaryDirectory() as t:
        wav = os.path.join(t, "x.wav")
        subprocess.run(["sox", path, "-r", str(SR), "-c", "2", "-b", "16", wav], check=True)
        with wave.open(wav, "rb") as w:
            return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32).reshape(-1, 2) / 32768


def bank_for(inst, notes, tmp):
    S.INSTRUMENTS.update(EXTRA)
    lo, hi = min(notes), max(notes)
    keys = list(range(lo - 1, hi + S.STEP, S.STEP))
    out = {}
    for k in keys:
        x = S.render_note(inst, k, os.path.join(tmp, "%s_%d" % (inst, k)))
        # to the loops' sample rate
        idx = np.arange(0, len(x), S.SR / SR)
        out[k] = np.interp(idx, np.arange(len(x)), x).astype(np.float32)
    return out


def play(events, inst, bank):
    """The part as the sequenced engine plays it, one 16-bar loop (tails wrap)."""
    rel = EXTRA[inst]["release"]
    spe = 60 / C.EIGHTH_BPM
    out = np.zeros(LOOP + SR * 4, np.float32)
    keys = sorted(bank)
    pre = int(S.PREROLL * SR)
    for (s, l, n, vel) in events:
        k = min(keys, key=lambda b: abs(b - n))
        ratio = 2 ** ((n - k) / 12)
        x = bank[k]
        y = np.interp(np.arange(pre * ratio, len(x) - 1, ratio), np.arange(len(x)), x)
        off = int(l * spe * SR)
        if off < len(y):
            y[off:] *= np.exp(-np.arange(len(y) - off) / (rel * SR))
        y *= (vel / S.VEL) ** 2
        a = int(s * spe * SR)
        out[a:a + len(y)] += y[:len(out) - a]
    loop = out[:LOOP].copy()
    loop[:SR * 4] += out[LOOP:]
    return loop


def roomy(mono, tmp):
    """A little room, like the game's reverb, and to stereo; levelled like the loops (RMS 0.12)."""
    a, b = os.path.join(tmp, "dry.wav"), os.path.join(tmp, "wet.wav")
    tiled = np.concatenate([mono, mono, mono])               # so the room's tail wraps round
    with wave.open(a, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(tiled / (np.max(np.abs(tiled)) or 1) * 0.8, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["sox", a, "-c", "2", b, "reverb", "35", "50", "70", "100", "10", "-4"], check=True)
    x = read(b)[LOOP:2 * LOOP]
    return x * (0.12 / (float(np.sqrt(np.mean(x ** 2))) or 1))


def old_fluid(events, program, tmp, name):
    """The same notes recorded with FluidR3, like the English horn trial was."""
    C.OUT, C.TMP = tmp, tmp
    C.render_loop(name, [(events, program, False, 90)])
    return read(os.path.join(tmp, name + ".ogg"))


def base(night):
    sfx = "_n0" if night else "_0"
    return read(os.path.join(MUSIC, "pulse" + sfx + ".ogg")) * C.GAIN["pulse"] * 0.8 + \
        read(os.path.join(MUSIC, "core" + sfx + ".ogg")) * C.GAIN["core"] * 0.8


def write(segs, out):
    gap = np.zeros((int(0.6 * SR), 2), np.float32)
    parts = []
    for x in segs:
        x = x.copy(); f = int(0.15 * SR)
        x[:f] *= np.linspace(0, 1, f)[:, None]; x[-f:] *= np.linspace(1, 0, f)[:, None]
        parts += [x, gap]
    y = np.concatenate(parts)
    y *= 0.9 / (float(np.max(np.abs(y))) or 1)
    with tempfile.TemporaryDirectory() as t:
        wav = os.path.join(t, "o.wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((y * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-b:a", "160k", out], check=True)
    print(out, "%.0f s" % (len(y) / SR))


def garden(out_dir, tmp):
    gain = C.GAIN["garden"]
    day = {v: C.garden(v) for v in range(C.VARIANTS)}
    night = {v: C.night_of(C.garden, 0.75, -12)(v) for v in range(C.VARIANTS)}
    gb = bank_for("glock", [n for e in day.values() for (_, _, n, _) in e], tmp)
    kb = bank_for("kalimba", [n for e in night.values() for (_, _, n, _) in e], tmp)
    side, full = [], []
    for is_night, parts, inst, bank in ((False, day, "glock", gb), (True, night, "kalimba", kb)):
        under = base(is_night)
        for v in range(C.VARIANTS):
            sec = slice((v % 2) * HALF, (v % 2) * HALF + HALF)        # v0 A section, v1 B section, ...
            old = read(os.path.join(MUSIC, "garden_%s%d.ogg" % ("n" if is_night else "", v)))
            new = roomy(play(parts[v], inst, bank), tmp)
            side += [(under + old * gain)[sec], (under + new * gain)[sec]]
            full.append((under + new * gain)[sec])
    write(side, os.path.join(out_dir, "compare_garden.mp3"))
    write(full, os.path.join(out_dir, "new_layer_garden_samples.mp3"))


def ehorn(out_dir, tmp):
    gain = C.GAIN["ruins"]
    ruins = {v: C.ruins(v) for v in range(C.VARIANTS)}
    corehorn = C.horn(0)
    notes = [n for e in ruins.values() for (_, _, n, _) in e] + [n for (_, _, n, _) in corehorn]
    bank = bank_for("ehorn", notes, tmp)
    under = base(False)
    segs = []
    # the Core's held part (the trial put it back on English horn), then the Ruins countermelody's 5 variants
    for name, ev in [("core", corehorn)] + [("ruins%d" % v, ruins[v]) for v in range(C.VARIANTS)]:
        old = old_fluid(ev, 69, tmp, "old_" + name)
        new = roomy(play(ev, "ehorn", bank), tmp)
        sec = slice(0, HALF)
        segs += [(under + old * gain)[sec], (under + new * gain)[sec]]
    write(segs, os.path.join(out_dir, "compare_english_horn.mp3"))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        S.TMP = tmp
        {"garden": garden, "ehorn": ehorn}[sys.argv[1]](sys.argv[2], tmp)
