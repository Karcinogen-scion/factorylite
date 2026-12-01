"""Sequenced music prototype (MIDI + samples instead of recorded loops).

Writes, for the layers in SEQ_LAYERS:
  assets/music/samples/<inst>_<note>.ogg   one recorded note per few semitones (mono),
                                           each with PREROLL s of silence in front
  assets/music/seq.lua                     the bank and every layer's notes (all
                                           variants, day and night, major and minor)

The notes come straight from compose.py's generators, so they're the same parts
as the recorded loops. The game plays them itself (src/audio/seq.lua).

Samples come from MuseScore General (MIT; Debian package
musescore-general-soundfont-lossless), which sounds far less synthetic than the
FluidR3 bank the recorded loops use.

Run from the repo root:  python3 tools/music/sampler.py
"""
import os
import subprocess
import sys
import wave

import mido
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402

ROOT = C.ROOT
OUT = os.path.join(ROOT, "assets", "music")
SMP = os.path.join(OUT, "samples")
TMP = os.environ.get("FL_TMP", "/tmp/fl_samples")
SF2 = os.environ.get("FL_SF2", "/usr/share/sounds/sf2/MuseScore_General_Full.sf2")
SR = 32000
PREROLL = 0.04            # s of silence before every note: lets the game start a note a frame early
VEL = 96                  # every sample is recorded at this velocity; the game scales by (vel/VEL)^2
STEP = 3                  # semitones between recorded notes (so no note is shifted more than 1.5)

# instrument -> GM program (None = the drum kit), how long the recorded note is held,
# and the release the game applies after a note ends (s)
INSTRUMENTS = {
    "marimba":  dict(program=12, hold=1.2, release=0.25),
    "celesta":  dict(program=8, hold=1.2, release=0.3),
    "strings":  dict(program=48, hold=2.0, release=0.35),
    "slowstr":  dict(program=49, hold=2.0, release=0.45),
    "kit":      dict(program=None, hold=0.6, release=0.15),
}

# layer -> (day part, day instrument), (night part, night instrument)
SEQ_LAYERS = {
    "marimba": ((C.marimba, "marimba"), (C.night_of(C.marimba, 0.7), "celesta")),
    "farm":    ((C.farm, "strings"), (C.night_of(C.farm, 0.8), "slowstr")),
    "drill":   ((C.drill, "kit"), (C.night_drill, "kit")),
}
DRUM_LAYERS = {"drill"}


