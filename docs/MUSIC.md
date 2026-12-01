# Music & sound design

Decisions D50–D54 in [DECISIONS.md](DECISIONS.md). Status: **built (Stage 6).** First soundtrack and effects are in the game; preview: `progress/music_preview_ensemble.mp3`.

## Direction

- **Not chiptune.** Chill, light and **forward moving** (D51).
- What to take from the references: **bright woodwinds and brass**, a **driving rhythm** and a **soaring melody** (from *Shimmering Sunshine*, Kevin Day), plus Forager's easy, light mood.
- **Palette: a blend.** Acoustic instruments (woodwinds, brass, mallets, piano) over soft synth pads and gentle beats.
- **Meter 6/8**, eighth note = 222 ms (dotted quarter = 90): two lilting beats per bar.
- **A cello carries the beat**, always playing: bass note → fifth → octave, six flowing eighths per bar (the line from the triplet mock-up). Over the slash chords the 'fifth' becomes the nearest chord tone, so nothing clashes.
- GBA flavour comes from texture (slightly lo-fi samples, gentle filtering), not square waves.

## The factory is the ensemble (D52)

- Every building type has an instrument. Each instrument **fades in and out with your distance from the nearest building of that type**: loud within ~3 tiles, silent beyond ~10 (to tune).
- Each instrument's part is **chosen at random per building type** from a pre-composed set of **5 variants**, once per run and seeded from the run's seed. Replaying a seed gives the same soundtrack; a new run gives a new combination.
- Every part in every set is written over **one shared chord progression, key and tempo**, so any combination of parts works together.
- Proposed: **idle machines fall silent**, so you can *hear* when something stops working. This can be dropped if it's annoying.

### As built (playtest #5)

Seven layers play at once, each with 5 variants (one picked per run) and a night twin that crossfades in as it gets dark.

| Layer | Day instrument | Night twin | Role in the music | Buildings it follows |
|-------|----------------|------------|-------------------|----------------------|
| Pulse | Cello | Harp | Carries the beat: bass, fifth, octave, six eighths a bar; always playing | None (always on) |
| Core | Warm pad + French horn | Choir + new-age pad | Home harmony: the "you're home" chords | Seed Vault (Core) |
| Belt | Shaker, hats, tambourine | Triangle twinkle | Rhythmic shimmer; many belts = a steady groove | Conveyor, Fast Belt |
| Drill | Soft kick + woodblock | Soft kick | The pulse underneath | Burner Drill, Geared Drill, Stone Crusher |
| Low | Piano, warm low-middle chords | Electric piano | Harmony underneath | Stone Furnace, Brick Furnace |
| Marimba | Marimba arpeggios | Celesta | Bouncy, sunny motion | Fabricator |
| Lead | Flute, clarinet, ocarina or recorder (by variant) | Pan flute | The melody: research is the goal, so the tune lives there | The Core (was the Seed Library; D99) |

**No instrument yet:** Junction, Chest, Underground Belt, Splitter, Lamp, Bramble Hedge, Pebble Thrower, Greenhouse, Water Pump, Pipe, Underground Pipe, Irrigator, Bloom Sprinkler, Harvester. The Gold-night tension layer is still only planned.

**Sound effects in the music:** hand-crafting takes exactly one beat (0.67 s), a run of crafts starts on a beat, and each finished kit plays the next note of a phrase built on the chord's root, fifth and octave (so it fits every chord); the last kit of a run plays the full kit arpeggio. Hand-mining and the "kit ready" sound also land on the beat (D67).

### Proposed instrument mapping (Level 1 buildings first)

| Building | Instrument | Role |
|----------|-----------|------|
| *(always)* | **Cello** | The pulse that carries the tempo |
| Core (Seed Vault) | Warm pad + French horn | Home harmony: the "you're home" sound |
| Conveyor | Shaker / brushed hi-hat | Rhythmic shimmer. Many belts = steady groove |
| Burner Drill | Woodblock + soft kick | The pulse underneath |
| Stone Furnace | **Piano**, warm low-middle chords | Harmony underneath |
| Fabricator | Marimba arpeggios | Bouncy, sunny motion |
| Seed Library | **Flute / clarinet lead**: the arpeggio flute melody is the main variant | The melody: research is the goal, so the tune lives there |
| *Later levels* | Solar → French horn swells · Greenhouse → strings · Wind turbine → harp · Pump/pipes → bells | |

### Time of day and threats

