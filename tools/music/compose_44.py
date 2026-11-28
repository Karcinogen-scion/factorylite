"""ARCHIVED 4/4 version (superseded by compose.py, 6/8). Kept for reference.

Compose and render the adaptive soundtrack (docs/MUSIC.md, D50-D54).

Every layer is written over ONE shared 8-bar progression in D major at 126 BPM,
so any combination of variants works together. Each layer has 3 variants; the
game picks one per building type per run (seeded).

  progression:  D | A/C# | Bm | G | D/F# | G | Em7 | A

Layers (instrument -> building):
  piano   soft piano pulse, always playing (carries the tempo)
  core    warm pad + French horn chords                      (Seed Vault)
  belt    shaker / hi-hat / tambourine                       (Conveyor)
  drill   woodblock + soft kick                              (Burner Drill)
  bass    warm fingered bass                                 (Stone Furnace)
  marimba arpeggios                                          (Fabricator)
  lead    flute / clarinet melody, the soaring tune          (Seed Library)

Rendering: MIDI (mido) -> FluidSynth + FluidR3_GM -> WAV. Each pattern is
rendered three times in a row and the middle loop is kept, so reverb tails wrap
around and the loop is seamless. Output: assets/music/<layer>_<v>.ogg plus
assets/music/music.lua (loop length, layers, gains).

Run from the repo root:  python3 tools/music/compose.py
"""
import os
import subprocess
import sys
import wave

import mido
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.environ.get("FL_OUT", os.path.join(ROOT, "assets", "music"))
# Mock-up switches (render to a scratch FL_OUT, never over the game's music):
#   FL_SWAP=1            bass carries the beat (always on); piano takes the bass's
#                        old role (follows the Stone Furnace) in a low register
#   FL_CARRIER=sixteenths | triplets   rhythm of the beat carrier when swapped
SWAP = os.environ.get("FL_SWAP") == "1"
CARRIER = os.environ.get("FL_CARRIER", "sixteenths")
TMP = os.environ.get("FL_TMP", "/tmp/fl_music")
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"

BPM = 126
TPB = 480                    # MIDI ticks per beat
BARS = 8
BEATS = BARS * 4
SR = 22050
LOOP_SAMPLES = round(BEATS * 60 / BPM * SR)       # 336000 at 126 BPM / 22050 Hz
TEMPO_US = round(60e6 / BPM)                      # 476190 µs per beat

# ---------------------------------------------------------------------------
# Harmony
# ---------------------------------------------------------------------------
N = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def note(name, octave):
    return 12 * (octave + 1) + N[name]


CHORDS = [  # (bass root, chord tones as pitch classes, close voicing around D4-D5)
    ("D", 2, ["D", "F#", "A"], [66, 69, 74]),
    ("C#", 2, ["A", "C#", "E"], [64, 69, 73]),
    ("B", 1, ["B", "D", "F#"], [66, 71, 74]),
    ("G", 1, ["G", "B", "D"], [67, 71, 74]),
    ("F#", 1, ["D", "F#", "A"], [66, 69, 74]),
    ("G", 1, ["G", "B", "D"], [67, 71, 74]),
    ("E", 1, ["E", "G", "B", "D"], [64, 67, 71, 74]),
    ("A", 1, ["A", "C#", "E"], [64, 69, 73]),
]


def tones(bar, octave):
    """Chord tones of bar `bar` (0..7) in `octave`, ascending."""
    pcs = CHORDS[bar][2]
    out = sorted(note(p, octave) for p in pcs)
    return out


def bass_root(bar):
    name, octv = CHORDS[bar][0], CHORDS[bar][1]
    return note(name, octv)


# ---------------------------------------------------------------------------
# Patterns: lists of (start_beat, length_beats, midi_note, velocity)
# ---------------------------------------------------------------------------
def piano(v):
    """The pulse that carries the tempo: a chord on every beat, as quarter
    notes (X . X . X . X .). Three variants change the voicing, not the rhythm."""
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        vo = CHORDS[bar][3]
        for beat in range(4):
            on = b0 + beat
            accent = 58 if beat in (0, 2) else 48          # gentle lift on 1 and 3
            if v == 0:      # block chords
                for n in vo: ev.append((on, 0.9, n, accent))
            elif v == 1:    # rocking: full chord on 1 and 3, top voices an octave up on 2 and 4
                notes = vo if beat in (0, 2) else [n + 12 for n in vo[-2:]]
                for n in notes: ev.append((on, 0.9, n, accent))
            else:           # broken: low half on 1 and 3, high half on 2 and 4
                notes = vo[:2] if beat in (0, 2) else vo[1:] + [vo[0] + 12]
                for n in notes: ev.append((on, 0.9, n, accent))
        ev.append((b0, 2.0, bass_root(bar) + 24, 40))       # soft left-hand root
    return ev


