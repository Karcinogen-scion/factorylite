# Level 2: "Copper Creek"

> Status: **draft for your review** (second pass, with your answers). Numbers are first guesses for tuning.

## Purpose

Level 1 taught the loop. Level 2 is about **growth**: the factory outgrows its patch of land, earns more land back from the Blight, and then scales up to research at volume.

**cramped → cross the creek → two-ingredient recipes → regrow grass on withered ground → room to grow → scale up → Victory**

Decided with you:
- **Research starts over:** Level 1's techs are researched again.
- **A creek** separates the Core from the copper. Crossing it needs **Underground Belts**. **Splitters** come in this level too.
- **The Fabricator crafts everything:** gears, Fertilizer, Grass Seeds and all kits. **The Stone Crusher** is the one new machine.
- **Sprout Seeds come from their own plant, which needs Fertilizer.** The first Sprout Seeds come from a Greenhouse fed with Fertilizer.
- **Item selectors.**
  - The **Greenhouse** gets one; it grows **nothing until you pick** what to grow.
  - The **Stone Furnace** gets one, so copper can be smelted by hand.
  - Both are a simple list to scroll through, like the old Fabricator picker.
- **Costs scale fast.** **Higher-tier buildings** and **stackable upgrades** come in.
- **A higher-tier kit is crafted from the tier below plus new materials.** For example, Fast Belt = 1 Conveyor kit + gears, so old buildings never pile up.
  - Everything is crafted first.
  - Building an upgrade on top of the old building sends the old kit back to the Core, ready to be crafted into the next upgrade.
- **Ore never runs out** (for now). **No par time.**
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
- **The Greenhouse grows nothing until you choose:** A on it opens its list, and you pick **Pip Seed**. Then you set up a Seed Library, research Cultivation again and start a small farm.
- **The pressure:** belts, furnaces, the farm and the libraries all compete for the same few tiles. Sprig remarks that it's getting crowded.

### Act 2: Across the creek (10–18 min)

- **Copper** lies across the creek.
- **Logistics II** research unlocks:
  - **Underground Belts**: like underground pipes, up to 5 tiles apart.
  - **Splitters**: one belt in, two out, taking turns.
- **The Stone Furnace's selector:** **Iron Plate** (the default) or **Copper Plate**. The furnace takes in only the ore for its chosen recipe. Y on the panel loads that ore from the Core, so copper can be smelted by hand before any belts cross the creek.
- **Gears:** the Fabricator makes 1 gear from 2 iron plates.
  - Every new Level 2 kit costs gears and copper.
  - From here, belt-fed Fabricators making kits are worth building.
- The land across the creek is also small. You now have two cramped pockets.

### Act 3: Fertilizer and Sprout Seeds (18–26 min)

- **Fertilizer** research. **The Fabricator makes Fertilizer from 1 stone + 1 Pip Seed:** the first recipe with two ingredients.
  - The obvious first try is one belt carrying both, which is clumsy: the mixed belt jams.
  - **Long Suction** research (D36) lets a machine pull from belts up to 2 tiles deep, so two belts can sit side by side behind it. That's the clean fix.
- **The first Sprout Seeds:** set the Greenhouse to **Sprout Seed**. It takes 1 Fertilizer per seed (load it by hand with Y, or belt it in) and grows them **slowly**: 1 every 40 s by day, half speed at night.
- **The Sprout plant:**
  - The **Fertilize** tool joins the tool bar. It puts 1 Fertilizer from the Core on a farmland tile.
  - A **Sprout Seed** planted on **wet, fertilized** farmland grows in 90 s and gives **3 Sprout Seeds**.
  - Harvesting uses up the fertilizer as well as the water.
  - Pip plants don't need fertilizer, as before.
- From here, research is paid in **Sprout Seeds**.
- **The squeeze is at its worst here:** Sprout farms need room you don't have.

### Act 4: Grass Seeds and the Stone Crusher: taking the land back (26–34 min)

