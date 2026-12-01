# Art Direction

**Golden Sun lushness for nature, Advance Wars clarity for everything you build (D11). Solarpunk in every detail (D4).**

![Sprite sheet](concept/sprites.png)

## 1. The look in one paragraph

Bright, saturated meadows with dithered grass and hand-placed flowers (Golden Sun). On top of that sit chunky, outlined machines with flat colour blocks you can read at a glance (Advance Wars). Buildings are **cream with gold trim and teal glass**, and every one has a **moss tuft or vine**. Smoke from dirty buildings is **tinged violet** because it feeds the Blight. The **Blight** is the only place violet and magenta appear, so it reads instantly as "wrong".

> **Brightness (D19):** the official look is the classic style lifted **25% brighter** (HSV value ×1.25, re-quantised to 15-bit). It's set in `tools/concept_art/pix.py` (`FL_BRIGHTEN`, default 0.25). The options you compared are in `concept/style_compare.png`.

## 2. Resolution & scaling (D9, D10)

- **Tile:** 16×16 px. Buildings 1×1, 2×2, 3×3 (World Tree 7×7).
- **Internal view = screen size ÷ integer scale.** No fractional scaling, so pixels stay crisp:

| Screen | Default scale | View (game px) | Tiles visible |
|--------|---------------|----------------|---------------|
| RG Rotate 720×720 | **3x** **[P10]** | 240×240 | 15×15 |
| RG Rotate 720×720 | 2x (option) | 360×360 | 22.5×22.5 |
| 640×480 handhelds | 2x | 320×240 | 20×15 |
| 1280×720 (RP5 etc.) | 3x | 426×240 | 26.6×15 |
| 1920×1080 desktop | 4x | 480×270 | 30×17 |

