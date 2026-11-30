# Level 1: "First Light"

## Rebuilt (D80): read this first

The original design below is kept for history; where they disagree, this section wins.

- **Story:** the level opens with the **Archivist**, the Seed Vault's AI (its glowing dome is the portrait). It tells Sprig what happened, and that Victory Points will prove the valley can live again.
- **Research is spent in the Core**, one **Grassland Sample** a second. The **Seed Library is gone.**
  - A Grassland Sample is **Pip Seed + Dirt + Stone Brick**, made only in a **Fabricator**.
  - **Dirt** comes from a **Stone Crusher** (1 stone → 2 dirt). It's buildable from the start and its kit is 10 stone + 6 iron plates.
  - **Stone Brick** comes from a **furnace** set to Stone Brick (2 stone → 1 brick).
  - The sample's icon is a sprout in a clay pot.
- **No Victory research.** Once everything else is researched, **Endless Research** appears: 60 samples, then each level costs 1.5× the last, and every level is a Victory Point.
- **Victory Points:** Bronze 5 wins the level, Silver 8, Gold 11 (medals are the score). Sources in Level 1:

| Source | Points | How |
|---|---|---|
| Endless Research | 1 per level | after the whole tree |
| Ruins | 1 each, +1 for all three | restore them (below) |
| Clean factory | 2 | 5 minutes with no smog while 10 machines work |
| Hold the Line | 1 | 3 nights in a row without losing a building (not on Relaxed) |
| Archivist's Requests | 1 each | belt into the Core: 40 iron plates, 40 stone bricks, 60 dirt, 30 Pip Seeds, 15 Grassland Samples (in order) |
| Decorations | 1 | 12 lamps |

- **Ruins** (`data/ruins.lua`): three per map, each 3×3. Restore them in stages: CLEAR, then REBUILD (restored: a Victory Point and a memory the Directive reads out), then an optional IMPROVE. Deliver by belt, by machine spout, or from the Core (A on the ruin, then Y).

