"""Compose and render the adaptive soundtrack in 6/8 (docs/MUSIC.md).

Meter 6/8: two lilting beats per bar (1 2 3 | 4 5 6). Eighth note = 222 ms
(270 eighths per minute, dotted quarter = 90). Everything is written in EIGHTH
NOTES over one shared 16-bar song in D major, one chord per bar:

    A:  D | A/C# | Bm | G  | D/F# | G    | Em7 | A
    B:  G | A    | F#m| Bm | Em   | A/C# | D   | A7

Every layer has 5 variants (the game picks one per building type per run) and a
NIGHT twin of each: the same notes on softer instruments (harp, choir, electric
piano, celesta, pan flute, triangle), crossfaded in as it gets dark.

Every note is drawn from the bar's chord (or is a passing note in a melody),
never from an interval above the bass: over slash chords (A/C#, D/F#) a
"fifth above the bass" lands on a clashing major seventh.

Layers (instrument -> what it follows):
  pulse    cello, carries the beat, always playing
  core     warm pad + French horn chords            (Seed Vault)
  belt     shaker / hats / tambourine               (Conveyor Belts)
  drill    soft kick + woodblock                    (Burner Drill, Stone Crusher)
  low      piano, warm low-middle chords            (Stone Furnace)
  marimba  arpeggios                                (Fabricator)
  lead     flute / clarinet melody                  (the Core, D99)

(D100) The game no longer plays recorded loops: tools/music/sampler.py turns these
parts into notes + samples. render_loop() below is kept for comparison previews.

Old rendering: MIDI (mido) -> FluidSynth + FluidR3_GM. Each pattern is rendered
three times and the middle loop kept (tails wrap), then the seam is crossfaded.
Output: FL_OUT (default assets/music)/<layer>_<v>.ogg, <layer>_n<v>.ogg (night)
+ music.lua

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
BARS = 16                    # A section (8 bars) + B section (8 bars)
EIGHTHS = BAR * BARS
VARIANTS = 5
TPE = 240                    # MIDI ticks per eighth (480 per quarter)
SR = 22050
LOOP_SAMPLES = round(EIGHTHS * 60 / EIGHTH_BPM * SR)       # 470400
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
    # B section
    ("G", "G", ["G", "B", "D"]),
    ("A", "A", ["A", "C#", "E"]),
    ("F#", "F#", ["F#", "A", "C#"]),
    ("B", "B", ["B", "D", "F#"]),
    ("E", "E", ["E", "G", "B"]),
    ("C#", "A", ["A", "C#", "E"]),
    ("D", "D", ["D", "F#", "A"]),
    ("A", "A", ["A", "C#", "E", "G"]),
]


def chord_root_offsets():
    """Each bar's chord root in semitones from D, kept within a tritone (for
    transposing pitched sound effects in the game)."""
    out = []
    for (_, root, _) in CHORDS:
        d = (PC[root] - PC["D"]) % 12
        out.append(d - 12 if d > 6 else d)
    return out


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
    shapes = [[0, 7, 12], [0, 12, 7], [0, 7, 0], [0, 12, 0, 12, 0, 12], None]
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        lo = bass_note(bar, 40)
        notes = {0: lo, 12: lo + 12, 7: near_tone(bar, lo + 7)}
        shape = shapes[v]
        if shape is None:           # v4: long bowed notes, bass on 1 and fifth on 4
            ev.append((b0, 2.9, lo, 72)); ev.append((b0 + 3, 2.9, notes[7], 60))
            continue
        for k in range(6):
            ev.append((b0 + k, 0.92, notes[shape[k % len(shape)]], 70 if k in (0, 3) else 56))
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
        elif v == 2:    # rising arpeggio on 1, held chord on 4
            for k, n in enumerate(ch): ev.append((b0 + k, 1.0, n, 54))
            for n in ch: ev.append((b0 + 3, 2.7, n, 50))
        elif v == 3:    # broken chord rocking up and down
            for k, i in enumerate([0, 1, 2, 1, 2, 1]): ev.append((b0 + k, 1.0, ch[i], 56 if k in (0, 3) else 44))
        else:           # one deep chord a bar, the top note echoed on 4
            low_ch = chord_tones(bar, 50, 64)[:3]
            for n in low_ch: ev.append((b0, 5.8, n, 52))
            ev.append((b0 + 3, 2.7, ch[-1], 42))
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
        elif v == 2:    # with an added ninth on top
            root = PC[CHORDS[bar][1]]
            ninth = max(ch) + ((root + 2 - max(ch)) % 12)
            for n in ch + [ninth]: ev.append((b0, 6, n, 48))
        elif v == 3:    # notes enter one by one, like a slow strum
            for k, n in enumerate(ch): ev.append((b0 + k, 6 - k, n, 50))
        else:           # higher, brighter voicing
            for n in chord_tones(bar, 57, 72)[:4]: ev.append((b0, 6, n, 46))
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
        elif v == 2:    # tambourine on 4, cabasa eighths
            ev.append((b0 + 3, 0.5, 54, 58))
            for k in range(6): ev.append((b0 + k, 0.5, 69, 36))
        elif v == 3:    # skipping shaker: 1 . 3 4 . 6
            for k in (0, 2, 3, 5): ev.append((b0 + k, 0.5, 70, 62 if k in (0, 3) else 44))
        else:           # closed hats, open hat on 6
            for k in range(5): ev.append((b0 + k, 0.5, 42, 54 if k in (0, 3) else 34))
            ev.append((b0 + 5, 0.5, 46, 40))
        if bar in (7, 15):              # a little lift into the next section
            ev.append((b0 + 4.5, 0.5, 70, 48)); ev.append((b0 + 5.5, 0.5, 70, 52))
    return ev


def drill(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        if v == 0:      # kick on 1, side stick on 4
            ev += [(b0, 0.5, 36, 66), (b0 + 3, 0.5, 37, 58)]
        elif v == 1:    # kick 1 and 3, woodblock on 4 and 6
            ev += [(b0, 0.5, 36, 64), (b0 + 2, 0.5, 36, 50), (b0 + 3, 0.5, 77, 60), (b0 + 5, 0.5, 76, 48)]
        elif v == 2:    # woodblock tumble
            ev += [(b0, 0.5, 36, 60), (b0, 0.5, 77, 64), (b0 + 2, 0.5, 76, 46), (b0 + 3, 0.5, 77, 58), (b0 + 4, 0.5, 76, 44)]
        elif v == 3:    # kick on 1 and 4, low tom on 6
            ev += [(b0, 0.5, 36, 64), (b0 + 3, 0.5, 36, 54), (b0 + 5, 0.5, 45, 46)]
        else:           # kick on 1, woodblock off-beats
            ev += [(b0, 0.5, 36, 62), (b0 + 1, 0.5, 76, 44), (b0 + 4, 0.5, 76, 44), (b0 + 3, 0.5, 37, 50)]
        if bar in (7, 15):              # tom fill into the next section
            ev += [(b0 + 4, 0.5, 45, 50), (b0 + 5, 0.5, 47, 56)]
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
        elif v == 2:    # 1 . 3 4 . 6
            for k, i in ((0, 0), (2, 2), (3, 1), (5, 3)): ev.append((b0 + k, 1, t[i], 58))
        elif v == 3:    # zig-zag eighths
            for k, i in enumerate([0, 2, 1, 3, 2, 1]): ev.append((b0 + k, 1, t[i], 56 if k in (0, 3) else 44))
        else:           # sixteenth pairs on each beat, then a held note
            for s in (0, 3):
                ev += [(b0 + s, 0.5, t[0], 56), (b0 + s + 0.5, 0.5, t[2], 46), (b0 + s + 1, 2, t[1], 50)]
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
        # B section
        (8, 0, 1, "G", 5), (8, 1, 1, "B", 5), (8, 2, 1, "D", 6), (8, 3, 3, "B", 5),
        (9, 0, 2, "C#", 6), (9, 2, 1, "E", 6), (9, 3, 3, "A", 5),
        (10, 0, 1, "F#", 5), (10, 1, 1, "A", 5), (10, 2, 1, "C#", 6), (10, 3, 3, "A", 5),
        (11, 0, 2, "B", 5), (11, 2, 1, "D", 6), (11, 3, 3, "F#", 6),
        (12, 0, 1, "E", 6), (12, 1, 1, "D", 6), (12, 2, 1, "B", 5), (12, 3, 3, "G", 5),
        (13, 0, 2, "A", 5), (13, 2, 1, "C#", 6), (13, 3, 3, "E", 6),
        (14, 0, 1, "F#", 6), (14, 1, 1, "E", 6), (14, 2, 1, "D", 6), (14, 3, 3, "A", 5),
        (15, 0, 3, "C#", 6), (15, 3, 2, "B", 5), (15, 5, 1, "A", 5),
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
        # B section
        (8, 0, 3, "D", 5), (8, 3, 2, "B", 4), (8, 5, 1, "D", 5),
        (9, 0, 3, "E", 5), (9, 3, 3, "C#", 5),
        (10, 0, 2, "F#", 5), (10, 2, 1, "E", 5), (10, 3, 3, "C#", 5),
        (11, 0, 3, "D", 5), (11, 3, 3, "F#", 5),
        (12, 0, 2, "G", 5), (12, 2, 1, "F#", 5), (12, 3, 3, "E", 5),
        (13, 0, 3, "E", 5), (13, 3, 2, "C#", 5), (13, 5, 1, "E", 5),
        (14, 0, 3, "F#", 5), (14, 3, 3, "A", 5),
        (15, 0, 3, "E", 5), (15, 3, 3, "C#", 5),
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
        # B section
        (8, 0, 1, "D", 6), (8, 1, 1, "B", 5), (8, 2, 1, "G", 5), (8, 3, 1, "B", 5), (8, 4, 1, "D", 6), (8, 5, 1, "E", 6),
        (9, 0, 2, "C#", 6), (9, 2, 1, "A", 5), (9, 3, 2, "E", 5), (9, 5, 1, "A", 5),
        (10, 0, 1, "C#", 6), (10, 1, 1, "A", 5), (10, 2, 1, "F#", 5), (10, 3, 1, "A", 5), (10, 4, 1, "C#", 6), (10, 5, 1, "E", 6),
        (11, 0, 2, "D", 6), (11, 2, 1, "B", 5), (11, 3, 2, "F#", 5), (11, 5, 1, "B", 5),
        (12, 0, 1, "E", 6), (12, 1, 1, "B", 5), (12, 2, 1, "G", 5), (12, 3, 1, "B", 5), (12, 4, 1, "E", 6), (12, 5, 1, "D", 6),
        (13, 0, 2, "E", 6), (13, 2, 1, "C#", 6), (13, 3, 2, "A", 5), (13, 5, 1, "C#", 6),
        (14, 0, 1, "D", 6), (14, 1, 1, "A", 5), (14, 2, 1, "F#", 5), (14, 3, 1, "A", 5), (14, 4, 1, "D", 6), (14, 5, 1, "E", 6),
        (15, 0, 3, "C#", 6), (15, 3, 2, "A", 5), (15, 5, 1, "E", 5),
    ],
]

D_MAJOR = {PC[n] for n in ("D", "E", "F#", "G", "A", "B", "C#")}


def scale_step(n, direction):
    """The next D-major note above (direction 1) or below (-1) `n`."""
    m = n + direction
    while m % 12 not in D_MAJOR:
        m += direction
    return m


def generated_melody(style):
    """Two more melodies, built from the chords so they always fit:
    'call'  ocarina: long call-and-answer notes on 1 and 4, rising then settling
    'play'  recorder: playful rhythms, chord tones on the beats, scale steps between"""
    out = []
    rhythms = [[1, 1, 1, 3], [2, 1, 3], [1, 1, 1, 1, 1, 1], [3, 2, 1]]
    prev = note("A", 5)
    for bar in range(BARS):
        phrase = bar % 8
        contour = note("F#", 5) + int(round(6 * np.sin(np.pi * phrase / 7.0)))   # arch over each section
        tones = chord_tones(bar, note("D", 5), note("E", 6))
        root_hi = [n for n in tones if n % 12 == PC[CHORDS[bar][1]]]
        if style == "call":
            if phrase == 7:                                          # end each section on a long root
                out.append((bar * BAR, 6, min(root_hi, key=lambda n: abs(n - prev)), 0))
                continue
            a = min(tones, key=lambda n: abs(n - contour) + 0.3 * abs(n - prev))
            i = tones.index(a)
            b = tones[max(0, min(len(tones) - 1, i + (1 if phrase < 4 else -1)))]
            out += [(bar * BAR, 3, a, 0), (bar * BAR + 3, 2, b, 0), (bar * BAR + 5, 1, scale_step(b, 1 if phrase < 4 else -1), 0)]
            prev = b
        else:
            if phrase == 7:
                out += [(bar * BAR, 3, min(root_hi, key=lambda n: abs(n - prev)), 0),
                        (bar * BAR + 3, 3, min(tones, key=lambda n: abs(n - prev - 4)), 0)]
                continue
            pos, cur = 0, min(tones, key=lambda n: abs(n - contour) + 0.3 * abs(n - prev))
            for k, length in enumerate(rhythms[bar % 4]):
                if pos in (0, 3):                                    # strong beats: chord tones
                    cur = min(tones, key=lambda n: abs(n - cur))
                out.append((bar * BAR + pos, length, cur, 0))
                cur = scale_step(cur, 1 if (phrase < 4) == (k % 2 == 0) else -1)
                pos += length
            prev = out[-1][2]
    return out


MELODY_PITCHED = {3: generated_melody("call"), 4: generated_melody("play")}


def lead(v):
    if v in MELODY_PITCHED:
        return [(s, length * 0.95, n, 74 if (s % BAR) in (0, 3) else 62) for (s, length, n, _) in MELODY_PITCHED[v]]
    return [(bar * BAR + s, length * 0.95, note(n, o), 74 if s in (0, 3) else 62)
            for (bar, s, length, n, o) in MELODY[v]]


# ---------------------------------------------------------------------------
# D99: four layers for the overhaul, each in a register that was still free
# ---------------------------------------------------------------------------
def voice_led(lo, hi, start):
    """One chord tone per bar between lo..hi, each the closest to the last (a smooth line)."""
    out, prev = [], start
    for bar in range(BARS):
        tones = chord_tones(bar, lo, hi)
        prev = min(tones, key=lambda n: (abs(n - prev), -n))
        out.append(prev)
    return out


def farm(v):
    """Strings: long notes above the pad (Greenhouse, Harvester, water)."""
    ev = []
    top = voice_led(69, 81, note("F#", 5))
    for bar in range(BARS):
        b0 = bar * BAR
        hi = top[bar]
        lo2 = max(n for n in chord_tones(bar, hi - 9, hi - 1))       # the chord tone below
        if v == 0:      # a held pair, whole bar
            ev += [(b0, 6, lo2, 50), (b0, 6, hi, 54)]
        elif v == 1:    # a swell on each beat
            for st, vel in ((0, 54), (3, 44)):
                ev += [(b0 + st, 3, lo2, vel), (b0 + st, 3, hi, vel + 4)]
        elif v == 2:    # a high descant, one note a bar
            ev.append((b0, 6, voice_led(76, 88, note("A", 5))[bar], 50))
        elif v == 3:    # the pair, its top note moving on 4
            nxt = [n for n in chord_tones(bar, hi + 1, hi + 9)]
            ev += [(b0, 6, lo2, 48), (b0, 3, hi, 54), (b0 + 3, 3, nxt[0] if nxt else hi, 50)]
        else:           # octaves, long
            ev += [(b0, 6, hi - 12, 46), (b0, 6, hi, 50)]
    return ev


def power(v):
    """Vibraphone: shimmering figures, three against the 6/8's two (Electric Drill, Wind Turbine, Battery)."""
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        t = chord_tones(bar, 67, 86)
        if v == 0:      # three quarter notes, rising
            for k in range(3): ev.append((b0 + 2 * k, 2, t[k], 54 if k == 0 else 44))
        elif v == 1:    # three quarter notes, falling
            for k in range(3): ev.append((b0 + 2 * k, 2, t[3 - k], 54 if k == 0 else 44))
        elif v == 2:    # four dotted eighths across the bar
            for k, i in enumerate((0, 2, 1, 3)): ev.append((b0 + 1.5 * k, 1.5, t[i], 52 if k == 0 else 42))
        elif v == 3:    # a repeated-note hum, then a held note
            for st in (0, 3):
                ev += [(b0 + st, 0.5, t[2], 50), (b0 + st + 0.5, 0.5, t[2], 38), (b0 + st + 1, 2, t[1], 44)]
        else:           # one ringing bell on each beat
            ev += [(b0, 3, t[3], 50), (b0 + 3, 3, t[1], 42)]
    return ev


