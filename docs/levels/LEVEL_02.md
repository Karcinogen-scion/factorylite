# Level 2: "Copper Creek"

## Redone the new way (D85): read this first

The original spec below is kept for history; where they disagree, this section wins (also D81–D84: one set of rules, Nature Samples, the 3×3 Fabricator).

- **Won with Victory Points:** Bronze 6, Silver 10, Gold 14. There's no Victory research.
- **Research** is spent in the Core:
  - Grassland Samples for Logistics II, Copper and Gears, Minerals and Salting;
  - **Riverbank Samples** (Sprout Seed + Stone Brick + Minerals) for everything after;
  - **Endless Research** (Level 2's own) once the tree is done.
- **Ways to earn points:**
  - Endless Research;
  - ruins (+1 for all four);
  - **Cure Hearts:** a point per Blight Heart cured with a Remedy (D86);
  - **Greening:** a point each at 50, 150 and 300 tiles of withered ground regrown;
  - clean factory;
  - Hold the Line;
  - Archivist's Requests: 60 copper plates, 60 Minerals, 40 Sprout Seeds, 20 Riverbank Samples, 20 Grass Seeds;
  - 16 lamps.
- **Ruins:**
  - **Old Pump House:** new, visible by the pocket. Restored, it keeps farmland within 6 tiles watered (9 improved).
  - **Old Water Wheel:** by the creek if it can be. Makes 6 power (12 improved), and gives 4 Power Poles and an Electric Drill.
- **Electricity (D89):** research **Electricity** (50 Grassland Samples: Power Poles, Electric Drill) and then **Wind Power** (60 Riverbank Samples: Wind Turbines, Batteries).
  - **Old Observatory:** far out.
  - **Old Apothecary (D86):** farthest out. Clear 30 stone; rebuild with 40 Stone Bricks, 40 copper plates, 20 Salt. Restored, it **brews a Remedy** every 40 s (20 s improved) from 10 Salt, 10 Minerals and 5 Riverbank Samples, delivered by belt, spout or Y from the Core. It holds two batches. The Remedy goes into the Core.
- **Story:** the Archivist opens the level: the land is drained, and greening it makes room for the factory.


> Status: **built** (D73 world, D74 content), ready for its first playtest. Numbers are first guesses for tuning.

## Purpose

Level 1 taught the loop. Level 2 is about **growth**: the factory outgrows its patch of land, earns more land back from the Blight, and then scales up to research at volume.

**cramped → cross the creek → two-ingredient recipes → regrow grass on withered ground → room to grow → scale up → Victory**

Decided with you:
- **Research starts over:** Level 1's techs are researched again.
- **A creek** separates the Core from the copper. Crossing it needs **Underground Belts**. **Splitters** come in this level too.
- **Minerals are the fertilizer.** You fertilize the land with Minerals: they put nutrients back into the ground. There's no separate Fertilizer item.
- **The Stone Crusher** is the one new machine; it makes Minerals, and Salt from salt rock.
- **Salt** kills Blight: a new ore to find on the map, crushed into Salt, spent to turn Blight into withered ground. **The Fabricator crafts everything else:** gears and all kits. **Grass Seeds grow in the Greenhouse**, from Pip Seeds.
- **Sprout Seeds come from their own plant, which needs fertilized soil.** The first Sprout Seeds come from a Greenhouse fed with Minerals.
- **Item selectors.**
  - The **Greenhouse** and the **Stone Furnace** each get one, and both **make nothing until you pick** a recipe (in Level 1 too).
  - Both are a simple list to scroll through, like the old Fabricator picker.
- **Costs scale fast.** **Higher-tier buildings** and **stackable upgrades** come in.
- **A higher-tier kit is crafted from the tier below plus new materials.** For example, Fast Belt = 1 Conveyor kit + gears, so old buildings never pile up.
  - Everything is crafted first.
  - Building an upgrade on top of the old building sends the old kit back to the Core, ready to be crafted into the next upgrade.
- **Ore never runs out.** A drill's speed depends on **how much ore is under it and how rich it is**, and richness grows with distance from the Core (D69). **No par time.**
- **The Blight and withered ground** follow the general rules in D68: withered ground is what the Blight leaves behind when it dies back.
- **Length:** about 45–50 min on Bronze.

## Win condition

Research **Victory** (300 Sprout Seeds).

## The flow

### Act 1: A familiar start, in a tight spot (0–10 min)

- You start with 20 coal and nothing else (D64): hand-mine, hand-craft a furnace, load it by hand, then the first drill.
- **The Core sits in a pocket of good land**, about 12 tiles across.
  - The creek runs along one side.
  - **Withered ground** surrounds the rest: dormant Blight, grey and still. It never spreads, and **nothing can be built on it**.
- The pocket holds:
  - a **small** iron patch and a **small** coal patch;
  - a few boulders;
  - a pond.
- **The Greenhouse and the furnace make nothing until you choose:** A on one opens its list. Pick **Iron Plate** for the furnace and **Pip Seed** for the Greenhouse. Then you set up a Seed Library, research Cultivation again and start a small farm.
- **The pressure:** belts, furnaces, the farm and the libraries all compete for the same few tiles. Sprig remarks that it's getting crowded.

### Act 2: Across the creek (10–18 min)

- **Copper** lies across the creek.
- **Logistics II** research unlocks:
  - **Underground Belts**: like underground pipes, up to 5 tiles apart.
  - **Splitters**: one belt in, two out, taking turns.
- **The Stone Furnace's selector:** **Iron Plate** or **Copper Plate**. The furnace takes in only the ore for its chosen recipe. Y on the panel loads that ore from the Core, so copper can be smelted by hand before any belts cross the creek.
- **Gears:** the Fabricator makes 1 gear from 2 iron plates.
  - Every new Level 2 kit costs gears and copper.
  - From here, belt-fed Fabricators making kits are worth building.
- The land across the creek is also small. You now have two cramped pockets.

### Act 3: Minerals and Sprout Seeds (18–26 min)

- **Stone Crusher** research. A 2×2 machine that turns **1 stone + 1 iron ore** into **2 Minerals**, the first recipe with two ingredients.
  - The obvious first try is one belt carrying both, which is clumsy: the mixed belt jams.
  - **Long Suction** research (D36) lets a machine pull from belts up to 2 tiles deep, so two belts can sit side by side behind it. That's the clean fix.
- **The first Sprout Seeds:** set the Greenhouse to **Sprout Seed**. It takes 1 Mineral per seed (load it by hand with Y, or belt it in) and grows them **slowly**: 1 every 40 s by day, half speed at night.
- **The Sprout plant:**
  - The **Fertilize** tool joins the tool bar. It puts 1 Mineral from the Core into a farmland tile.
  - A **Sprout Seed** planted on **wet, fertilized** farmland grows in 90 s and gives **3 Sprout Seeds**.
  - Harvesting uses up the Minerals as well as the water.
  - Pip plants don't need fertilizing, as before.
- From here, research is paid in **Sprout Seeds**.
- **The squeeze is at its worst here:** Sprout farms need room you don't have.

### Act 4: Regrowth: taking the land back (26–34 min)

- **Regrowth** research unlocks **Grass Seeds** (a new Greenhouse choice: 1 Pip Seed in, 1 Grass Seed out) and the **Bloom Sprinkler**.
- **Regrowing withered ground:** water it, fertilize it with Minerals, plant a Grass Seed and watch it spread. Step by step under [How the ground is revived](#how-the-ground-is-revived) below.
- **What regrowing gets you:**
  - **lots of land**;
  - the way out to **richer ore** farther from the Core, which is more and more often surrounded by withered ground.
- Grass opens it up. This is the moment the map turns from cramped to open.
- **The trade-off (Silver and Gold):** withered ground is a firebreak the Blight can't cross. Regrowing it gives you room, but it also opens a path for the Blight, and prepared ground left unplanted is its favourite food. Plant what you prepare, and watch your edges.

### Salt: killing Blight that comes too close (from Act 3 on)

- **Salt rock** is a new ore: white crystals on the ground, somewhere out on the map for you to find (mid-distance, never in the Core's pocket).
- Mine it by hand or with a drill, then crush it: the **Stone Crusher** turns **1 salt rock into 2 Salt** (its second recipe, picked in its list).
- **Salting** research (Pip, 25, after the Stone Crusher) adds the **Salt** tool. It spends 1 Salt on a tile and turns it straight into **withered ground**:
  - **on living Blight**, that kills the tile. Salt a line across a patch, and the part cut off from its Heart dies back by itself, one tile a second;
  - **on grass**, you salt the earth on purpose to make a **firebreak** the Blight can't cross.
- Salt never feeds the Blight. It's how you protect your base on Silver and Gold.

### Act 5: Scale up (34–50 min)

Bigger, faster lines on the new land:

- **Higher-tier buildings.** Each upgrade kit is crafted from the old kit plus new materials, then built on top of the old building, whose kit goes back to the Core:

| Upgrade | Kit (Fabricator) | Better at |
|---------|------------------|-----------|
| Geared Drill | 1 Burner Drill + 4 gears + 4 copper plate | Mines 2× as fast, same coal |
| Brick Furnace | 1 Stone Furnace + 8 stone + 4 copper plate | Smelts 2× as fast |
| Fast Belt | 1 Conveyor + 1 gear | 2× speed |
| Bloom Sprinkler | 1 Irrigator + 4 gears + 4 copper plate | Waters and fertilizes (with Minerals) within 3 tiles, withered ground included |

- **Stackable upgrades.** Each level of one costs twice the last:

| Upgrade | Per level | Levels | Cost (Sprout Seeds) |
|---------|-----------|--------|---------------------|
| Drill Speed | +25% | I–III | 20 · 40 · 80 |
| Furnace Speed | +25% | I–III | 20 · 40 · 80 |
| Growth | Crops +20% faster | I–III | 25 · 50 · 100 |
| Library Speed | Seeds studied 20% faster | I–III | 30 · 60 · 120 |

- **Research at volume.** Victory costs 300 Sprout Seeds.
  - One Seed Library studies 10 seeds a minute.
  - At 300 seeds, 2 libraries need about 15 minutes of studying alone; 6 to 8 finish in under 5.
  - The upgrades and a big Sprout farm are what get you there.

## Costs scale fast

Each tier costs roughly 3× the one before:

| Tier | Paid in | Techs | Cost |
|------|---------|-------|------|
| 1 | Pip | Level 1's tree again: Cultivation, Lamps, Hedges, Tune-up, Irrigation, Harvester, Thrower | 10–30 (as in Level 1 since D72) |
| 2 | Pip | Logistics II (Underground Belts, Splitters) · Copper and Gears · Stone Crusher · Salting | 40 · 50 · 60 · 50 (doubled in D74) |
| 3 | Sprout | Long Suction · Regrowth (Grass Seeds, Bloom Sprinkler) | 30 · 50 |
| 4 | Sprout | Geared Drill · Brick Furnace · Fast Belt | 60 · 60 · 80 |
| ∞ | Sprout | The stackable upgrades | 20 → 120, doubling |
| Victory | Sprout | — | 300 |

## Every item: where it's made, what it's for

| Item | Made in | From | Used for |
|------|---------|------|----------|
| Iron ore, coal, stone, copper ore | Drills, or hand-mining | The ground | Smelting, fuel, recipes |
| Iron plate, copper plate | Stone Furnace (pick the recipe) | 1 ore | Kits, gears |
| Gear | Fabricator | 2 iron plate | Level 2 kits and upgrades |
| Pip Seed | Greenhouse (Pip) or a Pip plant | Sunlight / farming | Tier 1–2 research; Grass Seeds |
| Minerals (the fertilizer) | Stone Crusher | 1 stone + 1 iron ore → 2 | Fertilizing farmland for Sprouts, the Sprout Greenhouse, preparing withered ground |
| Sprout Seed | Greenhouse (Sprout, 1 Mineral each) or a Sprout plant | Minerals / farming | Tier 3+ research and Victory |
| Grass Seed | Greenhouse (Grass, after Regrowth) | 1 Pip Seed | Regrowing withered ground |
| Salt rock | Drills, or hand-mining | Salt deposits on the map | The Stone Crusher |
| Salt | Stone Crusher | 1 salt rock → 2 | The Salt tool: kills Blight, makes firebreaks |

## How plants are grown (on grassland, as in Level 1)

1. **Till** a grass or sand tile: it becomes farmland.
2. **Water** it: wet farmland.
3. **Fertilize** it (Sprout only): 1 Mineral from the Core.
4. **Plant** a seed with the matching tool:
   - **Pip Seed:** needs wet farmland. Grows in 60 s, gives 3 Pip Seeds.
   - **Sprout Seed:** needs wet **and fertilized** farmland. Grows in 90 s, gives 3 Sprout Seeds.
5. **Harvest** with A: the seeds go to the Core, and the tile is dry, unfertilized farmland again. Water it (and fertilize it, for Sprout) before planting again.

Irrigators keep farmland wet. The Bloom Sprinkler also keeps it fertilized.

## How the ground is revived

Withered ground is grey, dead land around the Core's pocket. It can't be tilled or built on.

1. **Water** a withered tile (5 water).
2. **Fertilize** it with 1 Mineral.
   - Steps 1 and 2 work **by hand** with the Water and Fertilize tools.
   - The **Bloom Sprinkler** (the Irrigator's next tier) does both automatically within 3 tiles: water from a pipe, Minerals from a belt.
   - The tile is now **prepared**: dark, damp soil.
3. **Plant a Grass Seed** on a prepared tile with the Grass Seed tool.
4. **The grass spreads** across prepared tiles within **4 tiles** of the seed, **one tile a second**, with a cutesy, flowery animation:
   - each tile greens from its centre;
   - little flowers pop up with a bounce, and a few petals drift off;
   - a soft chime plays on the beat as each tile turns.

   Unprepared tiles stop it, so you choose the shape you regrow.
5. **It's ordinary grassland now**, exactly like Level 1's. The prepared state is gone. To farm it, till, water (and fertilize) it like any other grass.

**Nothing can be built on withered or prepared ground.** Only grass, as in Level 1 (grass or sand).

## Item selectors (Greenhouse, Stone Furnace)

A on the machine opens its panel, which shows a short list (UP/DOWN to scroll, A to choose) above the usual status, input and progress lines:

| Machine | Choices | Default |
|---------|---------|---------|
| Greenhouse | Nothing · Pip Seed (sunlight only) · Sprout Seed (1 Mineral each) · Grass Seed (1 Pip Seed each) | Nothing |
| Stone Furnace | Nothing · Iron Plate · Copper Plate | Nothing |

Switching recipes hands any loaded inputs back to the Core, as the Fabricator does.

## Map (generated, D23; built in step 2, D73: see `data/levels/level02.lua` for the exact numbers)

- **Size:** 80×80 (64×64 in Level 1).
- **The generator must guarantee:**
  - The Core is in a pocket of good land, about 12 tiles across. **Withered ground gets more common with distance** from the Core: patchy just outside the pocket, mostly withered far out.
  - **A creek** (3 tiles wide) runs past the pocket, 6–10 tiles from the Core.
  - **Copper** across the creek, in a second small pocket.
  - Small iron and coal patches in the Core's pocket.
  - **Ore richness by distance** (D69): plain near the Core, rich (×1.5 per tile) farther out, very rich (×2) far away, near the Blight. Rich patches are also bigger.
  - A pond in the pocket.
  - **Salt deposits** at mid-distance, outside the pocket.
  - **Living Blight** at the map edge, **each patch with its Heart** (D68), with a thin withered rim.
- The landscape flavours (D66) still apply around this layout.

## Difficulties

| Medal | Threat |
|-------|--------|
| Bronze | Hearts sleep. The only pressure is feeling cramped |
| Silver | Hearts spread their Blight (faster with your smog) and send attackers at polluters. The Blight eats prepared ground first, then farmland, then grass, but can't cross withered ground |
| Gold | Silver, plus a wave every night |

## Sprig's tips (about 10, as in Level 1)

1. Crowded already: we need more land.
2. The Greenhouse grows nothing until you choose: pick Pip Seed.
3. Copper is across the creek: research Logistics II.
4. The furnace can smelt copper: pick it in its panel.
5. The Stone Crusher needs stone and iron ore, so try one belt...
6. ...a mixed belt jams; Long Suction lets a machine reach 2 belts.
7. Set a Greenhouse to Sprout Seed and feed it Minerals.
8. Withered ground: water it, fertilize it with Minerals, plant a Grass Seed.
9. Upgrades are crafted from the old building; build them on top.
10. Victory needs lots of seeds: more libraries.

## Build order (D70)

1. **Rules update, in Level 1 first** (then a playtest):
   - item selectors on the furnace and Greenhouse, starting on Nothing;
   - drill speed from ore coverage and richness (D69);
   - every Blight patch has a Heart; the new spreading and dying-back rules; withered ground (D68);
   - withered rims, and richness and withered ground growing with distance from the Core.
2. **Level 2's world:** the 80×80 map, the Core's pocket, the creek, copper across it, salt deposits.
3. **Level 2's content**, in stages like Level 1's.
