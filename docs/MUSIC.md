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
| Drill | Soft kick + woodblock | Soft kick | The pulse underneath | Burner Drill, Geared Drill |
| Low | Piano, warm low-middle chords | Electric piano | Harmony underneath | Stone Furnace, Brick Furnace |
| Marimba | Marimba arpeggios | Celesta | Bouncy, sunny motion | Fabricator |
| Lead | Flute, clarinet, ocarina or recorder (by variant) | Pan flute | The melody: research is the goal, so the tune lives there | Seed Library |

**No instrument yet:** Junction, Chest, Underground Belt, Splitter, Stone Crusher, Lamp, Bramble Hedge, Pebble Thrower, Greenhouse, Water Pump, Pipe, Underground Pipe, Irrigator, Bloom Sprinkler, Harvester. The Gold-night tension layer is still only planned.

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
