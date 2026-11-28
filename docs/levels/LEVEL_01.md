# Level 1: "First Light"

> Status: **approved** (D45). Numbers are starting values to tune in playtesting.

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
| ~2:00 | First Burner Drill on iron, belt into a Stone Furnace, plates into the Core |
| ~4:00 | **Dusk.** Second line: coal into the Core |
| ~4:30–7:30 | **Night** (3 min). Lights glow, fireflies. In Gold, the first tiny wave |
| ~7:30 | **Dawn.** Fabricator makes **Pip Seeds** from iron plates, belted into a Seed Library |
| ~9:00 | Optional small techs (defense, drone speed) |
| ~14–16:00 | **Victory** researched (60 Pip Seeds, D59) |

**Day/night cycle (all levels, D25):** 7 min day, 30 s dusk, 3 min night, 30 s dawn, so **11 min total**. Level 1 starts in **late afternoon**, so night falls about 4 minutes in. Every player sees a full night and the next sunrise before they can realistically finish, even a fast replay.

## Map (generated from a random seed, D23)

- **Size:** 64×64 tiles (small; everything is within a short flight).
- **The generator must guarantee:**
  - Core in the centre third of the map, on open grass.
  - **Iron ore** patch (≥ 20 tiles of ore) within 6–12 tiles of the Core.
  - **Coal** patch (≥ 12 tiles) within 8–14 tiles of the Core.
  - **Stone** boulders scattered nearby (for hand-mining / extra furnaces).
  - **Copper ore** visible somewhere but *not usable yet*. It teases Level 2.
  - 1–2 **Blight** patches at the map edge, ≥ 20 tiles from the Core. In Bronze they're just scenery. In Silver they creep. In Gold, one has a small **Blight Heart** that sends night waves.
  - A pond or stream for looks (no pumps yet).

## Starting Core inventory: machine kits, not resources (D43)

You start with **machine kits** instead of raw materials, so you can't soft-lock by spending badly.

| Kit | Amount | For |
|-----|--------|-----|
| Burner Drill | 2 | One on iron, one on coal |
| Stone Furnace | 1 | Iron ore → plates |
| Fabricator | 1 | Plates → Pip Seeds |
| Seed Library | 1 | Research |
| Conveyor | 40 | Enough to reach ore 12–14 tiles away and connect everything |
| Junction | 2 | Belt crossings |
| **Coal** (fuel only) | 20 | Keeps burners running until your coal line delivers. Not a building material |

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
| Fabricator (burner) | 2×2 | 12 iron plate | Iron plate → Pip Seed |
| Seed Library | 2×2 | 10 iron plate + 5 stone | Consumes Pip Seeds to research |
| Chest | 1×1 | 4 iron plate | |
| Junction | 1×1 | 3 iron plate | Lets belts cross |
| Bramble Hedge | 1×1 | 2 stone | After research (see below) |
| Pebble Thrower | 2×2 | 10 iron plate + 5 stone | After research; ammo = stone or iron plate by belt |

## Recipes

| Machine | Input | Output | Time |
|---------|-------|--------|------|
| Furnace | 1 iron ore | 1 iron plate | 2 s |
| Fabricator | 2 iron plate | 1 Pip Seed | 4 s |

## Research tree (Level 1 cap)

```
 [Pip Seed: known from start]
        │
        ├── Bramble Hedges ........ 5 Pip
        ├── Pebble Thrower ........ 10 Pip (needs Hedges)
        ├── Drone Tune-up ......... 8 Pip  (+20% flight speed)
        ├── Lamps ................. 4 Pip  (light at night; burn coal)
        │
        └── VICTORY ............... 60 Pip
```

- Victory doesn't require the side techs. They're useful in Silver/Gold and feel nice in Bronze.
- Seed Library research speed: about 1 Pip every 6 s per library. Victory alone takes ~6 min with one library (less with more), a satisfying final stretch where you watch the bar fill. Raised from 30 so fast replays still see the night (D59).

## Difficulty variants

| Medal | Threat | Level 1 specifics |
|-------|--------|-------------------|
| Bronze | Peaceful | Blight patches are static scenery |
| Silver | Creeping | Smog from burner drills and furnaces makes the edge Blight creep toward polluters. It probably won't reach you in 15 min unless you over-build, so it's a gentle lesson |
| Gold | Creeping + Night Waves | First night: 2–3 Smoglings. The drone laser (3-tile lock-on) can handle them, or a Pebble Thrower can. Each extra night adds a few |

## Teaching (no text walls)

- A **Goals panel** with 3 live hints: "Mine iron ore", "Belt iron into a furnace", "Make Pip Seeds"…
- Short Archivist dialogue boxes at key moments (first plate, first night, Victory), if we want story (O4).

## Fuel (decided, D42)

**Burner machines draw coal straight from the Core's stock.** No fuel belts. You still have to mine coal *into* the Core (a second, simple mining line), and every burner still smokes. That smog is what makes the Blight creep in Silver.

- If the Core runs out of coal, burners stop and show a "no fuel" badge. The Goals panel suggests building a coal line.
- This keeps Level 1 single-ingredient (D38). Option C (no fuel) was rejected because it would remove smog, and Creeping (Silver) depends on smog.
