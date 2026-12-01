"""Builds the game's music data (D100: sequenced music, MIDI-style notes + samples).

  assets/music/samples/<inst>_<note>.ogg   one recorded note every few semitones (mono,
                                           32 kHz), each with PREROLL s of silence in front
  assets/music/notes.lua                   every layer's notes: all variants, day and night,
                                           each note with its minor-key pitch

The notes come from compose.py's generators (LAYERS / NIGHT). The game plays them
itself (src/audio/seq.lua): the nearest recorded note, pitched, with a soft release.

Samples come from MuseScore General (MIT; Debian package
musescore-general-soundfont-lossless).

Run from the repo root:  python3 tools/music/compose.py && python3 tools/music/sampler.py
"""
import os
import shutil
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

# GM program -> (name, how long the recorded note is held, the release the game applies (s));
# None = the drum kit
PROGRAMS = {
    None: ("kit", 0.6, 0.18),
    0: ("piano", 2.0, 0.3), 4: ("epiano", 2.0, 0.3), 8: ("celesta", 1.2, 0.3), 9: ("glock", 1.2, 0.4),
    10: ("musicbox", 1.2, 0.35), 11: ("vibes", 1.5, 0.35), 12: ("marimba", 1.2, 0.25), 14: ("chimes", 2.0, 1.2),
    42: ("cello", 2.0, 0.18), 45: ("pizz", 0.8, 0.2), 46: ("harp", 1.5, 0.4), 47: ("timpani", 1.5, 0.5),
    48: ("strings", 2.0, 0.35), 49: ("slowstr", 2.0, 0.4),
    52: ("choir", 2.0, 0.35), 56: ("trumpet", 2.0, 0.25), 57: ("trombone", 2.0, 0.25), 60: ("horn", 2.0, 0.3),
    61: ("brass", 2.0, 0.3), 69: ("ehorn", 2.0, 0.35),
    71: ("clarinet", 2.0, 0.2), 73: ("flute", 2.0, 0.2), 74: ("recorder", 2.0, 0.2), 75: ("panflute", 2.0, 0.25),
    79: ("ocarina", 2.0, 0.2), 88: ("newage", 2.0, 0.35), 89: ("warmpad", 2.0, 0.35), 94: ("halo", 2.5, 0.8),
    108: ("kalimba", 1.2, 0.35),
}


def render_note(program, note, path):
    name, hold, _ = PROGRAMS[program]
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack()
    mid.tracks.append(tr)
    ch = 9 if program is None else 0
    tr.append(mido.MetaMessage("set_tempo", tempo=500000, time=0))     # 1 beat = 0.5 s
    if program is not None:
        tr.append(mido.Message("program_change", program=program, channel=ch, time=0))
    tr.append(mido.Message("note_on", note=note, velocity=VEL, channel=ch, time=0))
    tr.append(mido.Message("note_off", note=note, velocity=0, channel=ch, time=int(hold / 0.5 * 480)))
    tr.append(mido.Message("note_off", note=0, velocity=0, channel=ch, time=int(2.0 / 0.5 * 480)))  # tail
    mid.save(path + ".mid")
    # reverb and chorus off: the game adds its own room
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.8", "-R", "0", "-C", "0", "-r", str(SR),
                    "-F", path + ".wav", SF2, path + ".mid"],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    with wave.open(path + ".wav", "rb") as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        x = x.reshape(-1, w.getnchannels()).mean(axis=1)
    loud = np.nonzero(np.abs(x) > 1e-4)[0]          # trim the silent end, prepend the pre-roll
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


def versions(layer, v):
    """{"day": [(program, events)], "night": [...]} for a layer's variant. Events:
    (start, length, note, amp, minor note), amp from velocity and the part's level."""
    out = {}
    minor = layer in C.MINOR_LAYERS
    for which, parts in (("day", C.LAYERS[layer]), ("night", C.NIGHT[layer])):
        tracks = []
        for (gen, program, drums, volume) in parts:
            if which == "day" and layer == "lead":
                program = C.LEAD_PROGRAMS[v]
            ev = gen(v)
            mn = C.minorize(ev) if (minor and not drums) else ev
            evs = sorted((s, l, n, (vel / VEL) ** 2 * (volume / 100) ** 2, m[2]) for (s, l, n, vel), m in zip(ev, mn))
            tracks.append((None if drums else program, evs))
        out[which] = tracks
    return out


def pick(keys, n, drums):
    return n if drums else min(keys, key=lambda b: abs(b - n))


def sim_rms(tracks, bank):
    """Loudness (RMS, peak) of a version played the way the game plays it, one loop (tails wrap),
    so the game can level it like the old recorded loops (RMS 0.12)."""
    spe = 60 / C.EIGHTH_BPM
    total = int(C.EIGHTHS * spe * SR)
    out = np.zeros(total + SR * 5, np.float32)
    for program, evs in tracks:
        name, _, rel = PROGRAMS[program]
        keys = sorted(bank[name])
        for (s, l, n, amp, _) in evs:
            k = pick(keys, n, program is None)
            x = bank[name][k]
            ratio = 2 ** ((n - k) / 12)
            y = np.interp(np.arange(PREROLL * SR * ratio, len(x) - 1, ratio), np.arange(len(x)), x)
            if rel:
                off = int(l * spe * SR)
                if off < len(y):
                    y[off:] *= np.exp(-np.arange(len(y) - off) / (rel * SR))
            y *= amp
            a = int(s * spe * SR)
            out[a:a + len(y)] += y[:len(out) - a]
    loop = out[:total].copy()
    loop[:SR * 5] += out[total:total + SR * 5]
    return (float(np.sqrt(np.mean(loop ** 2))) or 1e-9), (float(np.max(np.abs(loop))) or 1e-9)


