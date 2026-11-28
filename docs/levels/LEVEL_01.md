# Level 1: "First Light" (DRAFT, awaiting approval)

> Status: **draft**. Anything marked ❓ needs your decision. Numbers are starting values to tune in playtesting.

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
| ~12–15:00 | **Victory** researched |

**Day/night cycle (proposed for all levels):** 7 min day, 30 s dusk, 3 min night, 30 s dawn, so **11 min total**. Level 1 starts in **late afternoon**, so night falls about 4 minutes in. Every player sees a full night and the next sunrise before they can realistically finish, even a fast replay.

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

## Starting Core inventory

| Item | Amount | Enough for |
|------|--------|-----------|
| Iron plate | 40 | ~2 drills + 1 furnace + belts |
| Stone | 20 | 2 furnaces |
| Coal | 10 | Fuel to get going |

## Items in Level 1

Iron ore · coal · stone · iron plate · **Pip Seed** (Gear and copper exist in the world but are locked)

## Buildings available

| Building | Size | Cost (first pass) | Notes |
|----------|------|-------------------|-------|
| Core (Seed Vault) | 3×3 | pre-placed | Accepts anything belted into it |
| Burner Drill | 2×2 | 8 iron plate | Burns coal, emits smog |
| Conveyor (T1) | 1×1 | 1 iron plate | |
| Stone Furnace | 2×2 | 10 stone | Burns coal, emits smog |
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
| Furnace | 1 stone (ore) | — | (stone is used raw) |
| Fabricator | 2 iron plate | 1 Pip Seed | 4 s |

## Research tree (Level 1 cap)

```
 [Pip Seed: known from start]
        │
        ├── Bramble Hedges ........ 5 Pip
        ├── Pebble Thrower ........ 10 Pip (needs Hedges)
        ├── Drone Tune-up ......... 8 Pip  (+20% flight speed)
        │
        └── VICTORY ............... 30 Pip
```

- Victory doesn't require the side techs. They're useful in Silver/Gold and feel nice in Bronze.
- Seed Library research speed: about 1 Pip every 6 s. Victory alone takes ~3 min of research, so it's a satisfying final stretch where you watch the bar fill.

## Difficulty variants

| Medal | Threat | Level 1 specifics |
|-------|--------|-------------------|
| Bronze | Peaceful | Blight patches are static scenery |
| Silver | Creeping | Smog from burner drills and furnaces makes the edge Blight creep toward polluters. It probably won't reach you in 15 min unless you over-build, so it's a gentle lesson |
| Gold | Creeping + Night Waves | First night: 2–3 Smoglings. The drone laser (3-tile lock-on) can handle them, or a Pebble Thrower can. Each extra night adds a few |

## Teaching (no text walls)

- A **Goals panel** with 3 live hints: "Mine iron ore", "Belt iron into a furnace", "Make Pip Seeds"…
- Short Archivist dialogue boxes at key moments (first plate, first night, Victory), if we want story (O4).

## ❓ Open question: fuel

**Burner machines need coal, and coal is a second ingredient.** A furnace that smelts ore *and* burns coal is a two-input machine. That's exactly the problem Level 2 is built to introduce with Long Suction. If fuel works like any other ingredient, Level 1 already needs mixed belts, which breaks the "single-ingredient Level 1" beat.

| Option | How it works | Trade-off |
|--------|-------------|-----------|
| **A. Fuel from the Core (recommended)** | Burner machines draw coal **straight from the Core's stock**, no belts needed. You still have to mine coal *into* the Core, and smoke still rises from every burner. | Level 1 stays single-ingredient. Coal is still a real job, and the dirty-to-clean arc is intact. Less belt logistics for fuel. |
| B. Fuel is a normal ingredient | Coal must be belted in like ore | Level 1 needs mixed belts and gets harder. It undermines Level 2's lesson. |
| C. No fuel in Level 1 | Level 1 machines are hand-cranked or clockwork; coal and smog start in Level 2 or 3 | Simplest, but loses the "dirty start" from minute one |
