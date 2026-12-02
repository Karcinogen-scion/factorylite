# Agriculture

Seeds **grow** (D63). **Minerals** (iron, stone, coal) build things; **seeds and crops** feed research, decorations
and defense. Numbers are in `src/sim/farm.lua`, `src/sim/water.lua`, `src/sim/regrow.lua` and `data/recipes.lua`.

## The loop

1. A **Greenhouse** (3×3; 6 Iron Plates + 4 Stone) set to **Pip Seed** grows one every **4 s** by day, every 8 s at
   night, out of its spout (D70: it starts on Nothing until you pick; D111).
2. Research **Cultivation** (**Level 2**, D111: Level 1 has Greenhouses but no farms). It unlocks the tool bar (Select flips to it) and water: the **Water Pump** and
   **Pipes**.
3. **Till** grass into farmland, **water** it, **plant** Pip Seeds. A Pip plant ripens in **20 s** and gives **3 seeds**.
   A on a ripe plant harvests it (hold A and fly for a row).
4. Seeds go into **Grassland Samples** (with Dirt and a Stone Brick, in a Fabricator) for research, into **Flower
   Beds** and **Beehives**, and into **Bramble Hedges**.
5. **Irrigation** (Irrigator, Underground Pipe) and the **Harvester** automate the farm.

**Farm or Greenhouse? (D111)** A Greenhouse is quick to set up: a seed every 4 s. A farm is more work (water, a
Harvester, and for Sprouts Minerals) and makes far more: a 2×4 farm with a Harvester gives about **48 Pip Seeds or
32 Sprout Seeds a minute** (each plant gives 3, one is replanted), against a Greenhouse's 15.

## Tools (the tool bar)
Till · Water · **Plant** (Y picks the seed, D91) · Fertilize (Level 2) · Salt (Level 2) · Paint (D91) · Remedy (D86).
Tools unlock with their research. B on farmland un-tills it.

## Farm buildings

| Building | Size | Cost | Does |
|---|---|---|---|
| Greenhouse | 3×3 | 6 Iron Plate + 4 Stone | Grows a Pip Seed every 4 s; in Level 2 also Sprout Seeds (4 s, from Minerals) and Grass Seeds (15 s, from Pip Seeds) |
| Water Pump | 1×1 | 4 Iron Plate | On a shore: 20 water a second into its pipes |
| Pipe | 1×1 | 1 Iron Plate | Each network is one shared pool |
| Underground Pipe | 1×1 | 3 Iron Plate | Pairs with another up to 5 tiles away |
| Irrigator | 1×1 | 4 Iron Plate + 2 Stone | Waters farmland within 2 tiles |
| Harvester | 2×2 | 8 Iron Plate | Picks ripe plants within 2 tiles, replants one seed, spits the rest out of its spout |
| Bloom Sprinkler | 1×1 | Irrigator + 4 Copper Plate + 4 Gear | Level 2: waters and fertilizes within 3 tiles |
| Flower Bed | 1×1 | 1 Pip Seed + 4 Stone | Grows Red, Yellow or Blue Flowers (D91) |
| Beehive | 1×1 | 2 Iron Plate + 3 Pip Seed | Level 2: near a blooming Flower Bed, crops nearby grow faster (D92) |

## Level 2: Sprouts and regrowth (D70, D74)
- **Sprout Seeds** grow only in **wet, fertilized** soil (Fertilize tool or a Bloom Sprinkler; 1 Mineral a tile); a
  Sprout ripens in 30 s and gives 3.
- **Regrowth:** withered ground comes back with water, Minerals and **Grass Seeds**; grass spreads from a seed up to 4
  tiles, one tile a second. Rain helps (D90).
- **Salt** withers living Blight into withered ground (a firebreak).

## The Blight and farms
- On Standard and Wild, creeping Blight can spread under buildings (not Bramble Hedges); a building on Blight slowly
  loses health. Blight reaching farmland withers the crop.
- Smoglings walking over a ripe plant eat it. Nothing changes on Relaxed.

## Ambience: bugs
Butterflies and beetles wander; bees stay near flowers and crops; fireflies come out at night and give a little
light. A new one appears every 8–30 s, up to 8 at a time, never near the Blight. A golden butterfly is the rare
visitor (D92).