def garden(v):
    """Glockenspiel: a few high sparkles a bar (Flower Beds, Beehives, decorations)."""
    rng = np.random.RandomState(40 + v)
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        t = chord_tones(bar, 86, 100)
        if v == 0:      # two notes somewhere in the bar
            for st in sorted(rng.choice(6, 2, replace=False)):
                ev.append((b0 + st, 1, t[rng.randint(len(t))], 46))
        elif v == 1:    # a rising flourish on 4, every other bar
            if bar % 2 == 1:
                for k in range(3): ev.append((b0 + 3 + 0.5 * k, 0.5, t[k], 40 + 4 * k))
            else:
                ev.append((b0, 2, t[1], 44))
        elif v == 2:    # a twinkle on 1, an octave apart
            ev += [(b0, 1, t[0], 46), (b0 + 0.5, 1, t[0] + 12 if t[0] + 12 <= 103 else t[-1], 38)]
        elif v == 3:    # three soft sixteenths, scattered
            for st in sorted(rng.choice(12, 3, replace=False)):
                ev.append((b0 + 0.5 * st, 0.5, t[rng.randint(len(t))], 38))
        else:           # one note a bar, and a falling run every other bar
            ev.append((b0, 2, t[-1], 44))
            if bar % 2 == 1:
                for k in range(4): ev.append((b0 + 4 + 0.5 * k, 0.5, t[-1 - k] if k < len(t) else t[0], 42 - 3 * k))
    return ev