def carrier_bass(v):
    """Swapped role: the bass carries the beat, always playing.
    sixteenths: continuous 16th notes; triplets: quarter-note triplets
    (three notes across every two beats)."""
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        r = bass_root(bar)
        if CARRIER == "triplets":
            shapes = [[0, 7, 12], [0, 12, 7], [0, 7, 0]]
            shape = shapes[v]
            for k in range(6):                       # 6 quarter-note triplets per bar
                start = b0 + k * (2 / 3)
                ev.append((start, 2 / 3 * 0.9, r + shape[k % 3], 70 if k % 3 == 0 else 56))
        else:
            shapes = [[0, 0, 12, 0, 7, 0, 12, 0],          # pedal with octave/fifth pops
                      [0, 12, 0, 12, 7, 12, 0, 12],        # octave bounce
                      [0, 0, 7, 0, 0, 12, 7, 0]]           # syncopated fifths
            shape = shapes[v]
            for k in range(16):
                ev.append((b0 + k * 0.25, 0.22, r + shape[k % 8], 66 if k % 4 == 0 else 50))
    return ev


def piano_low(v):
    """Swapped role: the piano plays the bass's old lines, an octave up."""
    return [(s0, l, n + 12, min(127, vel + 6)) for (s0, l, n, vel) in bass(v)]