| Ruin | Where | Clear / Rebuild / Improve | Restored | Improved |
|---|---|---|---|---|
| Old Water Wheel | 7–11 tiles from the Core, by water if possible; visible from the start | 20 stone / 30 brick + 30 plates / 60 + 60 | makes 6 power and gives **4 Power Poles and an Electric Drill** (Level 1's only electricity, D89) | 12 power |
| Old Greenhouse | 14–22 tiles | 15 stone / 40 dirt + 20 brick + 10 Pip Seeds / 80 dirt + 20 samples | a Pip Seed into the Core every 12 s | every 6 s |
| Old Observatory | 18–27 tiles | 30 stone / 50 brick + 50 plates / 40 samples + 80 brick | the Core researches 2× as fast | 3× |

- **Discovering ruins:**
  - The first time Sprig flies near a ruin, she wonders what it is, the **Directive** explains ruins, and she wonders if there are more.
  - **Arrows** point to a ruin only when it's within 14 tiles and off screen.
- **Goals panel:** the ways to earn Victory Points with progress, four at a time, scrolling by itself. The full list, with how each works, is in the pause menu (**VICTORY POINTS**).
- **Sprig's tips** (if you ask for them) follow the new chain: stone → furnace → drill → coal → greenhouse → crusher → a sample into the Core → Cultivation → your first Victory Point.

> Status (original): **approved** (D45). Numbers are starting values to tune in playtesting.

## Purpose

Teach the whole core loop in ~15 minutes, with only single-ingredient recipes:

**fly → mine → belt → smelt → craft Seeds → research → Victory**

It also shows one full day/night cycle, so you see the night art and get a gentle preview of Silver and Gold.

## Win condition

Research **Victory** (D37).

## Target pacing (Bronze, first-time player)

| Time | What's happening |
|------|------------------|
| 0:00 | Late afternoon. Fly around, find iron and coal, hand-mine a little |
| ~2:00 | Hand-mine ore, hand-craft a furnace, load it by hand: the first plates (D64) |
| ~3:30 | First Burner Drill on iron feeding the furnace: the first automation |
| ~4:00 | **Dusk.** Second line: coal into the Core |
| ~4:30–7:30 | **Night** (3 min). Lights glow, fireflies. In Gold, the first tiny wave |
| ~5:00 | The **Greenhouse** grows the first Pip Seeds into a Seed Library (D63) |
| ~7:30 | **Dawn.** **Cultivation** researched: a pump and pipes bring water; till, water, plant |
| ~10:00 | First harvests. The farm grows; optional techs (Irrigation, Harvester, Lamps, defense, Tune-up) |
| ~16–20:00 | **Victory** researched (180 Pip Seeds since playtest #4, grown on the farm). To tune after the next playtest |

**Day/night cycle (all levels, D25):** 7 min day, 30 s dusk, 3 min night, 30 s dawn, so **11 min total**. Level 1 starts in **late afternoon**, so night falls about 4 minutes in. Every player sees a full night and the next sunrise before they can realistically finish, even a fast replay.

## Map (generated from a random seed, D23)

- **Size:** 64×64 tiles (small; everything is within a short flight).
- **The generator must guarantee:**
  - Core in the middle half of the map, on open grass (D66).
  - **Iron ore** patch (≥ 20 tiles of ore) within 6–12 tiles of the Core. A round blob or a vein lying across the way to the Core, sometimes with 1–2 more patches further out.
  - **Coal** patch (≥ 12 tiles) within 8–14 tiles of the Core, varied the same way.
  - **Stone** boulders nearby, scattered or in clusters (for hand-mining / extra furnaces).
  - **Copper ore** visible somewhere but *not usable yet*. It teases Level 2.
  - 1–2 **Blight** patches at the map edge, ≥ 20 tiles from the Core, each with a thin withered rim and its own Blight Heart (D68; Hearts sleep in Bronze). In Bronze they're just scenery. In Silver they creep. In Gold, their Hearts also send night waves.
  - Water within 16 tiles of the Core for the first pump (a pond is dug if the land made none), but none closer than 4.5 tiles.
- **Landscape flavour (D66):** each seed rolls one: **meadow**, **lakeland** (more lakes, closer in), **forest** (dense woods), **river** (a wide stream past the Core) or **rocky** (boulder fields).

## Starting Core inventory: nothing but coal (D64)

You start with **20 coal** and nothing else. Overcoming manual labour is what makes automation satisfying, so you earn every machine.

1. **Hand-mine** 10 iron ore: hold A on ore with an empty hand. It goes straight to the Core.
2. **Hand-craft** a Stone Furnace: X → Crafting → Y (1 s).
3. Place it with its gold spout **against the Core** and **load it by hand**: A on it, then Y loads ore from the Core (X takes output out). Plates go straight into the Core.
4. 8 plates make the first **Burner Drill**. Put it on iron with its spout into the furnace's back, and the factory starts running itself.
5. Stone (for the Greenhouse and Seed Library) is hand-mined from the tan boulders, and coal from the coal patch, until drills take over.

The 20 coal keeps the first furnace and drill burning while you set up a coal line; coal can also be hand-mined. Nothing can soft-lock: mining, crafting and loading by hand always work.

- Placing a building **always uses a kit**. Resources are never spent at placement (D32). More kits must be crafted first: in a Fabricator, or queued by hand at the Core from the build menu (1 s per kit, D44).
- **Deconstructing returns a kit**, so nothing is ever lost.
- **Hand-mining** (hold A on ore) is the last-resort backstop: the drone can always mine iron or coal into the Core.

## Items in Level 1

Iron ore · coal · stone · iron plate · **Pip Seed** (Gear and copper exist in the world but are locked)

## Buildings available

| Building | Size | Kit recipe (first pass) | Notes |
|----------|------|-------------------|-------|
| Core (Seed Vault) | 3×3 | pre-placed | Accepts anything belted into it |
| Burner Drill | 2×2 | 8 iron plate | Burns coal, emits smog |
| Conveyor (T1) | 1×1 | 1 iron plate | |
| Stone Furnace | 2×2 | 10 iron ore | Burns coal, emits smog. Iron ore (not stone) so the first extra furnace points you at your iron line (playtest #1) |
| Fabricator (burner) | 2×2 | 12 iron plate | Makes kits (no seeds since D63) |
| Greenhouse | 2×2 | 6 iron plate + 4 stone | 1 Pip Seed / 15 s by day, / 30 s at night |
| Water Pump, Pipe, Underground Pipe, Irrigator, Harvester | | see [AGRICULTURE.md](../AGRICULTURE.md) | After research |
| Seed Library | 2×2 | 10 iron plate + 5 stone | Consumes Pip Seeds to research |
| Chest | 1×1 | 4 iron plate | |
| Junction | 1×1 | 3 iron plate | Lets belts cross |
| Bramble Hedge | 1×1 | 2 Pip Seeds | After research (seeds pay for defense, D63) |
| Pebble Thrower | 2×2 | 8 iron plate + 4 Pip Seeds | After research; ammo = stone or iron plate by belt |

## Recipes

| Machine | Input | Output | Time |
|---------|-------|--------|------|
| Furnace | 1 iron ore | 1 iron plate | 2 s |
| Greenhouse | (sunlight) | 1 Pip Seed | 15 s (30 s at night) |
| Pip plant (wet farmland) | 1 Pip Seed | 3 Pip Seeds | 60 s |

## Research tree (Level 1 cap)

```
 [Pip Seed: known from start]
        │
        ├── Cultivation ........... 5 Pip  (tools, pump, pipes)
        │      ├── Irrigation ..... 8 Pip  (irrigator, underground pipes)
        │      └── Harvester ...... 10 Pip
        ├── Bramble Hedges ........ 5 Pip
        │      └── Pebble Thrower . 10 Pip
        ├── Lamps ................. 4 Pip
        ├── Drone Tune-up ......... 8 Pip  (+20% flight speed)
        │
        └── VICTORY ............... 60 Pip (needs Cultivation)
```

- Seed Library research speed: about 1 Pip every 6 s per library.
- Seeds grow on the farm (3 per plant per minute), so Victory's 60 is a goal for the farm, not a wait (D63).

## Difficulty variants

| Medal | Threat | Level 1 specifics |
|-------|--------|-------------------|
| Bronze | Peaceful | Blight patches are static scenery |
| Silver | Creeping | Smog from burner drills and furnaces makes the edge Blight creep toward polluters. It probably won't reach you in 15 min unless you over-build, so it's a gentle lesson |
| Gold | Creeping + Night Waves | First night: 2–3 Smoglings. The drone laser (3-tile lock-on) can handle them, or a Pebble Thrower can. Each extra night adds a few |

## Teaching (no text walls)

- **Sprig's tips** (if you asked for guidance): a two-page tip when some of the goals come up (10 tips in all, down from 16 after playtest #2; the tip length was fine, the count wasn't). The goals run in order: fly → mine 10 iron by hand → craft and load a furnace → drill on iron, belted to the furnace → belt coal to the Core → Greenhouse → Seed Library → Cultivation → pipe water to the Core → plant 3 → harvest → Victory. There's no Goals panel since playtest #2 (D65).
- Tips never assume where things are: the iron is never next to the Core, so the drill tip says to belt its ore to the furnace.
- Short Archivist dialogue boxes at key moments (first plate, first night, Victory), if we want story (O4).

## Fuel (decided, D42)

**Burner machines draw coal straight from the Core's stock.** No fuel belts. You still have to mine coal *into* the Core (a second, simple mining line), and every burner still smokes. That smog is what makes the Blight creep in Silver.

- If the Core runs out of coal, burners stop and show a "no fuel" badge. Sprig's coal tip suggests building a coal line.
- This keeps Level 1 single-ingredient (D38). Option C (no fuel) was rejected because it would remove smog, and Creeping (Silver) depends on smog.