STINGER_LEVEL = 0.35       # a stinger's notes, before the music volume (several notes at once)


def stingers():
    """name -> [32 x [(program, events)]]: the stinger for each beat of the song."""
    out = {}
    for name in C.STINGERS:
        per = []
        for pos in range(C.EIGHTHS // 3):
            start = pos * 3
            tracks = []
            for program, evs in C.stinger(name, start).items():
                mn = C.stinger_minor(name, start, evs)
                tracks.append((program, sorted((t, l, n, (vel / VEL) ** 2 * STINGER_LEVEL, m)
                                               for (t, l, n, vel), m in zip(evs, mn))))
            per.append(tracks)
        out[name] = per
    return out


def main():
    os.makedirs(TMP, exist_ok=True)
    data = {layer: [versions(layer, v) for v in range(C.VARIANTS)] for layer in C.LAYERS}
    stings = stingers()
    need = {}
    for per in stings.values():
        for tracks in per:
            for program, evs in tracks:
                st = need.setdefault(program, set())
                for e in evs:
                    st.update((e[2], e[4]))
    for layer, vs in data.items():
        for ver in vs:
            for tracks in ver.values():
                for program, evs in tracks:
                    s = need.setdefault(program, set())
                    for e in evs:
                        s.update((e[2], e[4]))
    if os.path.isdir(SMP):
        shutil.rmtree(SMP)
    os.makedirs(SMP)
    bank, keys_of = {}, {}
    for program, notes in sorted(need.items(), key=lambda kv: -1 if kv[0] is None else kv[0]):
        name = PROGRAMS[program][0]
        if program is None:
            keys = sorted(notes)
        else:
            lo, hi = min(notes), max(notes)
            keys = list(range(lo - 1, hi + STEP, STEP))
        bank[name], keys_of[name] = {}, keys
        for k in keys:
            bank[name][k] = render_note(program, k, os.path.join(TMP, "%s_%d" % (name, k)))
        # every instrument's loudest note to near full level: the game turns notes down,
        # never up (LÖVE can't play a source above volume 1)
        peak = max(float(np.max(np.abs(x))) for x in bank[name].values()) or 1
        for k in keys:
            bank[name][k] *= 0.95 / peak
            write_ogg(bank[name][k], os.path.join(SMP, "%s_%d.ogg" % (name, k)))
        print("%-9s %2d samples %d..%d" % (name, len(keys), keys[0], keys[-1]))
    with open(os.path.join(OUT, "notes.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/sampler.py (docs/MUSIC.md, D100). Don't edit by hand.\n")
        f.write("-- Each track's events are flat: start, length (eighths), note, amplitude, minor-key note.\n")
        f.write("return {\n  sampleRate = %d, preroll = %.3f,\n  instruments = {\n" % (SR, PREROLL))
        for program in sorted(need, key=lambda p: -1 if p is None else p):
            name, _, rel = PROGRAMS[program]
            f.write("    %s = { release = %.2f, drums = %s, notes = { %s } },\n" % (
                name, rel, "true" if program is None else "false", ", ".join(str(k) for k in keys_of[name])))
        f.write("  },\n  layers = {\n")
        for layer, vs in data.items():
            f.write("    %s = {\n" % layer)
            for ver in vs:
                f.write("      {\n")
                for which in ("day", "night"):
                    tracks = ver[which]
                    if any(evs for _, evs in tracks):
                        rms, peak = sim_rms(tracks, bank)
                        norm = min(0.12 / rms, 0.95 / peak)     # like the old loops: RMS 0.12, peaks kept under 0.95
                    else:
                        norm = 1                                # silent (drums at night, the choir by day)
                    tracks = [(pr, evs) for pr, evs in tracks if evs]
                    f.write("        %s = { norm = %.3f, tracks = {\n" % (which, norm))
                    for program, evs in tracks:
                        flat = []
                        for (s, l, n, amp, m) in evs:
                            flat += ["%g" % round(s, 3), "%g" % round(l, 3), str(n), "%.3f" % amp, str(m)]
                        f.write("          { inst = \"%s\", ev = { %s } },\n" % (PROGRAMS[program][0], ", ".join(flat)))
                    f.write("        } },\n")
                f.write("      },\n")
            f.write("    },\n")
        f.write("  },\n  stingers = {\n")
        for name, per in stings.items():
            length = max(t + l for tracks in per for _, evs in tracks for (t, l, _, _, _) in evs)
            f.write("    %s = { prio = %d, length = %g, starts = {\n" % (name, C.STINGERS[name], length))
            for tracks in per:
                f.write("      {")
                for program, evs in tracks:
                    flat = []
                    for (t, l, n, amp, m) in evs:
                        flat += ["%g" % t, "%g" % l, str(n), "%.3f" % amp, str(m)]
                    f.write(" { inst = \"%s\", ev = { %s } }," % (PROGRAMS[program][0], ", ".join(flat)))
                f.write(" },\n")
            f.write("    } },\n")
        f.write("  },\n}\n")
    print("wrote", os.path.join(OUT, "notes.lua"))


if __name__ == "__main__":
    main()