def core(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        root = bass_root(bar) + 12
        ch = tones(bar, 3)
        if v == 0:      # whole-bar chords
            for n in [root] + ch: ev.append((b0, 4, n, 52))
        elif v == 1:    # two swells per bar
            for half in (0, 2):
                for n in [root] + ch: ev.append((b0 + half, 2, n, 46 if half else 54))
        else:           # added colour (9th) on top
            for n in [root] + ch + [ch[0] + 14]: ev.append((b0, 4, n, 48))
    return ev


def horn(v):
    """French horn doubling the core pad's top voices (part of the core layer)."""
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        ch = tones(bar, 3)
        top = ch[-2:]
        if v == 1:
            for n in top: ev.append((b0 + 2, 2, n, 44))
        else:
            for n in top: ev.append((b0, 4, n, 40))
    return ev


def belt(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        if v == 0:      # shaker 16ths, accents on the off-beats
            for k in range(16):
                ev.append((b0 + k * 0.25, 0.2, 70, 70 if k % 4 == 2 else 42))
        elif v == 1:    # closed hat 8ths + open hat on the "and" of 4
            for k in range(8):
                ev.append((b0 + k * 0.5, 0.25, 42, 56 if k % 2 else 40))
            ev.append((b0 + 3.5, 0.5, 46, 50))
        else:           # tambourine on 2 and 4, cabasa 8ths
            for k in (1, 3): ev.append((b0 + k, 0.25, 54, 58))
            for k in range(8): ev.append((b0 + k * 0.5, 0.25, 69, 38))
    return ev


def drill(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        if v == 0:
            for k in (0, 2): ev.append((b0 + k, 0.25, 77, 72))
            ev.append((b0, 0.25, 36, 66)); ev.append((b0 + 2.5, 0.25, 36, 52))
        elif v == 1:
            for k in (1, 3): ev.append((b0 + k, 0.25, 37, 62))
            for k in (0, 1.5, 2): ev.append((b0 + k, 0.25, 36, 60))
        else:
            for k in (0, 0.75, 2, 2.75): ev.append((b0 + k, 0.25, 76, 58))
            ev.append((b0 + 3, 0.25, 77, 62)); ev.append((b0, 0.25, 36, 60))
    return ev


def bass(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        r = bass_root(bar)
        ch = [n - 24 for n in tones(bar, 3)]   # chord tones in the bass octave
        nxt = bass_root((bar + 1) % BARS)
        if v == 0:      # root, then fifth and root
            ev += [(b0, 2, r, 72), (b0 + 2, 1, r + 7, 62), (b0 + 3, 1, r, 64)]
        elif v == 1:    # driving eighths with an octave pop
            for k in range(8):
                n = r + 12 if k == 3 else r
                ev.append((b0 + k * 0.5, 0.45, n, 66 if k % 2 == 0 else 54))
        else:           # walking quarters toward the next root
            walk = [r, r + (ch[1] - ch[0]) % 12, r + 7, nxt + (1 if nxt < r + 7 else -1)]
            for k, n in enumerate(walk): ev.append((b0 + k, 1, n, 64))
    return ev


def marimba(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * 4
        t5 = tones(bar, 5)[:3]
        seq = t5 + [t5[0] + 12]
        if v == 0:      # rising 16ths
            for k in range(16):
                ev.append((b0 + k * 0.25, 0.25, seq[k % 4], 62 if k % 4 == 0 else 48))
        elif v == 1:    # up-down 8ths
            ud = seq + [seq[2], seq[1]]
            for k in range(8):
                ev.append((b0 + k * 0.5, 0.5, ud[k % len(ud)], 58))
        else:           # syncopated 1-5-8-10 figure
            fig = [(0, seq[0]), (0.75, seq[2]), (1.5, seq[3]), (2, seq[1]), (2.75, seq[2]), (3.5, seq[3])]
            for k, n in fig: ev.append((b0 + k, 0.5, n, 60))
    return ev


# Melodies: (bar, beat, length, note-name, octave)
MELODY = [
    [  # A: soaring flute
        (0, 0, 1, "A", 5), (0, 1, .5, "F#", 5), (0, 1.5, .5, "A", 5), (0, 2, 2, "D", 6),
        (1, 0, 1.5, "C#", 6), (1, 1.5, .5, "B", 5), (1, 2, 2, "A", 5),
        (2, 0, 1, "B", 5), (2, 1, .5, "A", 5), (2, 1.5, .5, "F#", 5), (2, 2, 2, "D", 5),
        (3, 0, 1, "G", 5), (3, 1, 1, "A", 5), (3, 2, 2, "B", 5),
        (4, 0, 1, "A", 5), (4, 1, 1, "D", 6), (4, 2, 1.5, "F#", 6), (4, 3.5, .5, "E", 6),
        (5, 0, 2, "D", 6), (5, 2, 1, "B", 5), (5, 3, 1, "G", 5),
        (6, 0, 1, "E", 5), (6, 1, 1, "G", 5), (6, 2, 1, "B", 5), (6, 3, 1, "D", 6),
        (7, 0, 2, "C#", 6), (7, 2, 1, "E", 6), (7, 3, 1, "A", 5),
    ],
    [  # B: lyrical clarinet
        (0, 0, 2, "F#", 5), (0, 2, 1, "E", 5), (0, 3, 1, "D", 5),
        (1, 0, 3, "E", 5), (1, 3, 1, "A", 4),
        (2, 0, 1, "B", 4), (2, 1, 1, "D", 5), (2, 2, 2, "F#", 5),
        (3, 0, 1, "G", 5), (3, 1, 1, "F#", 5), (3, 2, 2, "E", 5),
        (4, 0, 1, "F#", 5), (4, 1, 1, "A", 5), (4, 2, 2, "D", 6),
        (5, 0, 1, "B", 5), (5, 1, 1, "A", 5), (5, 2, 1, "G", 5), (5, 3, 1, "B", 5),
        (6, 0, 2, "E", 5), (6, 2, 1, "G", 5), (6, 3, 1, "B", 5),
        (7, 0, 2, "A", 5), (7, 2, 1, "E", 5), (7, 3, 1, "C#", 5),
    ],
    [  # C: rhythmic flute, forward-leaning eighths
        (0, 0, .5, "D", 6), (0, .5, .5, "A", 5), (0, 1, .5, "F#", 5), (0, 1.5, .5, "A", 5), (0, 2, 1.5, "D", 6), (0, 3.5, .5, "E", 6),
        (1, 0, 1, "C#", 6), (1, 1, 1, "A", 5), (1, 2, 1, "E", 5), (1, 3, 1, "A", 5),
        (2, 0, .5, "D", 6), (2, .5, .5, "B", 5), (2, 1, .5, "F#", 5), (2, 1.5, .5, "B", 5), (2, 2, 1.5, "D", 6), (2, 3.5, .5, "C#", 6),
        (3, 0, 1, "B", 5), (3, 1, 1, "G", 5), (3, 2, 1, "D", 5), (3, 3, 1, "G", 5),
        (4, 0, .5, "A", 5), (4, .5, .5, "F#", 5), (4, 1, .5, "D", 5), (4, 1.5, .5, "F#", 5), (4, 2, 1.5, "A", 5), (4, 3.5, .5, "B", 5),
        (5, 0, 1, "D", 6), (5, 1, 1, "B", 5), (5, 2, 1, "G", 5), (5, 3, 1, "B", 5),
        (6, 0, 1, "E", 6), (6, 1, .5, "D", 6), (6, 1.5, .5, "B", 5), (6, 2, 1, "G", 5), (6, 3, 1, "E", 5),
        (7, 0, 2, "C#", 6), (7, 2, 1, "E", 6), (7, 3, 1, "A", 5),
    ],
]


def lead(v):
    return [(bar * 4 + beat, length * 0.95, note(n, o), 74 if beat == 0 else 64)
            for (bar, beat, length, n, o) in MELODY[v]]


# layer -> list of (generator, GM program, is_drums, channel volume)
LAYERS = {
    "piano":   [(piano, 0, False, 90)],
    "core":    [(core, 89, False, 80), (horn, 60, False, 70)],
    "belt":    [(belt, 0, True, 90)],
    "drill":   [(drill, 0, True, 90)],
    "bass":    [(bass, 33, False, 100)],
    "marimba": [(marimba, 12, False, 85)],
    "lead":    [(lead, 73, False, 95)],     # flute (variant B swaps to clarinet below)
}
GAIN = {  # mix level per layer (applied in game, on top of normalisation)
    "piano": 0.35, "core": 0.55, "belt": 0.45, "drill": 0.55,     # piano quieter still (your notes)
    "bass": 0.78, "marimba": 0.55, "lead": 0.70,                 # bass a little louder
}
BUILDING = {   # which building each layer follows (docs/MUSIC.md)
    "core": "core", "belt": "conveyor", "drill": "burner_drill",
    "bass": "stone_furnace", "marimba": "fabricator", "lead": "seed_library",
}


def write_midi(path, tracks, repeats=3):
    mid = mido.MidiFile(ticks_per_beat=TPB)
    meta = mido.MidiTrack()
    meta.append(mido.MetaMessage("set_tempo", tempo=TEMPO_US, time=0))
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
                s = int(round((start + r * BEATS) * TPB))
                e = int(round((start + length + r * BEATS) * TPB)) - 1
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
        n = w.getnframes()
        data = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float32) / 32768
        return data.reshape(-1, w.getnchannels())


def write_wav(path, data):
    data = np.clip(data, -1, 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(data.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((data * 32767).astype(np.int16).tobytes())


def to_ogg(wav_path, ogg_path, quality=3):
    subprocess.run(["oggenc", "-Q", "-q", str(quality), "-o", ogg_path, wav_path], check=True)


def main():
    if SWAP:
        LAYERS["piano"] = [(carrier_bass, 33, False, 100)]      # the always-on slot
        LAYERS["bass"] = [(piano_low, 0, False, 100)]           # the Stone Furnace slot
        GAIN["piano"], GAIN["bass"] = 0.55, 0.55
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    report = []
    for layer, parts in LAYERS.items():
        for v in range(3):
            tracks = []
            for (gen, program, drums, volume) in parts:
                prog = program
                if layer == "lead" and v == 1:
                    prog = 71          # clarinet for the lyrical melody
                tracks.append((gen(v), prog, drums, volume))
            base = os.path.join(TMP, "%s_%d" % (layer, v))
            write_midi(base + ".mid", tracks)
            render(base + ".mid", base + "_full.wav")
            full = read_wav(base + "_full.wav")
            loop = full[LOOP_SAMPLES:2 * LOOP_SAMPLES].copy()   # middle loop: tails wrap around
            if len(loop) < LOOP_SAMPLES:
                loop = np.pad(loop, ((0, LOOP_SAMPLES - len(loop)), (0, 0)))
            # seamless seam: fade the loop's last 23 ms into exactly what preceded its
            # first sample in the render, so end -> start is continuous
            xf = 512
            fade = np.linspace(0, 1, xf)[:, None]
            loop[-xf:] = loop[-xf:] * (1 - fade) + full[LOOP_SAMPLES - xf:LOOP_SAMPLES] * fade
            # normalise each loop to a common RMS so the in-game gains mean something
            rms = float(np.sqrt(np.mean(loop ** 2))) or 1e-9
            loop = loop * (0.12 / rms)
            peak = float(np.max(np.abs(loop)))
            if peak > 0.95:
                loop = loop * (0.95 / peak)
            # seam check: the jump from the last sample back to the first, compared
            # with the largest ordinary sample-to-sample step inside the loop
            step = float(np.max(np.abs(np.diff(loop, axis=0))))
            seam = float(np.max(np.abs(loop[0] - loop[-1]))) / max(step, 1e-9)
            write_wav(base + ".wav", loop)
            to_ogg(base + ".wav", os.path.join(OUT, "%s_%d.ogg" % (layer, v)))
            report.append((layer, v, rms, peak, seam))
    with open(os.path.join(OUT, "music.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/compose.py (docs/MUSIC.md)\nreturn {\n")
        f.write("  bpm = %d, beats = %d, loopSamples = %d, sampleRate = %d,\n" % (BPM, BEATS, LOOP_SAMPLES, SR))
        f.write("  variants = 3,\n  layers = {\n")
        for layer in LAYERS:
            b = BUILDING.get(layer)
            f.write('    { id = "%s", gain = %.2f, building = %s },\n' % (layer, GAIN[layer], ('"%s"' % b) if b else "nil"))
        f.write("  },\n}\n")
    for r in report:
        print("%-8s v%d  rms %.3f  peak %.3f  seam/step %.2f" % r)


if __name__ == "__main__":
    main()
