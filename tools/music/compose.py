"""Compose and render the adaptive soundtrack in 6/8 (docs/MUSIC.md).

Meter 6/8: two lilting beats per bar (1 2 3 | 4 5 6). Eighth note = 222 ms
(270 eighths per minute, dotted quarter = 90). Everything is written in EIGHTH
NOTES over one shared 8-bar progression in D major, one chord per bar:

    D | A/C# | Bm | G | D/F# | G | Em7 | A

Every note is drawn from the bar's chord (or is a passing note in a melody),
never from an interval above the bass: over slash chords (A/C#, D/F#) a
"fifth above the bass" lands on a clashing major seventh.

Layers (instrument -> what it follows):
  pulse    cello, carries the beat, always playing
  core     warm pad + French horn chords            (Seed Vault)
  belt     shaker / hats / tambourine               (Conveyor)
  drill    soft kick + woodblock                    (Burner Drill)
  low      piano, warm low-middle chords            (Stone Furnace)
  marimba  arpeggios                                (Fabricator)
  lead     flute / clarinet melody                  (Seed Library)

Each layer has 3 variants; the game picks one per building type per run.
Rendering: MIDI (mido) -> FluidSynth + FluidR3_GM. Each pattern is rendered
three times and the middle loop kept (tails wrap), then the seam is crossfaded.
Output: FL_OUT (default assets/music)/<layer>_<v>.ogg + music.lua

Run from the repo root:  python3 tools/music/compose.py
"""
import os
import subprocess
import wave

import mido
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.environ.get("FL_OUT", os.path.join(ROOT, "assets", "music"))
TMP = os.environ.get("FL_TMP", "/tmp/fl_music")
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"

EIGHTH_BPM = 270             # eighth notes per minute (dotted quarter = 90)
QUARTER_BPM = EIGHTH_BPM / 2
BAR = 6                      # eighths per bar
BARS = 8
EIGHTHS = BAR * BARS
TPE = 240                    # MIDI ticks per eighth (480 per quarter)
SR = 22050
LOOP_SAMPLES = round(EIGHTHS * 60 / EIGHTH_BPM * SR)       # 235200
TEMPO_US = round(60e6 / QUARTER_BPM)                       # µs per quarter note

# ---------------------------------------------------------------------------
# Harmony
# ---------------------------------------------------------------------------
PC = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def note(name, octave):
    return 12 * (octave + 1) + PC[name]


# (bass note, chord root, chord tones)
CHORDS = [
    ("D", "D", ["D", "F#", "A"]),
    ("C#", "A", ["A", "C#", "E"]),
    ("B", "B", ["B", "D", "F#"]),
    ("G", "G", ["G", "B", "D"]),
    ("F#", "D", ["D", "F#", "A"]),
    ("G", "G", ["G", "B", "D"]),
    ("E", "E", ["E", "G", "B", "D"]),
    ("A", "A", ["A", "C#", "E"]),
]


def chord_tones(bar, lo, hi):
    """All tones of bar's chord between MIDI notes lo..hi, ascending."""
    pcs = {PC[p] for p in CHORDS[bar][2]}
    return [n for n in range(lo, hi + 1) if n % 12 in pcs]


def bass_note(bar, lo=40):
    """The bar's bass note (handles slash chords), lowest at or above `lo`."""
    pc = PC[CHORDS[bar][0]]
    n = lo
    while n % 12 != pc:
        n += 1
    return n


def above(bar, start, k):
    """The k-th chord tone above `start` (k=0 -> start itself if a chord tone)."""
    tones = [n for n in chord_tones(bar, start, start + 36)]
    return tones[min(k, len(tones) - 1)]


# Patterns: lists of (start_eighth, length_eighths, midi_note, velocity)
# ---------------------------------------------------------------------------
def near_tone(bar, target):
    """The chord tone closest to `target` (ties go up)."""
    best = None
    for n in chord_tones(bar, target - 6, target + 6):
        if best is None or abs(n - target) < abs(best - target) or (abs(n - target) == abs(best - target) and n > best):
            best = n
    return best


def pulse(v):
    """Cello carries the beat with the triplet mock-up's line: bass note -> fifth
    -> octave, cycling six notes per bar as flowing 6/8 eighths. Over slash chords
    (A/C#, D/F#) the 'fifth' becomes the nearest chord tone, so nothing clashes."""
    shapes = [[0, 7, 12], [0, 12, 7], [0, 7, 0]]
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        lo = bass_note(bar, 40)
        notes = {0: lo, 12: lo + 12, 7: near_tone(bar, lo + 7)}
        shape = shapes[v]
        for k in range(6):
            ev.append((b0 + k, 0.92, notes[shape[k % 3]], 70 if k in (0, 3) else 56))
    return ev


