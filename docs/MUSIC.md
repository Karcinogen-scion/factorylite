# Music & sound design

Decisions D50–D54 in [DECISIONS.md](DECISIONS.md). Status: **built (Stage 6).** First soundtrack and effects are in the game; preview: `progress/music_preview_ensemble.mp3`.

## Direction

- **Not chiptune.** Chill, light and **forward moving** (D51).
- What to take from the references: **bright woodwinds and brass**, a **driving rhythm** and a **soaring melody** (from *Shimmering Sunshine*, Kevin Day), plus Forager's easy, light mood.
- **Palette: a blend.** Acoustic instruments (woodwinds, brass, mallets, piano) over soft synth pads and gentle beats.
- **A soft piano pulse carries the tempo.** Steady eighth-note chords that always play, so the music moves from the first second.
- GBA flavour comes from texture (slightly lo-fi samples, gentle filtering), not square waves.

## The factory is the ensemble (D52)

- Every building type has an instrument. Each instrument **fades in and out with your distance from the nearest building of that type**: loud within ~3 tiles, silent beyond ~10 (to tune).
- Each instrument's part is **chosen at random per building type** from a pre-composed set, once per run and seeded from the run's seed. Replaying a seed gives the same soundtrack; a new run gives a new combination.
- Every part in every set is written over **one shared chord progression, key and tempo**, so any combination of parts works together.
- Proposed: **idle machines fall silent**, so you can *hear* when something stops working. This can be dropped if it's annoying.

### Proposed instrument mapping (Level 1 buildings first)

| Building | Instrument | Role |
|----------|-----------|------|
| *(always)* | **Soft piano** | The pulse that carries the tempo |
| Core (Seed Vault) | Warm woodwind/brass choir pad + soft synth pad | Home harmony: the "you're home" sound |
| Conveyor | Shaker / brushed hi-hat | Rhythmic shimmer. Many belts = steady groove |
| Burner Drill | Woodblock + soft kick | The pulse underneath |
| Stone Furnace | Warm bass (upright/electric) | The low end |
| Fabricator | Marimba arpeggios | Bouncy, sunny motion |
| Seed Library | **Flute / clarinet lead** | The soaring melody: research is the goal, so the tune lives there |
| *Later levels* | Solar → French horn swells · Greenhouse → strings · Wind turbine → harp · Pump/pipes → bells | |

### Time of day and threats

- **Night:** the same parts in a softer mix (piano lower and gentler, pads up, percussion down).
- **Gold night waves:** a tension layer (low brass and staccato strings) that comes in while a wave is active, then fades out.
- **Menus:** music ducks slightly.

### Planned: minor key near the Blight (idea I2)

When you're near the **Creeping Blight** or near **buildings made from Blight tech** (idea I1), the music crossfades to a **minor-key version** of the same parts. Same tempo and same groove; only the mode darkens, then brightens again as you fly away.
- Every part in every set gets a **minor twin** (planned to start in the parallel minor, which keeps the same tonic so the switch is smooth).
- The mixer blends major ↔ minor by a "Blight proximity" value, the same way instruments fade by distance.
- The engine supports this from the first version, even before the minor twins are composed.

## Sound effects inside the music (D55)

Tempo is **108 BPM**: a beat is 556 ms, an 8th 278 ms, a 16th 139 ms, a 32nd 69 ms.
- **Factory sounds snap to the music:** suction, spit pops, kit chimes and hand-mining ticks wait for the **next 16th note** and are transposed to the chord playing at that moment. Nobody presses a button for these, so the wait is never felt, and a busy factory becomes extra percussion. Repeats of the same sound in one 16th merge, so it grooves instead of roaring. If a frame boundary makes a sound late, it starts that far into its attack so it still lands on the grid.
- **Your own actions play instantly, but in key:** placing, removing and rotating are pitched to the current chord, with zero delay. Snapping them to a 32nd-note grid (≤ 69 ms) is possible if you'd prefer (open question).
- Pitched effects are built only from roots and fifths, so a transposed copy fits every chord in the progression.

## Technical plan

1. **Composition (offline, Python):** parts written as note data on one tempo grid (~108 BPM to start, in a bright major key), rendered to loops with a custom synth (pads, plucks, FM bells/marimba) and free SoundFont instruments (FluidR3 GM: piano, woodwinds, brass, strings, mallets) via FluidSynth. Mastered to small OGG loops.
2. **Playback (in game):** every chosen layer is a loop of identical length (exactly 392,000 samples). All of them start in the same instant (`love.audio.play` with a list) and loop forever, so they stay sample-locked; the game only changes their volumes. Gain per layer = distance falloff × working state × time-of-day mix × menu ducking. The playing position gives a musical clock (beat and current chord) for the effects above.
3. **Sound effects** come from the same synth, tuned to the music's key: belt ticks, suction whooshes, spit pops, the build "bloom-in" chime.
4. **Previews:** I render short audio clips and send them here, because I can't listen myself. You're the ear.

## Open

- Final instrument mapping (table above).
- Tempo and key: proposed ~108 BPM in a bright major key, to be adjusted from previews.
