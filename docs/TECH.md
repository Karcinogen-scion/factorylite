# Technical Plan

## 1. Engine choice: LÖVE2D (D5)

| Need | How LÖVE covers it |
|------|--------------------|
| RG Rotate / Android | Official `love-android` port builds an APK (Gradle). Gamepad via SDL's game controller API. |
| Linux CFW handhelds | PortMaster ships LÖVE runtimes and many PortMaster games are LÖVE. The binary is tiny and runs within ~1 GB RAM. |
| Desktop | Native Windows/macOS/Linux builds. Also the dev/test environment. |
| Pixel-perfect 2D | Canvases + `nearest` filtering + SpriteBatches. That's all we need. |
| Speed | LuaJIT. **Budgets assume the worst case of interpreter-only Lua**, because JIT availability varies by platform. |
| Iteration | No editor or compile step. Me editing code + you sideloading a build is the whole loop. |

Version: the latest stable **LÖVE 11.x** (11.5 at time of writing), because that's what PortMaster and love-android ship reliably. Moving to 12.x gets re-evaluated once those runtimes support it.

**Rejected:** Godot 4 (heavy on H700-class devices with 1 GB RAM), C + raylib/SDL2 (fastest at runtime but much slower to build features in; kept as a fallback if profiling ever demands a native module).

## 2. Hardware budgets

| Device class | CPU / GPU | Target |
|--------------|-----------|--------|
| RG Rotate (primary) | Unisoc T618 (2×A75 + 6×A55), Mali-G52 | 60 fps render, 60 UPS sim with a mid-game factory |
| H700 CFW handhelds (e.g. RG35XX family) | 4×A53 @ 1.5 GHz, Mali-G31, 1 GB | 60 fps render, sim may drop to 30 UPS on big late-game factories |
| Desktop | — | Trivial |

**Reference "big factory" for budgets:** 2,000 buildings, 4,000 belt tiles, 10,000 items on belts, 30 power networks, 20 fluid networks, 6 trains, 150 enemies.
**Per-frame budget (16.6 ms):** simulation ≤ 6 ms, render ≤ 6 ms, the rest is slack. **Memory** ≤ 250 MB. **Saves** ≤ 2 MB compressed.

## 3. Architecture

```
main.lua / conf.lua
src/
  app/        state machine (title, game, map, menus), timing, settings
  platform/   input actions (gamepad/keys/touch), resolution manager, lifecycle (suspend/resume), paths
  sim/        PURE LUA, NO love.* CALLS: deterministic simulation
    world.lua      grid, chunks, entity registry, spatial index
    build.lua      placement rules, costs, Root Network
    belts.lua      transport lines
    machines.lua   recipe state machines (sleep/wake)
    power.lua      networks + satisfaction
    fluids.lua     network-level fluid pools
    rail.lua       track graph, trains, signals, schedules
    smog.lua       chunk-grid diffusion & absorption
    blight.lua     ground spread, cleansing, hearts
    enemies.lua    spawns, flow fields, combat
    research.lua   tech tree progress
  gen/        sector loader + endless worldgen (seeded noise)
  render/     terrain baker, atlas, sprite batches, lighting, camera, effects
  ui/         HUD, build menu, inspect panel, map, research tree, planet map
  save/       serialisation, versioning, migration, autosave
data/         items, recipes, buildings, tech, sectors, waves (plain Lua tables: easy to tweak & mod)
assets/       atlas.png (+ .lua metadata), fonts, audio
tests/        headless sim tests (run with plain LuaJIT, no LÖVE needed)
tools/        concept_art/, atlas packer, balancing helpers
packaging/    android/, portmaster/, desktop/
```

**Key rule:** `src/sim` never touches rendering, input or LÖVE APIs. It's fixed-tick and deterministic, so it's testable headless, benchmarkable on desktop, and save/load is straightforward.

## 4. Rendering

- **Resolution manager:** `scale = user choice or max integer s where screen/s ≥ 240 on the short side`. View = `floor(screen / scale)`. Leftover pixels → themed border.
- **Sub-pixel smooth scrolling (D7):** draw the world into a canvas of (view + 1 tile) at the *integer* camera position, then draw that canvas to the screen scaled by `s` and offset by `-frac(camera) × s`, rounded to whole *screen* pixels. At 3x the camera moves in ⅓-game-pixel steps, which removes the classic low-res judder. The drone sprite gets the same treatment. The HUD is drawn on its own canvas at integer positions.
- **Terrain:** baked per chunk (32×32 tiles = 512×512 px canvas) when a chunk becomes visible or changes (blight spread / cleanse re-bakes only dirty 8×8 regions). Bounded LRU cache of chunk canvases (≈ 16 on handhelds).
- **Entities:** one texture atlas → SpriteBatches for belts, items, buildings, units. Y-sorted only for tall things (trees, buildings); belts/items are flat layers. Culled to the view.
- **Lighting/night:** one tiny GLSL shader (GLES2-safe): palette tint + a low-res light-mask canvas with Bayer-dithered falloff. Emissive pixels flagged by a second atlas channel or palette index.
- **Shaders kept minimal** for old-GPU compatibility. Everything must also render correctly with shaders disabled (fallback: no night tint).

