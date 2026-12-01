# Technical Plan

Decision numbers like **(D27)** point to [DECISIONS.md](DECISIONS.md).

## 1. Engine: LÖVE2D (D5)

| Need | How LÖVE covers it |
|------|--------------------|
| RG Rotate (Android 12) | The official `love-android` port builds an APK (Gradle). Gamepad support comes through SDL's game controller API. |
| Desktop | Native Windows/macOS/Linux; also the development and test environment |
| Pixel-perfect 2D | Canvases + `nearest` filtering + SpriteBatches |
| Speed | LuaJIT. **Budgets assume plain-interpreter Lua as the worst case**, because JIT availability varies by platform. |
| Iteration | No editor and no compile step |

**Version:** the latest stable **LÖVE 11.x** (11.5 at time of writing), which love-android ships reliably. Moving to 12.x gets re-evaluated later.

Linux CFW handhelds (PortMaster) are **dropped for now** (D1). LÖVE keeps that door open if it's ever wanted.

## 2. Performance budgets

| Device | CPU / GPU | Target |
|--------|-----------|--------|
| **RG Rotate** | Unisoc T618 (2×A75 + 6×A55), Mali-G52, 3 GB | 60 fps rendering, 60 simulation updates/s for a late-level factory |
| Desktop | — | Trivial |

**Reference "big factory" (late Story Mode):** 1,500 buildings, 3,000 belt tiles, 8,000 items on belts, 20 power networks, 15 fluid networks, 120 enemies.
**Per frame (16.6 ms):** simulation ≤ 6 ms, rendering ≤ 6 ms. **Memory:** ≤ 300 MB. **Save files:** ≤ 2 MB compressed.
A **30 updates/s battery-saver mode** is available if needed.

## 3. Architecture

```
main.lua / conf.lua     app context: settings, input, layout, music and sound helpers, dev switches (FL_*)
src/
  app/        state machine (title, level select, Freeplay setup, play, settings, controls), runs, profile
  platform/   input actions (gamepad / keyboard / touch), resolution, storage (saves)
  sim/        PURE LUA, NO love.* CALLS, deterministic
    world.lua      tiles, ore, Blight and withered maps
    factory.lua    entities, sizes and rotation (D98), the Core's items and the Hotbar, the hand-craft queue
    build.lua      placement rules, build range, facing
    belts.lua      single-lane belts, junctions, splitters, underground belts (D31)
    machines.lua   recipes, suction (reach), spout output, coal from the Core, power (D42, D46, D89)
    power.lua      pole networks, supply and demand, batteries (D89)
    water.lua      pumps, pipe pools, irrigators, sprinklers
    farm.lua       tilled land, crops, harvesting (AGRICULTURE.md)
    regrow.lua     regrowing withered ground (D74)
    bees.lua       Beehives and pollination (D92)
    ruins.lua      ruin and Landmark stages, perks, the Apothecary (D80, D86, D92)
    research.lua   the Core spends Nature Samples on the queue (D80)
    smog.lua       coarse-grid diffusion and absorption (D58)
    blight.lua     Hearts, spreading, dying back, curing (D68, D86)
    enemies.lua    Smoglings, flow fields, the Pebble Thrower
    threats.lua    runs smog, Blight and creatures inside the factory step
    weather.lua    clear, breezy, rain, storms (D90)
    daynight.lua   the day/night clock
    drone.lua      flight
    sim.lua        the fixed-step advance of everything
  game/       rules that join sim and UI: the builder (hand, Hotbar), Victory Points (victory.lua),
              decorations (decor.lua), the tutorial script, the laser, catalog of what each level unlocks
  gen/        seeded map generator + per-level guarantees (D23)
  render/     terrain baker, buildings, particles, lighting, threats, bugs, camera view
  ui/         dialogue (incl. journal pages, D103), menus, player menu, research, panels, Story Journal
  audio/      music.lua (layer volumes, night tempo), seq.lua (plays the notes, D100), sfx.lua (on the grid, D55)
data/
  items.lua, recipes.lua, buildings.lua, research.lua, ruins.lua, catalog.lua
  journal.lua (journal pages, D103), story.lua (the Story Journal), dialogue.lua (shared lines)
  levels/level00.lua, level01.lua, level02.lua, sandbox.lua   map guarantees, research cap, Victory Points, story
assets/       sprites, tiles, fonts, sfx, music (notes.lua, samples/)
tests/        headless tests (plain LuaJIT, no LÖVE needed): `luajit tests/run.lua`
tools/        concept_art/, music/ (compose.py, sampler.py, record.sh), capitalisation helpers
packaging/    android/, desktop/
```