def ruins(v):
    """French horn: a countermelody answering the Core's tune (restored ruins and Landmarks).
    Low and warm, mostly where the melody holds, so the two talk rather than collide."""
    ev = []
    line, prev = [], note("A", 4)
    for bar in range(BARS):                  # an arch over each 8-bar section, moving smoothly
        contour = note("D", 4) + 3 + 5 * np.sin(np.pi * (bar % 8) / 7.0)
        prev = min(chord_tones(bar, 55, 71), key=lambda m: abs(m - contour) + 0.6 * abs(m - prev))
        line.append(prev)
    for bar in range(BARS):
        b0 = bar * BAR
        n = line[bar]
        if v == 0:      # one long note a bar
            ev.append((b0, 6, n, 56))
        elif v == 1:    # an answer on 4
            ev.append((b0 + 3, 3, n, 58))
        elif v == 2:    # two notes a bar, stepping to the next chord tone
            other = [m for m in chord_tones(bar, n - 5, n + 5) if m != n]
            ev += [(b0, 3, n, 56), (b0 + 3, 3, min(other, key=lambda m: abs(m - n)), 50)]
        elif v == 3:    # the old horn part from the Core: a held pair
            for m in chord_tones(bar, 55, 64)[:2]: ev.append((b0, 6, m, 46))
        else:           # a call every other bar, with a passing pickup into the next
            if bar % 2 == 0:
                nxt = line[(bar + 1) % BARS]
                ev += [(b0, 5, n, 58), (b0 + 5, 1, scale_step(nxt, -1 if nxt > n else 1), 48)]
            else:
                ev.append((b0, 4, n, 52))
    return ev


