# Concept: The Overhaul

> Status: **built.** The overhaul agreed in D79 is in the game (D79–D98): Level 0, Level 1, Level 2 and Freeplay all play the new way. Since then: the music update (D99–D102, [MUSIC.md](MUSIC.md)) and the story (D103, [STORY.md](STORY.md)). This page describes the game **as it is now**; the decision behind each part is linked as (Dnn) in [DECISIONS.md](DECISIONS.md). Ideas from the original plan that weren't built are listed at the end. Numbers are first guesses to tune in playtesting.

![The valley, late game](concept/vision_valley_late_labels.png)

| Same valley, at the start | Same valley, late game, at night |
|---|---|
| ![Early](concept/vision_valley_early.png) | ![Night](concept/vision_valley_night.png) |

![A ruin, before and after restoring it](concept/vision_restore.png)

*Concept art from `tools/concept_art/vision.py`, in the game's own pixel style.*

---

## 1. The fantasy

**You are a little seed-drone, and the factory you build becomes the garden.** Most factory games end with a planet paved over. Ours ends with a valley that's greener *because* of the factory: turbines on the hill, a water wheel by the river, flower beds and beehives, lanterns at dusk.

**There's no single way to win.** Every level is won by collecting **Victory Points**, and there are many ways to earn them: research, restoring ruins and a Landmark, a clean factory, beauty, healing the land, defending, exploring. Players pick the routes they enjoy.

## 2. Pillars