**Key rule:** `src/sim` never touches rendering, input or LÖVE. It runs on a fixed timestep and is deterministic, so it can be tested headless, benchmarked on desktop, and saved or loaded straightforwardly.

**Levels are data.** Each `data/levels/levelNN.lua` declares the research cap, starting items, Victory Point targets and sources, the Archivist's Requests, the opening scene, Sprig's tips, generator guarantees (map size, ores, water, Blight, ruins) and the time of day it starts. `data/journal.lua` says which journal page each place gives in that level. Adding a level is mostly writing one of these files.

### 3.1 One set of rules (D81)

Buildings, recipes, building costs and game mechanics are the same in every level and in Freeplay. Rebalancing one thing changes it everywhere.

| Shared, in one place | Where |
|---|---|
| Buildings, costs, sizes, hit points | `data/buildings.lua` |
| Which buildings exist at which stage of the game (menu order too) | `data/catalog.lua` |
| Recipes (machines, Fabricator buildings and parts) | `data/recipes.lua` |
| Items | `data/items.lua` |
| Research nodes, what they unlock, what they cost | `data/research.lua` |
| Ruins | `data/ruins.lua` |
| The Blight's and the Smoglings' tuning | `data/threats.lua` (scaled by the difficulty, or by Freeplay's sliders) |
| Ore richness by distance | `src/sim/world.lua` (`RICH_BANDS`) |
| Which ores can be mined | `src/game/catalog.lua` (iron, coal, stone always; copper and salt rock with research) |

**A level** (`data/levels/*.lua`) may only set:
- its map (generator settings, or Level 0's hand-made layout);
- its research cap, which decides which buildings and techs it offers;
- whether it has a Victory node (`noVictory`);
- its Victory Points setup, story, goals and tips, and script;
- starting items and the starting time of day.

Level 0 is also always-day and peaceful.

`tests/test_rules.lua` fails if a level file sets anything else (buildings, ores, hotbar, machine speeds, ore richness, Blight tuning, recipes). It also checks that every building is in the catalog, every recipe uses real items, and every research unlock exists.

**Crafting (D84):** a recipe has at most 3 ingredients, and no more than the machine's back is wide (the Fabricator is 3×3). Ways to feed one: a belt per back tile, one mixed belt running along the back, machines spitting into it from any side, a chest behind it, Y from the Core, and Long Suction's second row.

**Research is spent in the Core in every level**, one of the tech's item a second. A restored Observatory and Research Speed make it faster. There is no Seed Library. **Every research node is paid in a Nature Sample** (D82): Grassland (Level 1 on), Riverbank (Level 2's later techs). The only exception is the tutorial's Victory node, which takes Pip Seeds.

## 4. Rendering

- **Resolution:** scale = user setting, or by default the largest integer that keeps the short side ≥ 240 px. View = `floor(screen / scale)`. 3x on the Rotate gives 240×240 (D34).
- **Sub-pixel smooth scrolling (D7):** draw the world into a canvas one tile larger than the view, at the *integer* camera position, then draw that canvas to the screen scaled by `s` and offset by `-frac(camera) × s`, rounded to whole *screen* pixels. At 3x the camera moves in ⅓-game-pixel steps, so there's no low-res judder. The HUD is drawn on its own canvas.
- **Terrain:** baked per 32×32-tile chunk into canvases. Blight changes re-bake only the dirty 8×8 regions.
- **Entities:** one atlas → SpriteBatches for belts, items, buildings and units, culled to the view.
- **Particles:** a pooled particle system for suction streams, intake glow arcs and spit puffs (strong intensity, D35), with a hard cap on simultaneous particles. Particles stop when machines go idle.
- **Night:** one tiny GLSL shader (palette tint + low-res light mask with dithered falloff). Emissive pixels stay bright. Without shaders, a plain tint fallback is used.

## 5. Simulation

- **Fixed timestep, 60 updates/s** (30 in battery-saver mode), with render interpolation for moving things.
- **Belts:** consecutive belt tiles merge into **transport lines**. Items are stored as gaps, and only the line's head moves each tick. Stopped or compressed lines sleep.
- **Suction (vacuum machines):** each machine registers **suction points** on the belt tiles it can reach: the belt tiles directly **behind** it at reach 1, plus tiles 2 or 3 deep behind it when Reach is raised (D46). Sides connect only to pipes. When a wanted item passes a suction point and the machine's buffer has room (≈ 2 crafts), the item leaves the line and becomes a short "flying" item animation into the machine. On a shared belt, upstream machines naturally get first pick, which is the intended balancing puzzle.
- **Spout output:** finished items go out the **front** (D46). Priority: a machine in front that accepts the item → a belt in front → otherwise the machine waits ("blocked" badge).
- **Machines:** small state machines (`starved → working → blocked / no fuel / no power`). Idle machines sleep until something wakes them.
- **Fuel (D42):** burners draw coal from the Core's stock (a single shared counter, so it's very cheap) and add smog while running.
- **Building (D96):** crafted buildings wait in the Hotbar. Placing one uses it; removing one gives it back. The hand-craft queue turns Core resources into buildings, one beat of the music each (slower at night, D101).
- **Power:** union-find over pole links, rebuilt only when the network changes. Each tick computes supply vs. demand as a satisfaction ratio.
- **Fluids:** each pipe network is one pool.
- **Smog & Blight:** smog on a 4×4-tile coarse grid (D58), diffused once per second. Creeping Blight is evaluated only on frontier tiles, in small batches.
- **Enemies:** Smoglings follow flow fields on the coarse grid, rebuilt incrementally. Night attacks (Standard and Wild) come from the Hearts. The drone laser locks onto the nearest creature within 3 tiles (D30).
- **Research (D80):** the Core spends one Nature Sample a second on the queued tech; the level cap filters what's available. **Victory Points** (src/game/victory.lua) give the medal; Bronze shows the level-complete card.
- **Music (D100):** the game plays notes from `assets/music/notes.lua` with recorded samples, on its own clock, at most 36 at once (LÖVE plays 64 sounds in all). See MUSIC.md.