def silent(v):
    """No notes (the drums at night, the choir by day; D101)."""
    return []


# layer -> parts: (generator, GM program, is_drums, channel volume)
LAYERS = {
    "pulse":   [(pulse, 42, False, 100)],                       # cello
    "core":    [(core, 89, False, 80)],                         # warm pad (the horn moved to Ruins, D99)
    "belt":    [(belt, 0, True, 90)],
    "drill":   [(drill, 0, True, 90)],
    "low":     [(low, 0, False, 90)],                           # piano
    "marimba": [(marimba, 12, False, 85)],
    "lead":    [(lead, 73, False, 95)],                         # flute (variant 1: clarinet)
    "farm":    [(farm, 48, False, 85)],                         # strings
    "power":   [(power, 11, False, 85)],                        # vibraphone
    "garden":  [(garden, 9, False, 80)],                        # glockenspiel
    "ruins":   [(ruins, 60, False, 90)],                        # French horn
    "choir":   [(silent, 52, False, 80)],                       # (night only: see NIGHT)
}
LEAD_PROGRAMS = [73, 71, 73, 79, 74]      # flute, clarinet, flute, ocarina, recorder


def night_of(gen, vel=0.8, octave=0, length=None):
    """The same notes, softer (and optionally an octave up / held longer)."""
    def g(v):
        return [(st, length or ln, n + octave, max(1, int(vl * vel))) for (st, ln, n, vl) in gen(v)]
    return g