## 5. Simulation

- **Fixed timestep, 60 UPS** (30 UPS "eco" mode for H700 / battery saver), with render interpolation for movers (items, trains, enemies, drone).
- **Belts, the hot path:** consecutive belt tiles merge into **transport lines** (Factorio-style). Each line stores items as *gaps* from the line's end. Per tick only the first moving item and the line's head are touched. Fully compressed or stopped lines go to sleep. Insert and remove are O(items-in-line) worst case and rare. Junctions, splitters and machines are line endpoints.
- **Machines:** small state machines (`starved → working → blocked`). Idle machines sleep and are woken by events (item arrived, output freed, power restored). Most of a big factory costs ~0 per tick.
- **Power:** union-find over pole links, rebuilt only when the topology changes. Per tick: Σ supply vs Σ demand → satisfaction ratio. Batteries buffer.
- **Fluids:** each pipe network is one pool (volume, fluid type). Pumps add, consumers draw, tanks add capacity. No per-segment flow simulation (fast and predictable).
- **Rail:** track graph of segments. Trains path with A* over segments. Block signals reserve blocks. Trains are few, so this is cheap.
- **Smog & Blight:** smog on an 8×8-tile coarse grid, diffused every 60 ticks. Blight spread is evaluated at the border tiles only, a small random batch per tick, capped.
- **Enemies:** flow fields toward targets on the coarse grid, rebuilt incrementally when buildings change. Off-screen groups move at chunk granularity. Hard cap on simultaneous enemies (default 150).
- **Endless world:** chunks are generated lazily from a seed. Only chunks containing player structures or active Blight fronts are simulated, so empty wilderness costs nothing.

## 6. Saves (handheld-proof)

- Binary format: `love.data.pack` + **lz4** compression, with a version header and migration functions per version.
- **Autosave** every 3 min, on menu open, and on `love.focus(false)` / `love.visible(false)` (Android suspend, CFW sleep). It snapshots in the main thread (fast copy of compact arrays), then **compresses and writes on a `love.thread`**.
- **Atomic write:** write `save.tmp` → fsync → rename. Keep the last 3 autosaves.
- Campaign meta (planet progress, global research) is a separate small file.

## 7. Input

- Actions layer: `fly_x/fly_y, confirm, cancel/boost, build_menu, rotate/pipette, hotbar_prev/next, aim, deconstruct, map, pause`. The game logic only ever sees actions.
- Sources: SDL gamepad (`love.gamepadpressed`, with SDL's controller DB for CFW pads), keyboard (desktop and some Android pads), touch.
- Remapping UI plus Nintendo/Xbox face-button presets. Per-device profile auto-picked by gamepad name/GUID when it's known.

## 8. Testing & tools

- **Headless sim tests** (`tests/`, plain LuaJIT, a tiny built-in runner): belt throughput, machine ratios, power satisfaction, fluid pools, save → load round-trip equality, determinism (same inputs → same hash after N ticks).
- **Benchmark saves:** a scripted "big factory" scenario, with a CLI reporting ms/tick, so we can track performance on desktop and on device.
- **In-game debug overlay** (toggle): fps, ms/tick per subsystem, entity counts, memory.
- **luacheck** linting.
- I can run the desktop build headless in the cloud container to take screenshots, so you see progress without sideloading every build.

## 9. Build & delivery

GitHub Actions on every push to the dev branch:

| Artifact | For |
|----------|-----|
| `factorylite.love` | Any LÖVE install (desktop testing) |
| `factorylite.apk` (debug-signed) | **Sideload on the RG Rotate** |
| `factorylite-portmaster.zip` | Copy into `ports/` on muOS / Knulli / ROCKNIX |
| Windows / Linux / macOS builds | Optional, later |

Your playtest loop: I push → CI builds → you download the APK from the Actions run → install on the Rotate → tell me what feels off.

## 10. Technical risks

| Risk | Mitigation |
|------|------------|
| Lua too slow on H700 for large factories | Transport lines + sleeping machines from day one. Benchmark scenario in M1. 30 UPS eco mode. Fallback: a native C module for belts via LuaJIT FFI on desktop/Linux. |
| Flight feels wrong on a digital D-pad | M0 is *only* flight and camera, tuned on your device before anything else is built |
| Android lifecycle kills the app mid-save | Atomic saves, save on suspend, keep 3 backups |
| GPU/driver quirks on CFW | Shader-free fallback path; test on at least one CFW device (O7) |
| Scope (campaign + endless + 3 threat modes + rail) | Strict milestone order: the core factory loop is fun before threats; rail and endless come last |
