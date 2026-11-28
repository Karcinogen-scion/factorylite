# Roadmap

> ⚠️ **Superseded:** we agreed to build **one campaign level at a time** (D27). A new level-by-level roadmap replaces this once the Level 1 questions are settled. See [DECISIONS.md](DECISIONS.md).

The ordering rule: **make it feel good, then make it fun, then make it big.** Every milestone ends with a **playtest build** (APK for the RG Rotate + PortMaster zip + .love) and your feedback before the next one starts. No dates are set. This is a personal project (D15), so milestones are sized by content, not calendar.

```
M0 Feel ─► M1 First Factory ─► M2 Depth ─► M3 Fluids & Bio ─► M4 The Blight ─► M5 Campaign ─► M6 Rail & Endless ─► M7 Polish
```

---

### M0: Skeleton & Feel *(the most important milestone)*
**Goal:** flying Sprig over a meadow on your RG Rotate feels great.
- LÖVE project, folder structure, settings file, CI producing APK / PortMaster / .love
- Resolution manager (integer scale, 2x/3x toggle), sub-pixel camera
- Input action layer (gamepad, keyboard, touch drag), button-layout preset
- Static test map with terrain baker (grass, water, ore), trees
- Drone flight model + camera look-ahead + soft snap + aim-mode cursor (no building yet)
- Debug overlay (fps, ms)
- **Exit:** you fly around on the Rotate and say "yes, that's the feel". Tunables exposed in a debug menu so we can dial them in together.

### M1: First Factory
**Goal:** the core Factorio loop works: mine → belt → smelt → Core.
- Sim core (`src/sim`), fixed timestep, headless test runner
- Core (Seed Vault), hand-mining, burner drill, stone furnace, chest
- Belts as transport lines; **paint-to-build**; rotate, deconstruct, pipette
- Build menu + hotbar + HUD top bar
- Save/load + autosave + suspend-safe writes
- Benchmark scenario v1
- **Exit:** a 15-minute session building a small iron/copper line feels satisfying, and the benchmark meets budget on the Rotate.

### M2: Production Depth
**Goal:** real factory planning.
- Fabricator + recipe picker, inspect panel, machine status badges
- Logistics set: junction, bridge, splitter, sorters, overflow gate, unloader, T2/T3 belts
- Power: burner generator, poles (auto-link), solar, wind, battery, **day/night cycle** [P7]
- Seed Library + Science Seeds + research tree UI [P5]
- Map mode (Select), Goals panel
- **Exit:** a sandbox map is playable for a couple of hours with a meaningful tech progression from Smoke → Spark.

### M3: Fluids & Bio (the "green" tier)
- Pipes, underground pipes, pumps, tanks, valve; network-level fluids
- Greenhouse, press, refinery; biomass, bio-oil, bioplastic, **lifewater**
- Electric kiln, bio-filter: the clean replacements for every dirty building
- **Exit:** you can fully convert a factory from dirty to clean, and it *looks* different (art pass on the clean set).

### M4: The Blight
- Smog grid + Map overlay; blighted ground (spread, withering, cleansing)
- Enemies (Smogling, Rustbeetle, Sporefly, Creeper Vine, Hulk) + Blight Hearts; flow fields
- Defense: hedges, Pebble Thrower, Sap Sprayer, Sun Lens, Seed Mortar, Gardener Node
- Healing: Bloom Sprinkler, Purifier Spire; lush regrowth
- **All three threat modes** + per-save sliders; off-screen alerts; wave HUD
- **Exit:** each threat mode is fun on a test map, and Peaceful is still compelling.

### M5: Campaign
- Planet map UI, sector loader, sector goals, Launch Pods, global research
- Tutorial sector with the Archivist's dialogue boxes (story amount: O4)
- First 5 sectors (Meadowlands + Mangrove Delta)
- **Exit:** a new player can go from the title screen to clearing sector 5 without outside help.

### M6: Rail & Endless Wilds
- Endless worldgen (biomes, ores by distance, ruins), Relay Beacons, fast travel
- Rail: tracks, curves, junctions, Solar Tram, wagons, stations, schedules, block signals
- Sunstone tier, Sun Reactor, World Tree megaproject (5 stages) + ending
- Remaining campaign sectors (Mesa, Ruins, Blight Heart finale) and campaign ending
- **Exit:** you can finish both modes.

### M7: Polish
- Final name & title screen (O1), music & SFX (O2), juice (bloom-ins, petals, screen-safe shake)
- Accessibility options, remapping UI, performance pass on H700 CFW devices
- Blueprints, if not done earlier (O5)
- **Exit:** a build you'd happily leave on your handheld forever (and maybe share later).

---

## What I need from you at each checkpoint

1. Install the build on the RG Rotate (and a CFW device if you have one).
2. Play for 10–30 minutes.
3. Tell me: what felt good, what felt clunky, what was unreadable, and what you wanted to do but couldn't.

The open questions in [DECISIONS.md](DECISIONS.md) are tagged with the milestone that needs them, so you don't have to answer everything up front.