def night_belt(v):
    """Night 'percussion': a triangle twinkle instead of shakers."""
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        if v % 2 == 0: ev.append((b0, 0.5, 81, 34))
        else: ev += [(b0, 0.5, 80, 34), (b0 + 3, 0.5, 80, 26)]
        if v >= 2: ev += [(b0 + k, 0.5, 70, 18) for k in (1, 2, 4, 5)]
    return ev


def night_drill(v):
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        ev.append((b0, 0.5, 36, 40))
        if v % 2 == 1: ev.append((b0 + 3, 0.5, 37, 26))
    return ev


def simple(gen, length=2.85):
    """The night's simpler version of a part: at most one note (or chord) a beat. In
    each half bar the first note or chord moves onto the beat and is held to the next."""
    def g(v):
        out, seen = [], set()
        for (st, ln, n, vel) in sorted(gen(v)):
            half = int(st // 3)
            first = min(e[0] for e in gen_cache(gen, v) if int(e[0] // 3) == half)
            if abs(st - first) < 1e-6:
                out.append((half * 3.0, length, n, vel))
                seen.add(half)
        return out
    return g


_cache = {}


def gen_cache(gen, v):
    key = (id(gen), v)
    if key not in _cache:
        _cache[key] = gen(v)
    return _cache[key]


def choir(v):
    """Night (D101): a soft choir singing the chords, everywhere, as it gets dark."""
    ev = []
    prev = note("F#", 4)
    for bar in range(BARS):
        b0 = bar * BAR
        ts = chord_tones(bar, 55, 72)
        top = min(ts, key=lambda n: (abs(n - prev), -n))
        prev = top
        below = [n for n in ts if n < top][-2:]
        voicing = below + [top]
        if v in (0, 3):                       # held all bar
            for n in voicing: ev.append((b0, 5.8, n, 50))
        elif v in (1, 4):                     # a breath on each beat
            for st in (0, 3):
                for n in voicing: ev.append((b0 + st, 2.8, n, 50 if st == 0 else 44))
        else:                                 # the top voice moves on 4
            for n in below: ev.append((b0, 5.8, n, 48))
            ev.append((b0, 2.8, top, 52))
            nxt = [n for n in ts if n > top]
            ev.append((b0 + 3, 2.8, nxt[0] if nxt else top, 48))
    return ev


# the night arrangement: same chords and lines, softer instruments
NIGHT = {             # D101: simpler (one note or chord a beat), drums quiet, a choir everywhere
    "pulse":   [(night_of(simple(pulse), 0.75, 12), 46, False, 95)],         # harp
    "core":    [(night_of(core, 0.6), 88, False, 75)],                       # new-age pad (the choir has its own layer)
    "belt":    [(silent, 0, True, 80)],
    "drill":   [(silent, 0, True, 80)],
    "low":     [(night_of(simple(low), 0.75), 4, False, 85)],                # electric piano
    "marimba": [(night_of(simple(marimba), 0.7), 8, False, 85)],             # celesta
    "lead":    [(night_of(simple(lead), 0.85), 75, False, 95)],              # pan flute
    "farm":    [(night_of(simple(farm), 0.8), 49, False, 85)],               # slow strings
    "power":   [(night_of(simple(power), 0.75), 10, False, 85)],             # music box
    "garden":  [(night_of(simple(garden), 0.75, -12), 108, False, 85)],      # kalimba
    "ruins":   [(night_of(simple(ruins), 0.8), 69, False, 90)],              # English horn
    "choir":   [(choir, 52, False, 80)],                                     # choir aahs
}

MINOR_LAYERS = ("pulse", "core", "low", "marimba", "lead", "farm", "power", "garden", "ruins", "choir",
                "rain", "breeze", "storm", "smog")   # pitched ones
GAIN = {"pulse": 0.45, "core": 0.55, "belt": 0.45, "drill": 0.55, "low": 0.50, "marimba": 0.55, "lead": 0.35,
        "farm": 0.40, "power": 0.45, "garden": 0.40, "ruins": 0.50,
        "rain": 0.35, "breeze": 0.30, "storm": 0.50, "smog": 0.50, "choir": 0.40}
# playtest #7 (D107): how often a layer sits out an 8-bar phrase, so the song breathes.
# The melody rests the most (playtest #8: it plays about a third of the time, at half the volume); the cello, the Core's pad, the choir and the weather never.
RESTS = {"lead": 0.7, "belt": 0.3, "drill": 0.3, "low": 0.3, "marimba": 0.3, "farm": 0.3,
         "power": 0.3, "garden": 0.35, "ruins": 0.35}
# layers the game turns up from the weather and threats, not from buildings (D99)
CUES = {"rain": "rain", "breeze": "wind", "storm": "storm", "smog": "smoglings"}
# What each layer follows (D99): a group of building types (entity types: a Fast Belt is a
# conveyor, a Geared Drill a burner_drill, a Brick Furnace a stone_furnace). Splitters,
# junctions and underground belts sit between belts, which already play the Belt layer.
BUILDINGS = {"core": ["core"], "lead": ["core"], "belt": ["conveyor"],
             "drill": ["burner_drill", "stone_crusher"], "low": ["stone_furnace"],
             "marimba": ["fabricator"],
             "farm": ["greenhouse", "harvester", "irrigator", "bloom_sprinkler", "water_pump"],
             "power": ["electric_drill", "wind_turbine", "battery"],
             "garden": ["flower_bed", "beehive", "statue", "fountain", "bench"],
             "ruins": ["ruin", "landmark"]}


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
    for name in ("pulse", "core", "low", "marimba", "farm", "power", "garden", "choir"):
        gen = (NIGHT if name == "choir" else LAYERS)[name][0][0]
        for v in range(VARIANTS):
            for (s, l, n, _) in gen(v):
                bar = int(s // BAR) % BARS
                pcs = {PC[p] for p in CHORDS[bar][2]}
                root = PC[CHORDS[bar][1]]
                if n % 12 not in pcs and n % 12 != (root + 2) % 12:   # added 9th allowed (core v2)
                    bad.append((name, v, bar, n))
    return bad


def render_loop(name, tracks):
    """Render `tracks` to OUT/<name>.ogg as a seamless loop. Returns the seam ratio."""
    base = os.path.join(TMP, name)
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
    subprocess.run(["oggenc", "-Q", "-q", "2", "-o", os.path.join(OUT, name + ".ogg"), base + ".wav"], check=True)
    return seam


# ---------------------------------------------------------------------------
# D99: the minor version, crossfaded in near the Blight and in storms.
# Same bass notes and chord roots in every bar (so the cello, the drums and the
# sound effects fit both, and the crossfade stays smooth); mostly the thirds darken:
#   A:  Dm | A/C# | Bm7b5 | Gm | D7/F# | Gm | Em7b5 | A
#   B:  Gm | A    | F#m7b5| Bm7b5 | Em7b5 | A/C# | Dm | A7
# Every part is written in major and moved into minor note by note with the bar's
# scale below: a note that isn't in it goes down a semitone (F# -> F, B -> Bb,
# C# -> C) unless the bar's chord keeps it (C# over A, B over Bm7b5, F# over D7).
# ---------------------------------------------------------------------------
def _pcs(*names):
    return {PC[n] for n in names}


NAT = ("D", "E", "F", "G", "A", "A#", "C")           # D natural minor (A# = Bb)
MEL = ("D", "E", "F", "G", "A", "B", "C#")           # over A: melodic minor
MINOR_SCALES = [
    _pcs(*NAT), _pcs(*MEL), _pcs("B", "C#", "D", "E", "F", "G", "A"), _pcs(*NAT),
    _pcs("D", "E", "F#", "G", "A", "A#", "C"), _pcs(*NAT), _pcs("E", "F#", "G", "A", "A#", "C", "D"), _pcs(*MEL),
    _pcs(*NAT), _pcs(*MEL), _pcs("F#", "G#", "A", "B", "C", "D", "E"), _pcs("B", "C#", "D", "E", "F", "G", "A"),
    _pcs("E", "F#", "G", "A", "A#", "C", "D"), _pcs(*MEL), _pcs(*NAT), _pcs(*MEL),
]
MINOR_CHORDS = [
    ["D", "F", "A"], ["A", "C#", "E"], ["B", "D", "F", "A"], ["G", "A#", "D"],
    ["F#", "A", "C", "D"], ["G", "A#", "D"], ["E", "G", "A#", "D"], ["A", "C#", "E"],
    ["G", "A#", "D"], ["A", "C#", "E"], ["F#", "A", "C", "E"], ["B", "D", "F", "A"],
    ["E", "G", "A#", "D"], ["A", "C#", "E"], ["D", "F", "A"], ["A", "C#", "E", "G"],
]


def minor_note(bar, n):
    sc = MINOR_SCALES[bar]
    if n % 12 in sc:
        return n
    if (n - 1) % 12 in sc:
        return n - 1
    return n + 1 if (n + 1) % 12 in sc else n


def minorize(events):
    return [(st, ln, minor_note(int(st // BAR) % BARS, n), vel) for (st, ln, n, vel) in events]


def check_minor():
    """Every minor accompaniment note is a tone of its bar's minor chord (or the added 9th)."""
    bad = []
    for name in ("pulse", "core", "low", "marimba", "farm", "power", "garden", "choir"):
        for v in range(VARIANTS):
            for (s, l, n, _) in minorize((NIGHT if name == "choir" else LAYERS)[name][0][0](v)):
                bar = int(s // BAR) % BARS
                pcs = {PC[p] for p in MINOR_CHORDS[bar]}
                if n % 12 not in pcs and n % 12 != (PC[CHORDS[bar][1]] + 2) % 12:
                    bad.append((name, v, bar, n))
    return bad


# ---------------------------------------------------------------------------
# D99 step 4: weather and threats. Not tied to buildings: the game turns them up
# from the weather (rain, wind, storms) and the nearest Smogling.
# ---------------------------------------------------------------------------
def rain(v):
    """A soft halo pad, high and still, while it rains."""
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        t = chord_tones(bar, 69, 84)
        if v % 2 == 0:
            ev += [(b0, 6, t[0], 46), (b0, 6, t[2], 42)]
        else:
            ev += [(b0, 3, t[1], 44), (b0 + 3, 3, t[2 if v < 3 else 0], 40)]
        if v >= 3 and bar % 2 == 1:
            ev.append((b0 + 3, 3, t[-1], 34))
    return ev


def breeze(v):
    """Wind chimes: a few high bells, here and there."""
    rng = np.random.RandomState(70 + v)
    ev = []
    for bar in range(BARS):
        b0 = bar * BAR
        t = chord_tones(bar, 79, 93)
        for st in sorted(rng.choice(12, 1 + (bar + v) % 3, replace=False)):
            ev.append((b0 + 0.5 * st, 2, t[rng.randint(len(t))], 30 + rng.randint(14)))
    return ev


def storm(v):
    """Timpani rolls on the root and low strings on root and fifth: tense, but only
    roots and fifths, so it fits the major and the minor key. -> (timpani, strings)"""
    timp, strs = [], []
    for bar in range(BARS):
        b0 = bar * BAR
        root = note(CHORDS[bar][1], 2)
        while root < 38: root += 12
        while root > 49: root -= 12
        fifth = root + 7
        if v == 2:
            strs += [(b0, 3, root + 12, 52), (b0 + 3, 3, fifth + 12, 46)]
        else:
            strs += [(b0, 6, root + 12, 52), (b0, 6, fifth + 12, 44)]
        drum = root if root <= 45 else root - 12
        if v in (0, 3) or bar % 2 == 1:       # a roll swelling into the next bar
            for k in range(6):
                timp.append((b0 + 3 + 0.5 * k, 0.5, drum, 40 + 8 * k))
        else:
            timp.append((b0, 1, drum, 70))
    return timp, strs


def smog(v):
    """Low brass pulses and pizzicato strings: something's coming. Roots and fifths
    only. -> (brass, pizzicato)"""
    brass, pizz = [], []
    for bar in range(BARS):
        b0 = bar * BAR
        root = note(CHORDS[bar][1], 2)
        while root < 40: root += 12
        while root > 51: root -= 12
        fifth = root + 7
        brass += [(b0, 1, root, 64), (b0 + 3, 1, root if v % 2 == 0 else fifth, 56)]
        pattern = [(0, root + 12), (1, fifth + 12), (2, root + 24), (3, fifth + 12), (4, root + 12), (5, fifth + 12)]
        if v >= 3:
            pattern = [(0, root + 12), (2, fifth + 12), (3, root + 12), (5, fifth + 12)]
        for st, n in pattern:
            pizz.append((b0 + st, 0.5, n, 58 if st in (0, 3) else 46))
    return brass, pizz


def _part(gen, k):
    def g(v):
        return gen(v)[k]
    return g


LAYERS.update({
    "rain":   [(rain, 94, False, 80)],                                   # halo pad
    "breeze": [(breeze, 14, False, 70)],                                 # tubular bells, as wind chimes
    "storm":  [(_part(storm, 0), 47, False, 90), (_part(storm, 1), 48, False, 85)],
    "smog":   [(_part(smog, 0), 57, False, 90), (_part(smog, 1), 45, False, 85)],
})
NIGHT.update({
    "rain":   [(night_of(rain, 0.85), 94, False, 80)],
    "breeze": [(night_of(breeze, 0.85), 14, False, 70)],
    "storm":  [(_part(storm, 0), 47, False, 90), (_part(storm, 1), 48, False, 85)],
    "smog":   [(_part(smog, 0), 57, False, 90), (_part(smog, 1), 45, False, 85)],
})


# ---------------------------------------------------------------------------
# D99 step 5: stingers. A short phrase for a big moment, starting on the next beat,
# written for every beat of the song (so it's always in the chord that's playing).
# ---------------------------------------------------------------------------
STINGERS = {          # name -> priority (a lower one doesn't play over a higher one)
    "point": 1, "ruin": 2, "heart": 3, "landmark": 3, "landmark_final": 4,
    "medal_1": 5, "medal_2": 5, "medal_3": 6,
}


def stinger(name, start):
    """{program: [(t, len, note, vel)]} for the stinger starting at eighth `start` of the song.
    t is from the stinger's start; every note fits the chord playing at its time."""
    def bar(t):
        return int(((start + t) % EIGHTHS) // BAR)

    def tones(t, lo, hi):
        return chord_tones(bar(t), lo, hi)

    def root(t, lo, hi):
        return [n for n in tones(t, lo, hi) if n % 12 == PC[CHORDS[bar(t)][1]]][0]

    out = {}

    def add(program, t, ln, n, vel):
        out.setdefault(program, []).append((t, ln, n, vel))

    if name == "point":
        ts = tones(0, 81, 98)
        add(9, 0, 0.5, ts[1], 84); add(9, 0.5, 2.5, ts[-1], 92)
        add(8, 0.5, 2.5, ts[-1] - 12, 60)
    elif name == "ruin":
        ts = tones(0, 62, 86)
        for k in range(6): add(46, 0.5 * k, 3, ts[k], 70 + 3 * k)
        add(9, 3, 3, tones(3, 86, 98)[0], 80)
    elif name in ("landmark", "landmark_final", "medal_1", "medal_2", "medal_3", "heart"):
        big = name in ("landmark_final", "medal_3")
        if name == "landmark":
            r = root(0, 55, 67)
            add(60, 0, 1.5, r, 92); add(60, 1.5, 0.5, near_tone(bar(1.5), r + 7), 84)
            add(60, 2, 4, r + 12, 96)
            for n in tones(0, 62, 74)[:3]: add(48, 0, 6, n, 58)
            add(47, 0, 2, root(0, 38, 49), 80)
        elif name == "heart":
            ts = tones(0, 62, 79)
            for k in range(3): add(48, k, 1, ts[k], 66 + 6 * k)
            for n in tones(3, 62, 79)[:3]: add(48, 3, 6, n, 70)
            for k, n in enumerate(tones(3, 86, 98)[:3]): add(9, 3 + 0.5 * k, 2, n, 76)
        else:                                   # medals and the last Landmark stage: brass
            steps = {"medal_1": [(0, 1, 0), (1, 1, 2), (2, 4, 3)],
                     "medal_2": [(0, 0.5, 0), (0.5, 0.5, 1), (1, 0.5, 2), (1.5, 0.5, 3), (2, 4, 3)],
                     "medal_3": [(0, 0.5, 0), (0.5, 0.5, 1), (1, 0.5, 2), (1.5, 0.5, 3), (2, 1, 4), (3, 6, 5)],
                     "landmark_final": [(0, 1, 0), (1, 1, 2), (2, 1, 3), (3, 6, 5)]}[name]
            for (t, ln, i) in steps:
                ts = tones(t, 62, 86)
                add(56, t, ln, ts[min(i, len(ts) - 1)], 96)
            hit = 3 if big else 2
            for n in tones(hit, 55, 72)[:4]: add(61, hit, 4 if not big else 6, n, 78)
            if big:
                for n in tones(0, 55, 72)[:4]: add(61, 0, 3, n, 70)
                r = root(0, 38, 49)
                for k in range(6): add(47, 0.5 * k, 0.5, r, 50 + 9 * k)
                add(47, 3, 2, root(3, 38, 49), 104)
                add(None, 3, 2, 49, 90)                       # crash cymbal
                for n in tones(3, 62, 79)[:3]: add(48, 3, 6, n, 64)
                for k, n in enumerate(tones(3, 86, 98)[:3]): add(9, 3 + 0.5 * k, 2, n, 72)
            elif name == "medal_2":
                add(47, 2, 2, root(2, 38, 49), 90)
    return out


def stinger_minor(name, start, events):
    """The minor-key pitches of a stinger's notes (a cured Heart always sounds major)."""
    out = []
    for (t, ln, n, vel) in events:
        b = int(((start + t) % EIGHTHS) // BAR)
        out.append(n if name == "heart" else minor_note(b, n))
    return out


def write_meta():
    """assets/music/music.lua: the song (tempo, chords) and its layers, for the game."""
    with open(os.path.join(OUT, "music.lua"), "w") as f:
        f.write("-- GENERATED by tools/music/compose.py (docs/MUSIC.md)\n")
        f.write("-- Meter 6/8. 'beats' are EIGHTH notes here; grid = sound-effect snap (a 16th).\n")
        f.write("-- The notes are in notes.lua (tools/music/sampler.py); the game plays them itself (D100).\n")
        f.write("return {\n  meter = \"6/8\",\n")
        f.write("  bpm = %d, beats = %d, beatsPerBar = %d, grid = 0.5, variants = %d,\n" % (EIGHTH_BPM, EIGHTHS, BAR, VARIANTS))
        f.write("  chordRoots = { %s },\n" % ", ".join(str(x) for x in chord_root_offsets()))
        f.write("  layers = {\n")
        for layer in LAYERS:
            b = BUILDINGS.get(layer)
            extra = ""
            if layer in ("pulse", "choir"):
                extra += ", always = true"
            if layer in CUES:
                extra += ', cue = "%s"' % CUES[layer]
            if layer in RESTS:
                extra += ", rest = %.2f" % RESTS[layer]
            if layer in MINOR_LAYERS:
                extra += ", minor = true"
            f.write('    { id = "%s", gain = %.2f, buildings = %s%s },\n' % (
                layer, GAIN[layer], ("{ %s }" % ", ".join('"%s"' % x for x in b)) if b else "nil", extra))
        f.write("  },\n}\n")


VOICE_PROGRAMS = (52, 53, 54)   # choir aahs, voice oohs, synth voice


def check_choir_reserved():
    """D102: only the night choir layer may use a choir or voice sound."""
    bad = []
    for table in (LAYERS, NIGHT):
        for layer, parts in table.items():
            for (_, program, drums, _) in parts:
                if not drums and program in VOICE_PROGRAMS and layer != "choir":
                    bad.append(layer)
    for p in LEAD_PROGRAMS:
        if p in VOICE_PROGRAMS:
            bad.append("lead")
    for name in STINGERS:
        for start in range(0, EIGHTHS, 3):
            if any(p in VOICE_PROGRAMS for p in stinger(name, start)):
                bad.append("stinger " + name)
                break
    return bad


def main():
    reserved = check_choir_reserved()
    if reserved:
        raise SystemExit("D102: the choir is reserved for the night background music, but these use it: %r" % reserved)
    bad = check_consonance() + check_minor()
    if bad:
        raise SystemExit("non-chord tones in accompaniment: %r" % bad[:8])
    os.makedirs(OUT, exist_ok=True)
    write_meta()
    print("wrote", os.path.join(OUT, "music.lua"), "- now run tools/music/sampler.py for the notes and samples")


if __name__ == "__main__":
    main()