def render_note(inst, note, path):
    d = INSTRUMENTS[inst]
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack()
    mid.tracks.append(tr)
    ch = 9 if d["program"] is None else 0
    tr.append(mido.MetaMessage("set_tempo", tempo=500000, time=0))     # 1 beat = 0.5 s
    if d["program"] is not None:
        tr.append(mido.Message("program_change", program=d["program"], channel=ch, time=0))
    tr.append(mido.Message("note_on", note=note, velocity=VEL, channel=ch, time=0))
    tr.append(mido.Message("note_off", note=note, velocity=0, channel=ch, time=int(d["hold"] / 0.5 * 480)))
    tr.append(mido.Message("note_off", note=0, velocity=0, channel=ch, time=int(1.5 / 0.5 * 480)))  # tail
    mid.save(path + ".mid")
    # reverb and chorus off: the game adds its own room, so tails aren't cut short
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.8", "-R", "0", "-C", "0", "-r", str(SR),
                    "-F", path + ".wav", SF2, path + ".mid"],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    with wave.open(path + ".wav", "rb") as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        x = x.reshape(-1, w.getnchannels()).mean(axis=1)
    # trim the silent end, prepend the pre-roll
    loud = np.nonzero(np.abs(x) > 1e-4)[0]
    x = x[:loud[-1] + 1] if len(loud) else x[:SR // 10]
    x = np.concatenate([np.zeros(int(PREROLL * SR), np.float32), x])
    fade = min(len(x) // 4, int(0.05 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


def write_ogg(x, path):
    tmp = os.path.join(TMP, os.path.basename(path) + ".wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["oggenc", "-Q", "-q", "4", "-o", path, tmp], check=True)


def events(gen, v, drums):
    """(start, length, note, velocity, minor note) in eighths, sorted."""
    ev = gen(v)
    mn = ev if drums else C.minorize(ev)
    return sorted([(s, l, n, vel, m[2]) for (s, l, n, vel), m in zip(ev, mn)])


def sim_rms(evs, inst, bank):
    """Loudness of a part played with the bank the way the game plays it (no reverb),
    so the game can level it like the recorded loops (RMS 0.12)."""
    d = INSTRUMENTS[inst]
    spe = 60 / C.EIGHTH_BPM
    total = int(C.EIGHTHS * spe * SR)
    out = np.zeros(total + SR * 4, np.float32)
    notes = sorted(bank[inst])
    for (s, l, n, vel, _) in evs:
        base = n if d["program"] is None else min(notes, key=lambda b: abs(b - n))
        x = bank[inst][base]
        ratio = 2 ** ((n - base) / 12)
        idx = np.arange(0, len(x) - 1, ratio)
        y = np.interp(idx, np.arange(len(x)), x)[int(PREROLL * SR / ratio):]
        off = int(l * spe * SR)
        env = np.ones(len(y), np.float32)
        if off < len(y):
            env[off:] = np.exp(-np.arange(len(y) - off) / (d["release"] * SR))
        y = y * env * (vel / VEL) ** 2
        a = int(s * spe * SR)
        out[a:a + len(y)] += y[:len(out) - a]
    loop = out[:total].copy()
    loop[:SR * 4] += out[total:total + SR * 4]       # tails wrap round the loop
    return float(np.sqrt(np.mean(loop ** 2))) or 1e-9


def main():
    os.makedirs(SMP, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    # which notes each instrument needs
    need = {k: set() for k in INSTRUMENTS}
    for layer, ((dg, di), (ng, ni)) in SEQ_LAYERS.items():
        drums = layer in DRUM_LAYERS
        for v in range(C.VARIANTS):
            for gen, inst in ((dg, di), (ng, ni)):
                for (_, _, n, _, m) in events(gen, v, drums):
                    need[inst].update((n, m))
    bank = {}
    for inst, notes in need.items():
        if not notes:
            continue
        if INSTRUMENTS[inst]["program"] is None:
            keys = sorted(notes)
        else:
            lo, hi = min(notes), max(notes)
            keys = list(range(lo - 1, hi + STEP, STEP))
        bank[inst] = {}
        for k in keys:
            x = render_note(inst, k, os.path.join(TMP, "%s_%d" % (inst, k)))
            bank[inst][k] = x
            write_ogg(x, os.path.join(SMP, "%s_%d.ogg" % (inst, k)))
        print("%-8s %d samples %s" % (inst, len(keys), keys))
    with open(os.path.join(OUT, "seq.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/sampler.py (docs/MUSIC.md): the sequenced music prototype.\n")
        f.write("-- Events are flat: start, length (eighths), note, velocity, minor note; five numbers each.\n")
        f.write("return {\n  sampleRate = %d, preroll = %.3f, vel = %d,\n  instruments = {\n" % (SR, PREROLL, VEL))
        for inst, keys in bank.items():
            d = INSTRUMENTS[inst]
            f.write("    %s = { release = %.2f, drums = %s, notes = { %s } },\n" % (
                inst, d["release"], "true" if d["program"] is None else "false", ", ".join(str(k) for k in sorted(keys))))
        f.write("  },\n  layers = {\n")
        for layer, ((dg, di), (ng, ni)) in SEQ_LAYERS.items():
            drums = layer in DRUM_LAYERS
            day = [events(dg, v, drums) for v in range(C.VARIANTS)]
            night = [events(ng, v, drums) for v in range(C.VARIANTS)]
            # level every variant like the recorded loops (each normalised to RMS 0.12)
            dn = [0.12 / sim_rms(e, di, bank) for e in day]
            nn = [0.12 / sim_rms(e, ni, bank) for e in night]
            f.write("    %s = {\n" % layer)
            for name, inst, evs, norms in (("day", di, day, dn), ("night", ni, night, nn)):
                f.write("      %s = { inst = \"%s\", norm = { %s }, variants = {\n" % (
                    name, inst, ", ".join("%.3f" % x for x in norms)))
                for e in evs:
                    flat = []
                    for (s, l, n, vel, m) in e:
                        flat += ["%g" % round(s, 3), "%g" % round(l, 3), str(n), str(vel), str(m)]
                    f.write("        { %s },\n" % ", ".join(flat))
                f.write("      } },\n")
            f.write("    },\n")
        f.write("  },\n}\n")
    print("wrote", os.path.join(OUT, "seq.lua"))


if __name__ == "__main__":
    main()
