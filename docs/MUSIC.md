# Music & sound design

Decisions D50–D56, D61, D67, D75, D99, D100 in [DECISIONS.md](DECISIONS.md). Status: **built.** The game plays
the music itself, note by note, from a small bank of recorded notes (D100). Previews recorded from the game's own
output are in `progress/music/`.

## Direction

- **Not chiptune.** Chill, light and **forward moving** (D51).
- What to take from the references: **bright woodwinds and brass**, a **driving rhythm** and a **soaring melody** (from *Shimmering Sunshine*, Kevin Day), plus Forager's easy, light mood.
- **Palette: a blend.** Acoustic instruments (woodwinds, brass, mallets, piano) over soft pads and gentle beats.
- **Meter 6/8**, eighth note = 222 ms (dotted quarter = 90): two lilting beats per bar. **D major.**
- **A cello carries the beat**, always playing: bass note → fifth → octave, six flowing eighths per bar. Over the slash chords the 'fifth' becomes the nearest chord tone, so nothing clashes.
- **The choir is reserved for the night-time background music** (D102). No building layer, stinger or other
  part may use a choir or voice sound (GM 52–54: choir aahs, voice oohs, synth voice). The composer refuses to build
  if one does.
- **One song for every level** (D99): a 16-bar song (about 21 s), an **A section** (D A/C# Bm G D/F# G Em7 A) and a **B section** (G A F#m Bm Em A/C# D A7). The music grows as you unlock buildings.

## The factory is the ensemble (D52)

- Every layer follows a **group of buildings** and fades with your distance from the nearest *working* one: full within 3 tiles, silent beyond 10. Idle machines fall silent, so you can hear when something stops.
- Each layer has **5 variants**; one is picked per run from the run's seed. Every part is written over the same chords, key and tempo, so any combination works.
- **Night** (D101): as it gets dark, more and more notes go to the night arrangement (a chord's notes go together, so
  nothing doubles), and night is quieter and simpler:
  - **slower:** the tempo eases from 90 to 66 dotted quarters a minute (and back at dawn). Hand-mining and
    hand-crafting keep time with it, so they're slower at night too;
  - **a choir** sings the chords everywhere;
  - **simpler parts:** each plays at most one note or chord a beat (the first of each half bar, held);
  - **the drums go quiet;**
  - **fewer at once:** only the nearest 3 building groups play (the Core's pad and melody count as one).
- **Breaks** (D107, D110): parts rest for whole 8-bar phrases, each layer at its own times so they don't all stop
  together. The melody plays about 40% of the time at half the volume it had (up to 3 rests in a row); the machine,
  farm, garden and ruin parts rest about a third of the time (at most 2 in a row). The cello, the Core's pad, the
  choir and the weather never rest.

| Layer | Day | Night | Follows |
|---|---|---|---|
| Pulse | Cello | Harp | Always on |
| Choir | (silent) | Choir (reserved for this layer, D102) | Always on, at night (D101) |
| Core | Warm pad | New-age pad | The Core |
| Lead | Flute, clarinet, ocarina or recorder (by variant) | Pan flute | The Core (research happens there) |
| Belt | Shaker, hats, tambourine | (quiet) | Conveyor Belts (all tiers) |
| Drill | Soft kick + woodblock | (quiet) | Burner and Geared Drills, Stone Crusher |
| Low | Piano | Electric piano | Stone and Brick Furnaces |
| Marimba | Marimba | Celesta | Fabricator |
| Farm | Strings | Slow strings | Greenhouse, Harvester, Irrigator, Bloom Sprinkler, Water Pump |
| Power | Vibraphone | Music box | Working Electric Drills; Wind Turbines on a pole network; charged Batteries |
| Garden | Glockenspiel | Kalimba | Flower Beds set to a colour, busy Beehives, Statue, Fountain, Bench |
| Ruins | French horn | English horn | Restored ruins and Landmarks: a countermelody answering the melody |

Splitters, Junctions and Underground Belts sit between belts, which already play the Belt layer. No instrument:
Chest, Lamp, Bramble Hedge, Pebble Thrower, pipes, Power Pole, Fence, Stone Path.

## The minor key (D99, idea I2)

- **Near Blighted ground** the music moves toward a minor version of the same song: the game counts Blighted tiles
  within 9 tiles of the view (60 = fully minor) and adds 0.3 for a living Heart nearby. **Storms** keep it at least
  0.6 minor anywhere. It changes over about 3 s.
- Chords: Dm, A/C#, Bm7b5, Gm, D7/F#, Gm, Em7b5, A | Gm, A, F#m7b5, Bm7b5, Em7b5, A/C#, Dm, A7. The **same bass notes
  and chord roots** as the major song; mostly the thirds darken, so the drums and sound effects fit both.
- Every note knows its minor pitch. A new note takes it once the music is half way to minor (so the two thirds never
  sound together).

## Weather and threats (D99)

| Layer | When | Sound |
|---|---|---|
| **Rain** | While it rains (and in storms) | A soft halo pad; the Belt and Drill layers drop back by half |
| **Breeze** | Breezy weather and storms, louder with stronger wind | Tubular bells as wind chimes |
| **Storm** | From the 20 s warning to the end of the storm | Timpani rolls and low strings |
| **Smoglings** | Louder the closer the nearest Smogling is (full within 4 tiles, silent beyond 16) | Low brass and pizzicato strings |

Storm and Smogling layers use only roots and fifths.

## Stingers (D99)

A short phrase for a big moment. It starts on the **next beat** and is written for every beat of the song, so it's
always in the chord that's playing (and in the minor key when the music is). The music steps back a little under it.
A smaller one doesn't play over a bigger one still sounding.

| Moment | Stinger |
|---|---|
| A Victory Point | Glockenspiel and celesta: two notes |
| A ruin's stage (Clear, Rebuild, Improve) | A rising harp arpeggio, a glockenspiel note on top |
| A Landmark's stage | A French horn call over strings and a timpani note |
| A Landmark restored | Brass fanfare, timpani roll, cymbal, strings, glockenspiel |
| A Heart killed | Rising strings and glockenspiel, **always major**: it celebrates the land coming back, not the death (D104) |
| Bronze / Silver / Gold | Trumpet fanfares over brass, each bigger; Gold with timpani roll and cymbal |

With the music turned off, these moments play the old sound effects instead.

## How it's made and stored (D100)

1. **Composing** (`tools/music/compose.py`): every part is written in eighth notes over the one song; every
   accompaniment note is checked to be a chord tone, in major and in minor. Writes `assets/music/music.lua` (tempo,
   chords, layers).
2. **Notes and samples** (`tools/music/sampler.py`): records one note every 3 semitones of each instrument from
   **MuseScore General** (MIT; Debian `musescore-general-soundfont-lossless`) with FluidSynth: mono, 32 kHz, each
   with 40 ms of silence in front, normalised per instrument. Writes `assets/music/samples/<instrument>_<note>.ogg`
   (5.6 MB) and `assets/music/notes.lua` (every note of every layer, variant, day and night, with its minor pitch,
   and every stinger for every beat; 360 KB). Each layer is levelled like the old loops.
3. **Playing** (`src/audio/seq.lua`, `src/audio/music.lua`): the music clock is the game's timer. A note is started a
   frame early and seeked into its 40 ms of silence, so it sounds exactly on time at any frame rate. A note between
   two recorded ones is pitched from the nearest. Notes end with a soft release; a small reverb adds the room where
   the device supports it.
4. **The 64-sound limit:** LÖVE plays at most 64 sounds at once, music and effects together. The music keeps to 36
   notes (7 per layer, 16 for a stinger); a note that makes way fades out in 40 ms, the oldest in its layer first.
   Measured with every layer playing: about 42 notes would sound at once without the limits (30 in typical play), so
   the limits mostly trim tails under the mix.
5. **Previews:** `tools/music/record.sh` records what the game plays, headless, through OpenAL Soft's wave writer.

| | Recorded loops (before) | Notes + samples (now) |
|---|---|---|
| Music on disk | 23 MB (200 loops) | about 6 MB, with 4 more layers and the stingers |
| Memory | about 75 MB | about 40 MB (the samples, decoded) |
| New layer, variant, stinger | a new set of recordings | a few more notes |

## Sound effects inside the music (D55)

Eighth notes are 222 ms, so a 16th is 111 ms.
- **Every sound snaps to the music**: factory sounds, your own actions and menu sounds all wait for the **next 16th
  note** and pitched ones are transposed to the chord playing at that moment.
- Repeats of the same sound in one 16th merge, so a busy factory grooves instead of roaring.
- If a frame boundary makes a sound late, it starts that far into its attack so it still lands on the grid.
- Pitched effects are built only from roots and fifths, so a transposed copy fits every chord, major or minor.
- Hand-crafting takes one beat (0.67 s); each finished building plays the next note of a phrase on the chord's root,
  fifth and octave. Hand-mining and the "building ready" sound land on the beat (D67, D75).

## Open

- Your ear on the Rotate: the balance of the layers, the stingers, and whether the reverb works there.