- At 3x on the Rotate (≈290 PPI) a 16 px tile is about **4.2 mm**, almost exactly a tile on a real GBA screen.
- Leftover pixels (e.g. 720 isn't divisible by some scales) become a thin themed border.
- **Map mode** zooms out to 2 px/tile or 1 px/tile (pre-rendered minimap), not to fractional scales.

## 3. Palette

![Palette](concept/palette.png)

- **Brightness:** base ramps are lifted 25% (D19). Hex values in the code are the *pre-lift* ramps; `concept/palette.png` shows the final colours.
- **GBA 15-bit colour:** every channel is a multiple of 8 (`tools/concept_art/pix.py` enforces this).
- **Ramps:** ink · leaf · earth · water · stone · sun · copper · teal · cream · blight · rust · bloom · red · night · iron.
- **Rules:**
  - Outlines use **ink**, not pure black. Nature uses its own darkest green (`leaf 0`) for softer edges.
  - **Blight hues** (blight ramp, plus rust on Rustbeetles) are **reserved** for the Blight.
  - **Teal = clean tech** (glass, pipes, power indicators). **Gold = trim and energy.** **Cream = building bodies.**
  - Ideally a sprite uses ≤ 16 colours (a GBA habit, not a hard rule).
- Blending (shadows, HUD translucency, night) re-quantises to 15-bit, like the GBA's blend unit.

## 4. Sprite rules

| Thing | Spec |
|-------|------|
| Buildings | 3/4 top-down: top face, 1 px highlight on top/left, 3–5 px darker **front lip**, rounded 2 px corners, ink outline. Drop shadow 2 px down-right (darkens the ground one ramp step). |
| Nature | Outlined with `leaf 0`, soft 4-step shading, light from top-left. Trees overlap the tile above (36 px tall). |
| Units | 16×16 string-grid sprites, auto-outlined. Flyers get a ground shadow. |
| Items | **8×8 icons**, shape-coded (ore = lump, plate = ingot, gear, chip, flask, drop, leaf, crystal) and then colour-coded. On belts they ride centred, 2 per tile. |
| Belts | Tier shown by rail colour: **grey / teal / gold**. Chevrons scroll in the direction of travel at item speed. |
| Terrain | Grass is dithered by noise. Shores get a dirt bank on top edges and foam elsewhere. Blight edges use **ordered (Bayer) dithering** for an organic, very GBA, transition. |
| UI | Cream "paper" windows with ink lines, a green frame and gold corner studs; 5×7 caps font; 3×5 number font; green section tabs (`concept/mockup_build_menu.png`). |

### Machine readability details

| Element | Spec |
|---------|------|
| **Intake grille** | Dark slotted strip on the **back** edge (the only intake side). **1–3 small bars** show the machine's Reach (D36) |
| **Spout** | Gold chute on the **front** edge. It's the one place output leaves (D46) |
| **Pipe ports** | Small teal collars on the **side** edges, only on machines that use fluids |
| **Suction** | Strong white/teal streams converging on the intake, a teal glow arc while pulling, a white puff when spitting (D35) |
| **Status badges** | 8×8 icon in the top-right corner: missing input, output blocked, no fuel, no power |
| **Counts** | "×12" in the 3×5 number font on Hotbar slots and craft tiles |
| **Nature Samples** | A sprout in a clay pot, coloured by its land: Grassland green, Riverbank blue (D83) |
| **Journal pages** | Dialogue on cream paper, a small sheet icon in place of a portrait, the date on the tag (D103) |
| **Medals** | Ribbon + disc. Bronze = rust, silver = pale stone, gold = sun. Level nodes are ringed with the best medal earned |

## 5. Animation budget

| Thing | Frames | Rate |
|-------|--------|------|
| Conveyor | 8 (scroll) | Tied to belt speed |
| Drill bit / turbine / gears | 4–8 | Tied to work rate (stops when idle, which doubles as status info) |
| Furnace glow / core sapling glow | 2 | 4 fps flicker |
| Drone | 2 propeller frames × 3 lean poses | 12 fps |
| Enemies | 2–4 walk/hover frames | 8 fps |
| Blight Heart | 2 (pulse) | Speeds up before a wave |
| Bloom-in (construction) | 6 | Scale-in + petal burst |
| Healed land | Flowers pop in over ~2 s | |

## 6. Lighting: day & night (D25)

- Night tints the world toward `night 1` (HUD untouched). **Light pools** around furnaces, the Core, lamps and sprinklers use **dithered falloff** instead of smooth gradients. **Emissive** pixels (Blight glow, sunstone, flower centres → fireflies) stay full-bright.
- See `concept/mockup_night.png`. In-engine this is one small shader (palette tint + light mask canvas).

## 7. Concept art index

| File | Shows |
|------|-------|
| `concept/mockup_rotate_3x.png` | Main gameplay on the Rotate at 3x (240×240) |
| `concept/mockup_rotate_2x.png` | Same scene at 2x (360×360): more factory, smaller pixels |
| `concept/mockup_4x3_2x.png` | A 4:3 screen at 2x (320×240), e.g. a desktop window |
| `concept/mockup_aim.png` | Hold-L2 precision cursor (build-range ring) |
| `concept/mockup_night.png` | Night lighting |
| `concept/mockup_build_menu.png` | An early build menu (superseded by the player menu's Craft tab) |
| `concept/mockup_research.png` | An early research menu (research is now spent in the Core, D80) |
| `concept/mockup_startup.png` | Start-up screen (now: Continue, Story Mode, Freeplay, Settings) |
| `concept/mockup_level_select.png` | An early level select (medals are now a score, difficulty is Relaxed/Standard/Wild, D79) |
| `concept/name_ideas.png` | 10 name/logo sketches + current title |
| `concept/sprites.png` | Buildings, tiles, units, items, terrain |
| `concept/palette.png` | The 15-bit palette ramps |
| `concept/world_overview.png` | The whole mockup map at 2x |
| `concept/vacuum_particles.gif` | Vacuum machines at device scale (3x): subtle / medium / **strong (chosen, D35)** suction particles |
| `concept/two_input_options.png` | Feeding two-ingredient recipes: mixed belt vs **Long Suction (chosen, D36)** vs two-lane belts |
| `concept/style_compare.png` | Brightness options: classic · **classic +25% (chosen)** · bright |

All of it is generated by `tools/concept_art/` (Python + Pillow). Run `make concept` to regenerate. The palette and sprite code are the seed of the real asset pipeline (open question O3: who makes final art).