- **Song form (playtest #1):** a 16-bar song (about 21 s): an **A section** (D A/C# Bm G D/F# G Em7 A) and a **B section** with new chords and melodies (G A F#m Bm Em A/C# D A7). Drum fills lead into each section.
- **Night arrangement (playtest #1):** every part has a **night twin**: the same notes on softer instruments (cello → harp, pad + horn → choir and pad, piano → electric piano, marimba → celesta, flute → pan flute, shakers → a triangle twinkle). It plays in lock-step with the day part, and the game crossfades into it as it gets dark (equal-power, over a few seconds).
- **Melodies (Seed Library):** five, each with an A and B section: the arpeggio flute, the lyrical clarinet, the rhythmic flute, an ocarina call-and-answer and a playful recorder (the last two are built from the chords by the composer script).
- **Gold night waves:** a tension layer (low brass and staccato strings) that comes in while a wave is active, then fades out.
- **Menus:** music ducks slightly.

### Planned: minor key near the Blight (idea I2)

When you're near the **Creeping Blight** or near **buildings made from Blight tech** (idea I1), the music crossfades to a **minor-key version** of the same parts. Same tempo and same groove; only the mode darkens, then brightens again as you fly away.
- Every part in every set gets a **minor twin** (planned to start in the parallel minor, which keeps the same tonic so the switch is smooth).
- The mixer blends major ↔ minor by a "Blight proximity" value, the same way instruments fade by distance.
- The engine supports this from the first version, even before the minor twins are composed.

## Music update for the overhaul (planned, D99)

Agreed with you after the overhaul. **One song for every level** (same key, chords and tempo); the music grows
as you unlock buildings, and reacts to weather, the Blight and Smoglings.

### Fixes to what's there

- **The melody follows the Core.** It followed the Seed Library, which the overhaul removed, so it hasn't been
  playing. Research is spent in the Core now, so the tune lives there.
- **Each layer follows a group of buildings** (one set of rules everywhere, D81), not one building:

| Layer | Day | Night | Follows |
|---|---|---|---|
| Pulse | Cello | Harp | Always on |
| Core | Warm pad | Choir + pad | The Core |
| Lead | Flute, clarinet, ocarina, recorder | Pan flute | The Core (was the Seed Library) |
| Belt | Shaker, hats, tambourine | Triangle | Conveyor Belt, Fast Belt, Underground Belt, Splitter, Junction |
| Drill | Soft kick + woodblock | Soft kick | Burner Drill, Geared Drill, Stone Crusher |
| Low | Piano | Electric piano | Stone Furnace, Brick Furnace |
| Marimba | Marimba | Celesta | Fabricator |

### Four new layers

Each in a register that's still free, so the mix doesn't turn to mush. Stereo, 5 variants each, like the rest.

| Layer | Day | Night | Follows | Role |
|---|---|---|---|---|
| **Farm** | Sustained strings | Slow strings | Greenhouse, Harvester, Irrigator, Bloom Sprinkler, Water Pump | Long notes above the pad |
| **Power** | Vibraphone | Soft synth bells | Electric Drill, Wind Turbine, Battery | Shimmering arpeggios |
| **Garden** | Glockenspiel | Kalimba | Blooming Flower Beds, Beehives, Statue, Fountain, Bench | High sparkle; a decorated garden twinkles |
| **Ruins** | French horn | English horn | Restored ruins and Landmarks | A countermelody answering the Core's tune |

The French horn moves from the Core's chords to the Ruins layer, so it isn't heard twice near the Core.

### The minor key (idea I2)

- **Near Blighted ground** the music crossfades toward a **minor version** of the same song: fully minor over a big
  patch (a Heart's patch is darkest), back to major as you fly away.
- **Storms** push the whole song toward minor too, wherever you are.
- Chords: Dm, A/C#, Bm7b5, Gm, D7/F#, Gm, Em7b5, A | Gm, A, F#m7b5, Bm7b5, Em7b5, A/C#, Dm, A7.
- The minor version keeps the **same bass line and chord roots**; mostly the thirds change. The cello, the drums
  and the sound effects fit both, and the crossfade stays smooth.
- Every pitched layer gets a minor twin, by day and by night. The unpitched ones (Belt, Drill) don't need one.

### Weather and threats

| Layer | When | Sound |
|---|---|---|
| **Rain** | While it rains | A soft rain pad fades in; the Belt and Drill layers drop back. The tune keeps going |
| **Breeze** | Breezy weather and storms, louder with stronger wind | Wind chimes |
| **Storm** | From the 20 s warning to the end of the storm | Timpani rolls and low strings |
| **Smoglings** | Louder the closer the nearest Smogling is to you | Low brass and staccato strings |

Storm and Smogling layers use only roots and fifths, so they fit both major and minor.

### Stingers

Short phrases, played on the next beat and in the chord that's playing (one copy per chord and key, rendered
offline). The music ducks a little under them.
- **Ruins:** Clear, Rebuild, Improve; **Landmark** stages, with a bigger one for the last stage.
- **Victory Points:** a phrase for each point; a fanfare for reaching Bronze, Silver and Gold.
- **Heart cured:** a bright major phrase as the land turns back to grass.

### Size

About 26 MB of music (now 8.3 MB), an APK around 45 MB, and about 85 MB of memory for the loaded loops.
You said not to worry about it; I'll measure on the build.

### Order of work, with a preview for you to listen to at each step

1. **Done:** melody to the Core and the building groups. (Splitters, Junctions and Underground Belts sit between
   belts, which already play the Belt layer; the French horn moves when the Core is re-rendered in step 2.)
2. **Done** (you kept the French horn on the Ruins; the English horn trial is gone): the four new layers, and the Core without its horn. Previews in
   `progress/music/` (`new_layers_buildup.mp3`, `new_layer_<farm|power|garden|ruins>.mp3`), made with
   `tools/music/preview_layers.py`. Music is now 13 MB.
3. **In the game, waiting for your ear:** the minor versions (`progress/music/minor_key.mp3`). The game counts
   Blighted tiles within 9 tiles of the view (60 = fully minor), adds 0.3 for a living Heart nearby, and a storm
   keeps it at least 0.6 minor. The crossfade takes about 3 s. Files: `<layer>_m<v>.ogg` (minor, day),
   `<layer>_mn<v>.ogg` (minor, night); the drum layers have none. Music is now 23 MB.
4. Rain, breeze, storm and Smogling layers: preview, then in.
5. Stingers: preview, then in.
6. Docs, tests, build for a playtest.

## Sequenced music (prototype, your request)

Instead of recorded loops, the game plays the notes itself from a small bank of recorded notes
(the way GBA and SNES games did it). Built for three layers so you can compare on the Rotate:
**Settings → Music engine: Recorded / Sequenced.** Sequenced switches the Fabricator (marimba / celesta),
Farm (strings / slow strings) and Drill (drums) layers; the rest stay recorded.

- **Samples:** `assets/music/samples/<instrument>_<note>.ogg`, one recorded note every 3 semitones (mono,
  32 kHz), from **MuseScore General** (MIT; far less synthetic than the FluidR3 bank the loops use).
  The game pitches the nearest one. 40 notes, 784 KB, for what takes about 6 MB as recorded loops.
- **Notes:** `assets/music/seq.lua`, 40 KB: every note of every variant, day and night, each with its
  minor-key pitch. Made by `tools/music/sampler.py` from the same composer code as the loops.
- **In the game** (`src/audio/seq.lua`): the clock is the recorded cello's playing position (smoothed),
  so both kinds stay together. Every sample starts with 40 ms of silence, so a note is started a frame
  early and seeked to sound exactly on time. A note ends with a soft release (0.15–0.45 s by
  instrument); a small reverb adds the room. A new note takes its minor pitch once the music is half
  way to minor (no blur of both thirds). At most 22 notes sound at once: LÖVE plays only **64 sounds at
  once**, music and effects together.
- **Measured:** recording the game's own output headless, sequenced drums land within about 5 ms of the
  beat on average (the recorded loop measures the same with this crude check). A test drives it with
  uneven frames (5–40 ms) and every note starts once, none past its attack.
- **Previews:** `progress/music/prototype_ensemble.mp3` (the game recorded, then sequenced, same run);
  `progress/music/prototype_solos.mp3` (each layer alone: recorded day, sequenced day, recorded night,
  sequenced night; loudness matched).

If you like it, the plan is to convert every layer: about 2–3 MB of music instead of 23 MB, and the
remaining steps (weather, Smoglings, stingers) are just more notes.

## Sound effects inside the music (D55)

Eighth notes are 222 ms, so a 16th is 111 ms.
- **Every sound snaps to the music** (your decision): factory sounds, your own actions and menu sounds all wait for the **next 16th note** and pitched ones are transposed to the chord playing at that moment.
- Repeats of the same sound in one 16th merge, so a busy factory grooves instead of roaring.
- If a frame boundary makes a sound late, it starts that far into its attack so it still lands on the grid.
- Pitched effects are built only from roots and fifths, so a transposed copy fits every chord in the progression.

## Technical plan

1. **Composition (offline, Python, `tools/music/compose.py`):** parts written in eighth notes over one 16-bar 6/8 song in D major (A + B sections), every accompaniment note checked to be a chord tone, rendered to loops with a custom synth (pads, plucks, FM bells/marimba) and free SoundFont instruments (FluidR3 GM: piano, woodwinds, brass, strings, mallets) via FluidSynth. Mastered to small OGG loops.
2. **Playback (in game):** every chosen layer (and its night twin) is a loop of identical length (exactly 470,400 samples; 14 loops play at once). All of them start in the same instant (`love.audio.play` with a list) and loop forever, so they stay sample-locked; the game only changes their volumes. Gain per layer = distance falloff × working state × time-of-day mix × menu ducking. The playing position gives a musical clock (beat and current chord) for the effects above.
3. **Sound effects** come from the same synth, tuned to the music's key: belt ticks, suction whooshes, spit pops, the build "bloom-in" chime.
4. **Previews:** I render short audio clips and send them here, because I can't listen myself. You're the ear.

## Open

- Final instrument mapping (table above).
- Final for now: 6/8, 270 eighths per minute, D major (after four rounds of your feedback).