def low(v):
    """Piano: warm low-middle chords (follows the Stone Furnace)."""
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        ch = chord_tones(bar, 55, 69)[:3]          # around G3..A4
        if v == 0:      # chords on 1 and 4
            for s in (0, 3):
                for n in ch: ev.append((b0 + s, 2.7, n, 58 if s == 0 else 50))
        elif v == 1:    # "low - chord - chord" waltz-like 6/8 figure
            for s, notes, vel in ((0, ch[:1], 60), (1, ch[1:], 46), (2, ch[1:], 44),
                                  (3, ch[:1], 56), (4, ch[1:], 44), (5, ch[1:], 42)):
                for n in notes: ev.append((b0 + s, 0.9, n, vel))
        else:           # rising arpeggio on 1, held chord on 4
            for k, n in enumerate(ch): ev.append((b0 + k, 1.0, n, 54))
            for n in ch: ev.append((b0 + 3, 2.7, n, 50))
    return ev


def core(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        ch = chord_tones(bar, 50, 66)[:4]
        if v == 0:      # whole-bar chords
            for n in ch: ev.append((b0, 6, n, 52))
        elif v == 1:    # a swell on each beat
            for s in (0, 3):
                for n in ch: ev.append((b0 + s, 3, n, 54 if s == 0 else 46))
        else:           # with an added ninth on top
            root = PC[CHORDS[bar][1]]
            ninth = max(ch) + ((root + 2 - max(ch)) % 12)
            for n in ch + [ninth]: ev.append((b0, 6, n, 48))
    return ev


def horn(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        top = chord_tones(bar, 55, 64)[:2]
        start, length = (3, 3) if v == 1 else (0, 6)
        for n in top: ev.append((b0 + start, length, n, 42))
    return ev


def belt(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        if v == 0:      # shaker eighths, accents on 1 and 4
            for k in range(6): ev.append((b0 + k, 0.5, 70, 66 if k in (0, 3) else 40))
        elif v == 1:    # shaker sixteenths
            for k in range(12): ev.append((b0 + k * 0.5, 0.4, 70, 60 if k in (0, 6) else 34))
        else:           # tambourine on 4, cabasa eighths
            ev.append((b0 + 3, 0.5, 54, 58))
            for k in range(6): ev.append((b0 + k, 0.5, 69, 36))
    return ev


def drill(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        if v == 0:      # kick on 1, side stick on 4
            ev += [(b0, 0.5, 36, 66), (b0 + 3, 0.5, 37, 58)]
        elif v == 1:    # kick 1 and 3, woodblock on 4 and 6
            ev += [(b0, 0.5, 36, 64), (b0 + 2, 0.5, 36, 50), (b0 + 3, 0.5, 77, 60), (b0 + 5, 0.5, 76, 48)]
        else:           # woodblock tumble
            ev += [(b0, 0.5, 36, 60), (b0, 0.5, 77, 64), (b0 + 2, 0.5, 76, 46), (b0 + 3, 0.5, 77, 58), (b0 + 4, 0.5, 76, 44)]
    return ev


def marimba(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        t = chord_tones(bar, 74, 93)                # around D5..A6
        if v == 0:      # rolling eighths up and back
            for k, i in enumerate([0, 1, 2, 3, 2, 1]): ev.append((b0 + k, 1, t[i], 60 if k in (0, 3) else 48))
        elif v == 1:    # sparkling sixteenths up
            for k in range(12): ev.append((b0 + k * 0.5, 0.5, t[k % 4], 54 if k % 6 == 0 else 42))
        else:           # 1 . 3 4 . 6
            for k, i in ((0, 0), (2, 2), (3, 1), (5, 3)): ev.append((b0 + k, 1, t[i], 58))
    return ev


# Melodies: (bar, start_eighth, length_eighths, note, octave)
MELODY = [
    [  # A: the arpeggio flute from the first soundtrack, pitches kept, rhythm in 6/8
        (0, 0, 1, "A", 5), (0, 1, 1, "F#", 5), (0, 2, 1, "A", 5), (0, 3, 3, "D", 6),
        (1, 0, 2, "C#", 6), (1, 2, 1, "B", 5), (1, 3, 3, "A", 5),
        (2, 0, 1, "B", 5), (2, 1, 1, "A", 5), (2, 2, 1, "F#", 5), (2, 3, 3, "D", 5),
        (3, 0, 2, "G", 5), (3, 2, 1, "A", 5), (3, 3, 3, "B", 5),
        (4, 0, 1, "A", 5), (4, 1, 1, "D", 6), (4, 2, 3, "F#", 6), (4, 5, 1, "E", 6),
        (5, 0, 3, "D", 6), (5, 3, 2, "B", 5), (5, 5, 1, "G", 5),
        (6, 0, 1, "E", 5), (6, 1, 1, "G", 5), (6, 2, 1, "B", 5), (6, 3, 3, "D", 6),
        (7, 0, 3, "C#", 6), (7, 3, 2, "E", 6), (7, 5, 1, "A", 5),
    ],
    [  # B: lyrical clarinet
        (0, 0, 3, "F#", 5), (0, 3, 2, "E", 5), (0, 5, 1, "D", 5),
        (1, 0, 3, "C#", 5), (1, 3, 3, "E", 5),
        (2, 0, 2, "D", 5), (2, 2, 1, "F#", 5), (2, 3, 3, "B", 5),
        (3, 0, 2, "A", 5), (3, 2, 1, "G", 5), (3, 3, 3, "D", 5),
        (4, 0, 3, "D", 5), (4, 3, 2, "F#", 5), (4, 5, 1, "A", 5),
        (5, 0, 3, "B", 5), (5, 3, 3, "G", 5),
        (6, 0, 2, "E", 5), (6, 2, 1, "G", 5), (6, 3, 2, "B", 5), (6, 5, 1, "A", 5),
        (7, 0, 3, "E", 5), (7, 3, 3, "C#", 5),
    ],
    [  # C: rhythmic flute, flowing eighths
        (0, 0, 1, "D", 6), (0, 1, 1, "A", 5), (0, 2, 1, "F#", 5), (0, 3, 1, "A", 5), (0, 4, 1, "D", 6), (0, 5, 1, "E", 6),
        (1, 0, 2, "C#", 6), (1, 2, 1, "A", 5), (1, 3, 2, "E", 5), (1, 5, 1, "A", 5),
        (2, 0, 1, "D", 6), (2, 1, 1, "B", 5), (2, 2, 1, "F#", 5), (2, 3, 1, "B", 5), (2, 4, 1, "D", 6), (2, 5, 1, "C#", 6),
        (3, 0, 2, "B", 5), (3, 2, 1, "G", 5), (3, 3, 2, "D", 5), (3, 5, 1, "G", 5),
        (4, 0, 1, "A", 5), (4, 1, 1, "F#", 5), (4, 2, 1, "D", 5), (4, 3, 1, "F#", 5), (4, 4, 1, "A", 5), (4, 5, 1, "B", 5),
        (5, 0, 2, "D", 6), (5, 2, 1, "B", 5), (5, 3, 2, "G", 5), (5, 5, 1, "B", 5),
        (6, 0, 2, "E", 6), (6, 2, 1, "D", 6), (6, 3, 2, "B", 5), (6, 5, 1, "G", 5),
        (7, 0, 3, "C#", 6), (7, 3, 2, "A", 5), (7, 5, 1, "E", 6),
    ],
]


def lead(v):
    return [(bar * BAR + s, length * 0.95, note(n, o), 74 if s in (0, 3) else 62)
            for (bar, s, length, n, o) in MELODY[v]]


# layer -> parts: (generator, GM program, is_drums, channel volume)
LAYERS = {
    "pulse":   [(pulse, 42, False, 100)],                       # cello
    "core":    [(core, 89, False, 80), (horn, 60, False, 70)],  # warm pad + French horn
    "belt":    [(belt, 0, True, 90)],
    "drill":   [(drill, 0, True, 90)],
    "low":     [(low, 0, False, 90)],                           # piano
    "marimba": [(marimba, 12, False, 85)],
    "lead":    [(lead, 73, False, 95)],                         # flute (variant 1: clarinet)
}
GAIN = {"pulse": 0.45, "core": 0.55, "belt": 0.45, "drill": 0.55, "low": 0.50, "marimba": 0.55, "lead": 0.70}
BUILDING = {"core": "core", "belt": "conveyor", "drill": "burner_drill",
            "low": "stone_furnace", "marimba": "fabricator", "lead": "seed_library"}


def write_midi(path, tracks, repeats=3):
    mid = mido.MidiFile(ticks_per_beat=TPE * 2)
    meta = mido.MidiTrack()
    meta.append(mido.MetaMessage("set_tempo", tempo=TEMPO_US, time=0))
    meta.append(mido.MetaMessage("time_signature", numerator=6, denominator=8, time=0))
    mid.tracks.append(meta)
    for ch_i, (events, program, drums, volume) in enumerate(tracks):
        ch = 9 if drums else ch_i
        tr = mido.MidiTrack()
        if not drums:
            tr.append(mido.Message("program_change", program=program, channel=ch, time=0))
        tr.append(mido.Message("control_change", control=7, value=volume, channel=ch, time=0))
        msgs = []
        for r in range(repeats):
            for (start, length, n, vel) in events:
                s = int(round((start + r * EIGHTHS) * TPE))
                e = int(round((start + length + r * EIGHTHS) * TPE)) - 1
                msgs.append((s, 1, mido.Message("note_on", note=n, velocity=vel, channel=ch)))
                msgs.append((e, 0, mido.Message("note_off", note=n, velocity=0, channel=ch)))
        msgs.sort(key=lambda m: (m[0], m[1]))
        last = 0
        for t, _, m in msgs:
            m.time = t - last
            last = t
            tr.append(m)
        mid.tracks.append(tr)
    mid.save(path)


def render(midi_path, wav_path):
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", str(SR), "-F", wav_path, SF2, midi_path],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def read_wav(path):
    with wave.open(path, "rb") as w:
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        return data.reshape(-1, w.getnchannels())


def write_wav(path, data):
    with wave.open(path, "wb") as w:
        w.setnchannels(data.shape[1]); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(data, -1, 1) * 32767).astype(np.int16).tobytes())


def check_consonance():
    """Every sustained accompaniment note must be a chord tone of its bar."""
    bad = []
    for name in ("pulse", "core", "low", "marimba"):
        gen = LAYERS[name][0][0]
        for v in range(3):
            for (s, l, n, _) in gen(v):
                bar = int(s // BAR) % BARS
                pcs = {PC[p] for p in CHORDS[bar][2]}
                root = PC[CHORDS[bar][1]]
                if n % 12 not in pcs and n % 12 != (root + 2) % 12:   # added 9th allowed (core v2)
                    bad.append((name, v, bar, n))
    return bad


def main():
    bad = check_consonance()
    if bad:
        raise SystemExit("non-chord tones in accompaniment: %r" % bad[:8])
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    for layer, parts in LAYERS.items():
        for v in range(3):
            tracks = []
            for (gen, program, drums, volume) in parts:
                prog = 71 if (layer == "lead" and v == 1) else program
                tracks.append((gen(v), prog, drums, volume))
            base = os.path.join(TMP, "%s_%d" % (layer, v))
            write_midi(base + ".mid", tracks)
            render(base + ".mid", base + "_full.wav")
            full = read_wav(base + "_full.wav")
            loop = full[LOOP_SAMPLES:2 * LOOP_SAMPLES].copy()
            if len(loop) < LOOP_SAMPLES:
                loop = np.pad(loop, ((0, LOOP_SAMPLES - len(loop)), (0, 0)))
            xf = 512
            fade = np.linspace(0, 1, xf)[:, None]
            loop[-xf:] = loop[-xf:] * (1 - fade) + full[LOOP_SAMPLES - xf:LOOP_SAMPLES] * fade
            rms = float(np.sqrt(np.mean(loop ** 2))) or 1e-9
            loop *= 0.12 / rms
            peak = float(np.max(np.abs(loop)))
            if peak > 0.95:
                loop *= 0.95 / peak
            step = float(np.max(np.abs(np.diff(loop, axis=0))))
            seam = float(np.max(np.abs(loop[0] - loop[-1]))) / max(step, 1e-9)
            write_wav(base + ".wav", loop)
            subprocess.run(["oggenc", "-Q", "-q", "3", "-o", os.path.join(OUT, "%s_%d.ogg" % (layer, v)), base + ".wav"], check=True)
            print("%-8s v%d  seam/step %.2f" % (layer, v, seam))
    with open(os.path.join(OUT, "music.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/compose.py (docs/MUSIC.md)\n")
        f.write("-- Meter 6/8. 'beats' are EIGHTH notes here; grid = sound-effect snap (a 16th).\n")
        f.write("return {\n  meter = \"6/8\",\n")
        f.write("  bpm = %d, beats = %d, beatsPerBar = %d, grid = 0.5,\n" % (EIGHTH_BPM, EIGHTHS, BAR))
        f.write("  loopSamples = %d, sampleRate = %d,\n  variants = 3,\n  layers = {\n" % (LOOP_SAMPLES, SR))
        for layer in LAYERS:
            b = BUILDING.get(layer)
            f.write('    { id = "%s", gain = %.2f, building = %s },\n' % (layer, GAIN[layer], ('"%s"' % b) if b else "nil"))
        f.write("  },\n}\n")


if __name__ == "__main__":
    main()