The original pillars stay (built for the pocket, smooth as a drone, readable at 3.5", dirty to clean, learn by running further, earn your automation). Added:

1. **Many ways to win.** No route is required; each Victory Point source asks for a different kind of play.
2. **Everything gives something back.** Clean buildings, flowers, bees and paint make the factory lovely, and that earns points too.
3. **Power comes from the world.** Water and wind, with weather changing the wind.
4. **Growing is building.** Seeds, crops, flowers and bees are real production chains.
5. **Restore, don't conquer.** Ruins are rebuilt and each restored place tells a bit of the story. (Hearts are killed for now; the story turns that around later, D104.)
6. **One set of rules.** Buildings, recipes and mechanics are the same in every level and in Freeplay; only research, maps, story and Victory Point targets belong to a level (D81).

## 3. Game modes and difficulty

- **Story Mode:** the level ladder. **Level 0** is an optional tutorial at the start.
- **Freeplay:** the long-term heart of the game. A customizable map with every Level 1–2 system, scored with Victory Points (D93).
- **Difficulty** (D79): **Relaxed** (peaceful: Hearts sleep, no attacks), **Standard** (the default: creeping Blight and night waves), **Wild** (Standard with more and stronger Smoglings and faster Blight).
- **Medals are a Victory Point score**, not a difficulty.

## 4. Victory Points

- **Bronze wins the level** (level-complete card, then keep building); Silver and Gold are higher scores. Points are **never taken away**.
  - **Level 1:** Bronze 5, Silver 8, Gold 11.
  - **Level 2:** Bronze 6, Silver 10, Gold 14.
  - **Freeplay:** a score with no target and no medals (D93).
- The level select shows your best medal and score.
- **The Objectives panel** (top left, toggled in the pause menu) is one line: **Win the level** and your points toward the next medal (D88). The pause menu's **Victory Points** page lists every way to earn them, with progress.

### Ways to earn them

| Source | Points | How | Levels |
|---|---|---|---|
| **Endless Research** | 1 each | Once a level's tree is done, a repeatable node appears; each repeat costs 1.5× the last | 1, 2, Freeplay |
| **Ruins** | 1 each, +1 for all | Restore a ruin (§6) | 1, 2, Freeplay |
| **Landmark** | — | Restore the level's Landmark, all three stages (§7). **Required to win**, no points (D107) | 1, 2, Freeplay |
| **Clean Factory** | 2 | No smog for 5 minutes while 10 machines work | 1, 2, Freeplay |
| **Hold the Line** | 1 | 3 nights in a row without losing a building (not on Relaxed) | 1, 2, Freeplay |
| **Archivist's Requests** | 1 each | Belt what the Archivist asks for into the Core; the next one follows. Freeplay's never end, each a little bigger (D93) | 1, 2, Freeplay |
| **Decorations** | 1 | Reach the level's decoration value (Level 1: 20, Level 2: 25, Freeplay: 25); see §12 | 1, 2, Freeplay |
| **Pollinators** | 1 | 3 Beehives, each near a blooming Flower Bed and 8 farm tiles (D92) | 2, Freeplay (D111) |
| **A Rare Visitor** | 1 | Once decorations reach the target or 50 tiles are regrown, a golden butterfly appears out in the land. Find it (D92) | 1, 2, Freeplay |
| **Greening** | 1 per tier | Regrow 50, 150 and 300 tiles of withered ground | 2, Freeplay |
| **Kill Hearts** | 1 each | Kill a Blight Heart with a Remedy (§8, D104) | 2, Freeplay |
| **Clean Power** | 1 | Burn no Coal for 5 minutes while 6 electric machines work (D92) | 2, Freeplay |

## 5. Research: Nature Samples

- **Research is spent in the Core**, one Nature Sample per second, on whatever is queued (D80). The Seed Library is gone.
- **Nature Samples** are made **only in a Fabricator** and belted to the Core. Every sample follows one rule (D83):
  1. **the new need the level introduces** (its seed);
  2. **a Stone Brick**, the pot the plant goes in;
  3. **an intermediate the level introduces**, which is where most of the rising complexity comes from.

| Sample | Level | Made from |
|---|---|---|
| **Grassland Sample** | 1 | Pip Seed + Stone Brick + Dirt |
| **Riverbank Sample** | 2 | Sprout Seed + Stone Brick + Minerals |
| *Meadow, Woodland, Wetland, Orchard, Highland…* | later | that level's seed + Stone Brick + that level's intermediate |

- **Intermediates are Fabricator-only** (or made by a furnace or crusher). **Buildings stay hand-craftable**, so every manual step is still possible.
- **Crafting rule** (D84): at most 3 ingredients; a machine's back is at least as wide as its ingredient count, and there are several ways to feed a 3-ingredient recipe.

| Level | Intermediates |
|---|---|
| 1 | Stone Brick (furnace, from Stone), Dirt (Stone Crusher) |
| 2 | Gear (Fabricator), Minerals and Salt (Stone Crusher), Copper Plate (furnace) |

## 6. Ruins

- **One ruin is visible near the Core from the start**; the rest are hidden and found by flying near them. A ruin's arrow shows only within 14 tiles.
- **Stages:** Clear (cheap), Rebuild (intermediates; this restores it), Improve (optional, a bigger reward). Deliveries come by belt, from a machine's front, or from the Core (A on the ruin, then Y).
- **A restored ruin** works again, gives a bonus, gives a **journal page** from the old world (D103; kept in the Story Journal), and is worth a Victory Point. While ruined they look Blighted (D87).

| Ruin | Where | Restored | Improved |
|---|---|---|---|
| **Old Water Wheel** | Level 1 (visible), Level 2 | Makes 6 power; gives **4 Power Poles and an Electric Drill** (D89) | 12 power |
| **Old Greenhouse** | Level 1 | A Pip Seed into the Core every 3 s | every 1.5 s |
| **Old Observatory** | Levels 1 and 2 | The Core researches twice as fast | three times |
| **Old Pump House** | Level 2 on, drawn at random | Keeps farmland within 6 tiles watered | within 9 |
| **Old Apothecary** | Level 2 | **Brews Remedies** (§8) | twice as fast |
| **Old Fountain** | Level 2's own (4×4) | Water flows; counts 10 toward decorations | 20 |

**Which ruins a level has (D113):** every level has a **World Tree** (its Landmark) and its own ruins. Level 1: the
Water Wheel, the Old Greenhouse, the Old Observatory. Level 2: the Old Fountain, the Old Apothecary, and **one drawn
at random** from the ruins of levels you've beaten (and the Pump House). A ruin never comes from a later level than
the one you're in, and in a later level it costs 50% more a level (its gifts stay the same). Ruins are optional.

Freeplay places one or two of each (its RUINS option), with the Water Wheel visible.

## 7. Landmarks

Each level's big final project (D92): a 4×4 ruin with three stages, all needed. **Every level's Landmark is a World
Tree** (D113), and restoring it is **required to win**, with no points (D107). Its journal page moves the story on (D103).

| Landmark | Level | Stages |
|---|---|---|
| **World Tree Sapling** | every level (and Freeplay) | Clear (Stone); Replant (Dirt, Stone Bricks, Iron Plates); Awaken (Grassland Samples, Red and Blue Flowers). Glows at night. Costs 50% more each level after the first |

## 8. Killing a Heart: the Remedy (D86, D104)

- **Only a restored Old Apothecary makes Remedies** (D86): give it 10 Salt, 10 Minerals and 5 Riverbank Samples and it brews one every 40 s (20 s improved), into the Core.
- With the **Remedy tool**, press A on or next to a **Blight Heart**: its whole patch turns back into grassland (withered ground stays withered), and each Heart killed is a Victory Point.

## 9. Power and weather

- **Power only travels along Power Poles** (D89): a pole links to poles within 6 tiles and powers what's within 2 tiles of it.
- **Level 1:** restoring the Old Water Wheel gives 4 Power Poles and an Electric Drill, all the electricity Level 1 has.
- **Level 2 research:** Electricity (Power Poles, Electric Drill), then Wind Power (Wind Turbines, Batteries).
- **Electric machines** use power instead of Coal and make no smog. A network short of power runs its machines slower; Batteries store what's spare.
- **Weather** (D90), in every level but the tutorial: clear, breezy, rain and storms, a minute or few each.
  - **Wind** drives Wind Turbines and bends the trees.
  - **Rain** waters farms and withered ground you've started preparing.
  - **Storms** make the Blight grow twice as fast, with a 20-second warning.

## 10. Sprig, the Directive and the Archivist

The story is in [STORY.md](STORY.md) (D103).
- **Sprig** is a friendly AI who knows she's a robot. We play as her, so she speaks in the first person. She loves growing things, and thinks that's just who she is.
- **The Directive** is the robotic part of her: built-in know-how she calls on like a skill. Its portrait is a warning triangle. It teaches rules and controls and reads her scans; in the story, it's what quietly steers her.
- **The Archivist**, the Seed Vault's AI: cold, calculating, not evil. It sends your Victory Points as reports, and doesn't tell you everything.
- **Journal pages:** restored places give scientists' and townspeople's pages, dated, names unreadable, shown on paper. The story is shown through them, not told.
- How dialogue is written: [DIALOGUE_STYLE.md](DIALOGUE_STYLE.md). How to edit it: [EDITING_DIALOGUE.md](EDITING_DIALOGUE.md).
- **Story Journal** (pause menu): the level openings, then every page found, in the order it was written (D92, D103).

## 11. Level 0: the tutorial

- **Fully scripted, on a hand-made map, the same every time**, offered on the Story Mode level select (D80). No story, no threats, no night, no weather.
- **Lessons**, each triggered by what the player does:
  1. fly, then fast flight;
  2. mine Stone, craft and place a Stone Furnace into the Core;
  3. mine Iron Ore and smelt it;
  4. craft a Burner Drill and Conveyor Belts, and automate Iron Plates;
  5. remove a building, and precision building;
  6. three Greenhouses growing Pip Seeds;
  7. research **Victory** with 30 Pip Seeds, which ends the tutorial.
- **Ghost outlines** show where things go. Reactions catch mistakes (a furnace facing away, an empty furnace, running out of Coal).

## 12. Flowers, dye and decorations

- **Flower Bed** (1×1): grows Red, Yellow or Blue Flowers. The Fabricator turns a flower into 2 Dye of its colour (D91).
- **Paint tool:** Y picks the colour; painting a building costs 1 Dye.
- **Stone decorations:** Fence, Stone Path, Bench, Statue, Fountain. **Beehives** speed up crops near a blooming Flower Bed (D92).
- **Decoration value**, the same everywhere: Lamp, Flower Bed, Beehive and Bench 1; Statue 2; Fountain 3; Fence and Stone Path ¼. A painted building adds 1 (a painted belt, fence or path ¼).

## 13. Building sizes

Buildings can be any rectangle, and a non-square one turns on its side when it faces east or west (D98).

| Size | Buildings |
|---|---|
| 1×1 | Conveyor Belts, Power Poles, Lamps, Beehive, Flower Bed, Fence, Stone Path, Bench, Statue, Chest |
| 2×2 | Burner Drill, Stone Furnace, Pebble Thrower, Harvester, Wind Turbine (tall), Fountain |
| 3×3 | Fabricator, Greenhouse, Electric Drill, the Core, ruins |
| 2×3 | Stone Crusher, Battery |
| 4×4 | Landmarks |

## 14. Smaller agreed changes

- The Stone Furnace is made of Stone; Lamps light for free (D79).
- Campaign is now **Story Mode**; Sandbox is now **Freeplay**.
- One **Plant tool** (Y picks the seed) instead of three seed tools (D91).
- **No "Kit":** a crafted building is called by its name (D96).
- **Normal capitalization**, with things in the game capitalized: Conveyor Belt, Iron Ore (D94, D95).

## 15. From the original plan, not built

Kept as ideas for later levels:

- **Intermediates:** Iron Rod, Copper Wire (removed in D83), Pipe Fitting; later ones like Glass, Circuit, Motor, Planks, Rope, Honey, Wax, Compost.
- **Ruins:** Signal Tower (shows ore and ruins on the map), Tram Station (a tram to a far ore field).
- **Power:** solar (daytime only, so Batteries matter at night); rain making rivers faster.
- **Buildings:** the Electric Furnace (the Water Wheel gives an Electric Drill instead); a Horticulture Tower (4×4); a 2×3 Water Wheel that must touch a river.