- **Stone Crusher** research. A 2×2 machine that turns **1 stone + 1 iron ore** into **2 Minerals**. It's two ingredients again, so Long Suction pays off a second time.
- **Grass Seeds** (Fabricator): **1 Mineral + 1 Pip Seed**.
- **Regrowing withered ground:**
  1. **Prepare it.** A withered tile must be **watered and fertilized**.
     - **By hand:** the Water and Fertilize tools work on withered ground too.
     - **Automated:** the **Bloom Sprinkler** (the Irrigator's next tier) waters and fertilizes withered ground within 3 tiles. It takes water from a pipe and Fertilizer from a belt.
  2. **Plant a Grass Seed** on a prepared tile with the **Grass Seed** tool.
  3. **It spreads.** The grass creeps across **prepared** tiles within **4 tiles** of the seed (first guess; range 3–6 to tune), about one tile a second. Unprepared tiles stop it.
  4. **Only grass can be built on.** Withered and prepared tiles stay off limits until grass covers them.
- **What's under the withered ground:**
  - **rich ore** (big iron, copper and coal patches);
  - **lots of land**.
- Grass opens it up. This is the moment the map turns from cramped to open.

### Act 5: Scale up (34–50 min)

Bigger, faster lines on the new land:

- **Higher-tier buildings.** Each upgrade kit is crafted from the old kit plus new materials, then built on top of the old building, whose kit goes back to the Core:

| Upgrade | Kit (Fabricator) | Better at |
|---------|------------------|-----------|
| Geared Drill | 1 Burner Drill + 4 gears + 4 copper plate | Mines 2× as fast, same coal |
| Brick Furnace | 1 Stone Furnace + 8 stone + 4 copper plate | Smelts 2× as fast |
| Fast Belt | 1 Conveyor + 1 gear | 2× speed |
| Bloom Sprinkler | 1 Irrigator + 4 gears + 4 copper plate | Waters and fertilizes withered ground; range 3 |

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
| 1 | Pip | Level 1's tree again: Cultivation, Lamps, Hedges, Tune-up, Irrigation, Harvester, Thrower | 4–10 (as in Level 1) |
| 2 | Pip | Logistics II (Underground Belts, Splitters) · Copper and Gears · Fertilizer | 20 · 25 · 30 |
| 3 | Sprout | Long Suction · Stone Crusher · Regrowth (Grass Seeds, Bloom Sprinkler) | 30 · 40 · 50 |
| 4 | Sprout | Geared Drill · Brick Furnace · Fast Belt | 60 · 60 · 80 |
| ∞ | Sprout | The stackable upgrades | 20 → 120, doubling |
| Victory | Sprout | — | 300 |

## Item selectors (Greenhouse, Stone Furnace)

A on the machine opens its panel, which shows a short list (UP/DOWN to scroll, A to choose) above the usual status, input and progress lines:

| Machine | Choices | Default |
|---------|---------|---------|
| Greenhouse | Nothing · Pip Seed (sunlight only) · Sprout Seed (1 Fertilizer each) | Nothing |
| Stone Furnace | Iron Plate · Copper Plate | Iron Plate |

Switching recipes hands any loaded inputs back to the Core, as the Fabricator does.

## Map (generated, D23)

- **Size:** 80×80 (64×64 in Level 1).
- **The generator must guarantee:**
  - The Core is in a pocket of good land, about 12 tiles across, with withered ground around it.
  - **A creek** (3 tiles wide) runs past the pocket, 6–10 tiles from the Core.
  - **Copper** across the creek, in a second small pocket.
  - Small iron and coal patches in the Core's pocket.
  - **Rich patches** (2–3× bigger) under the withered ground.
  - A pond in the pocket.
  - **Active Blight** at the map edge, as in Level 1. It creeps in Silver.
- The landscape flavours (D66) still apply around this layout.

## Difficulties

| Medal | Threat |
|-------|--------|
| Bronze | Peaceful. Withered ground stays dormant |
| Silver | The edge Blight creeps. **Grass can wither again** if Blight reaches it; a Bloom Sprinkler keeps its area fertile, which holds the Blight back there |
| Gold | Silver, plus night waves. Regrowing land near a Blight Heart makes it angry sooner |

## Sprig's tips (about 10, as in Level 1)

1. Crowded already: we need more land.
2. The Greenhouse grows nothing until you choose: pick Pip Seed.
3. Copper is across the creek: research Logistics II.
4. The furnace can smelt copper: pick it in its panel.
5. Fertilizer has two ingredients, so try a belt...
6. ...a mixed belt jams; Long Suction lets a machine reach 2 belts.
7. Set a Greenhouse to Sprout Seed and feed it Fertilizer.
8. Withered ground: water it, fertilize it, plant a Grass Seed.
9. Upgrades are crafted from the old building; build them on top.
10. Victory needs lots of seeds: more libraries.

## Open questions

1. **Level 1's Greenhouse:** should it also start on "nothing", so the selector works the same in both levels? (Level 1's tips would then say to pick Pip Seed.)
2. **Minerals:** I've made them an ingredient of **Grass Seeds**, so the Stone Crusher has a job in regrowing the land. Does that fit, or did you see the Crusher doing something else?
3. **Fertilizer per tile:** preparing a withered tile takes 1 Fertilizer + 5 water. Is it gone once the grass grows, or does grass keep the tile fertile?
4. **Grass spread:** 4 tiles at about one tile a second, as a starting point?