## 6. Level generation (D23)

- Seeded noise for terrain, water and ore fields, then a **guarantee pass** from the level file. For example: iron (≥ 20 tiles) within 6–12 tiles of the Core, coal within 8–14, Blight at least 20 tiles away. If a check fails, the generator moves to the next seed (deterministically, so the shared seed still reproduces the same map).
- The seed is stored in the save and shown on the level select.

## 7. Saves (instant resume, D24)

- Binary format: `love.data.pack` + **lz4** compression, with a version header and migrations.
- **Autosave** every 3 min, whenever a menu opens, and on `love.focus(false)` / `love.visible(false)` (Android suspend). It snapshots compact arrays on the main thread, then compresses and writes on a `love.thread`.
- **Atomic writes:** write a temp file, then rename it over the save. The last 3 autosaves are kept.
- A separate small **profile file** holds medals, unlocked levels and settings.

## 8. Input

- An action layer: fly, confirm/paint, cancel/boost, build menu, rotate/pipette, hotbar ±, precision, deconstruct/fire, map, pause. Game logic only ever sees actions.
- Sources: SDL gamepad, raw joystick buttons/axes/hats, keyboard, touch (menu taps). Nintendo face layout by default (D20); Settings → Controls rebinds any action to any source (D60, `src/platform/input.lua`).

## 9. Testing & tools

- **Headless sim tests** (plain LuaJIT): belt throughput, suction sharing along a machine row, reach 1/2/3, spout chaining, building accounting (place, deconstruct, craft), fuel from the Core, power satisfaction, save → load round-trip, determinism hash, generator guarantees over thousands of seeds.
- **Benchmark scenario** with an ms/tick report, run on desktop and checked on the Rotate.
- **In-game debug overlay:** fps, ms per subsystem, counts, memory.
- I can run the desktop build headless in the cloud container and send you screenshots or GIFs between playtests, so you can follow progress without sideloading.

## 10. Build & delivery

GitHub Actions on every push to the dev branch:

| Artifact | For |
|----------|-----|
| `sprout-and-sprocket-<N>.apk` (debug-signed) | **Sideload on the RG Rotate**, once per finished level (D27) |
| `factorylite.love` | Desktop testing with any LÖVE install |

## 11. Technical risks

| Risk | Mitigation |
|------|------------|
| Flight feels wrong on a digital D-pad | Built first. Every tunable is exposed in a debug menu, so we can dial it in together during the Level 1 playtest |
| Suction/particles costly with many machines | Event-driven suction points; capped, pooled particles; idle machines sleep |
| Lua too slow for late levels | Transport lines + sleeping machines from day one; benchmark scenario; battery-saver mode; a LuaJIT FFI native helper as a last resort |
| Android kills the app mid-save | Atomic saves, save on suspend, 3 backups |
| A seed generates an unwinnable map | The guarantee pass + automated tests over thousands of seeds |
