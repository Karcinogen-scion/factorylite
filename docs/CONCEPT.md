# Concept: The Overhaul (agreed direction, D79)

> Status: **the direction is agreed** (see D79 in DECISIONS.md). Numbers marked *(first guess)* get tuned in playtesting. Items under "Still open" at the end need your answer before they're built. Nothing here is in the game yet.

![The valley, late game](concept/vision_valley_late_labels.png)

| Same valley, at the start | Same valley, late game, at night |
|---|---|
| ![Early](concept/vision_valley_early.png) | ![Night](concept/vision_valley_night.png) |

![A ruin, before and after restoring it](concept/vision_restore.png)

*Concept art from `tools/concept_art/vision.py`, in the game's own pixel style.*

---

## 1. The fantasy

**You are a little seed-drone, and the factory you build becomes the garden.** Most factory games end with a planet paved over. Ours ends with a valley that's greener *because* of the factory: turbines on the hill, a water wheel by the river, vines on the towers, bees in the flower beds, lanterns at dusk.

**It's a sandbox. There's no single way to win.** Every level is won by collecting **Victory Points**, and there are many ways to earn them: research, restoring ruins, a clean factory, beauty, healing the Blight, defending, exploring. Players pick the routes they enjoy.

## 2. Pillars

The existing pillars stay (built for the pocket, smooth as a drone, readable at 3.5", dirty to clean, learn by running further, earn your automation). Added:

1. **Many ways to win.** No route is required; each Victory Point source asks for a different kind of play.
2. **Everything gives something back.** Clean buildings add flowers, shade, water and light. A tidy factory looks lovely.
3. **Power comes from the world.** Wind, water and sun, each with a rhythm (day and night, gusts, weather).
4. **Growing is building.** Seeds, crops, flowers and bees are real production chains.
5. **Restore, don't conquer.** Ruins are rebuilt, Hearts are cured, and each restored place tells a bit of the story.

## 3. Game modes and difficulty

- **Story Mode** (was Campaign): the level ladder, with Level 0 as an optional tutorial at the start.
- **Freeplay** (was Sandbox): the long-term heart of the game. It takes the same Victory Points, ruins and Hearts on a customizable map.
- **Difficulty is renamed and re-defaulted.** Playtesting showed today's Gold (Creeping + Night Waves) is the intended experience, so it becomes the default. Names *(first guess, see Still open)*:

| New name | Is today's | What happens |
|---|---|---|
| **Relaxed** | Bronze / Peaceful | Hearts sleep; no attacks |
| **Standard** (default) | Gold | Creeping, plus night waves that grow every night |
| **Wild** | (new) | Standard, harder: more and stronger Smoglings, faster Blight |

- **Medals are no longer tied to difficulty.** They are a **Victory Point score** (§4).

## 4. Victory Points

- Each level has a **target**. Reaching it **wins the level** (level-complete card, then keep building).
- Points are **never taken away** once earned.
- **Medals come from your score** on that level, which encourages playing on and restoring more. *(First guess, Level 1:)* Bronze 5, Silver 8, Gold 11. Level select shows your best score.
- No single source can reach Bronze alone, so the routes have to mix.

### Ways to earn them

| Source | Points | How *(first guess where marked)* |
|---|---|---|
| **Endless Research** | 1 each | After everything available is researched, a repeatable node appears. Each repeat costs about 1.5× the last |
| **Restore a ruin** | 1 each, +1 for all | See §6 |
| **Clean factory** | 2 | No smog for 5 minutes while at least 10 machines are working *(first guess)*. (A plain "zero smog" snapshot would reward an empty base) |
| **Decorations** | 1 | 20 decorations placed *(first guess)*; painted buildings count |
| **Cure a Heart** | 1 each | With a Remedy (§7). Its Blight turns to grassland; withered ground stays withered |
| **Greening** | 1 per tier | Regrow 50 / 150 / 300 withered tiles *(first guess)* |
| **Hold the Line** | 1 | Survive 3 nights in a row without losing a building (not on Relaxed) |
| **Archivist's Requests** | 1 each | Small delivery jobs ("send 40 Copper Wire"). The next one appears after each is done |
| **Clean Power** | 1 | Every powered machine runs on wind, water or sun |
| **Pollinators** | 1 | Beehives and flowers beside every farm |
| **A Rare Visitor** | 1 | Healed land attracts a rare creature (a golden butterfly, a deer). Find it |
| **Landmark** | 2 | Each level's special place (a World Tree sapling, an old fountain) restored as a big final project. It carries the story |

Which sources exist depends on the level: Level 1 won't have power, so no Clean Power there.

## 5. Research: Nature Samples

- The **Seed Library goes**. The **Greenhouse stays** and still grows seeds.
- **Seeds + intermediates → a Nature Sample**, made **only in a Fabricator**. Samples are belted to the Core, and **the Core spends one per second** on the current research. A tech costing 180 takes 180 s, taking one Sample at a time and pausing when they run out.
- Each Sample has a **themed name**, and its recipe follows one rule (D83):
  1. **the new need the level introduces** (its seed);
  2. **a Stone Brick**, the pot the plant goes in;
  3. **an intermediate the level introduces**, which is where most of the rising complexity comes from.

| Sample | Level | Made from |
|---|---|---|
| **Grassland Sample** | 1 | Pip Seed + Stone Brick + Dirt ✅ |
| **Riverbank Sample** | 2 | Sprout Seed + Stone Brick + Minerals ✅ |
| **Meadow, Woodland, Wetland, Orchard, Highland…** | later | that level's seed + Stone Brick + that level's intermediate |

- **Intermediates are Fabricator-only**, so the factory carries the research and the Fabricator earns its place. **Kits stay hand-craftable**, so every manual step is still possible.

### Intermediates *(first-guess ladder)*

| Level | New intermediates | From |
|---|---|---|
| 1 | Stone Brick, Iron Rod | stone (furnace); iron plate |
| 2 | Gear, Copper Wire, Pipe Fitting, Minerals, Salt | iron; copper; iron + copper; crusher |
| later | Glass, Circuit, Motor, Turbine Blade, Planks, Rope, Honey, Wax, Dye, Compost, … | |

## 6. Ruins

- **One ruin is visible near the Core from the start.** The first time you fly near it, the Directive explains it (§9) and mentions there may be more.
- **The others are hidden** around the map and are found by flying near them.
- **Restoring takes stages**, each asking for a list of materials, mostly **intermediates**. A ruin accepts deliveries like the Core, by belt or from Sprig.
  1. **Clear:** cheap.
  2. **Rebuild:** intermediates.
  3. **Improve:** optional, for a bigger reward.
- **A restored ruin** works again, gives a bonus, reveals a **story memory**, and is worth **1 Victory Point** (+1 for restoring every ruin on the map).
- **Arrows:** a ruin's arrow shows **only when Sprig is near it** (about 24 tiles *(first guess)*), so the screen stays clear. (The Core arrow stays as it is.)

| Ruin *(ideas)* | Restored | Improved |
|---|---|---|
| **Old Mill / Water Wheel House** (Level 1) | **Your first clean power** (§8) | more power |
| Pump House | joins a water network | waters crops nearby |
| Signal Tower | shows ore and ruins on the map | |
| Old Greenhouse | grows seeds by itself | grows Sprout Seeds too |
| Tram Station | a tram to a far ore field | faster tram |
| Observatory | faster research | |
| **Apothecary** | **makes Remedies** (§7) | makes them faster |

## 7. Curing a Heart: the Remedy

- **A Remedy can only be made in a special restored ruin** (the Apothecary, or another name).
- It needs **a lot of intermediates**, so the player has to design a way to get them to that ruin, wherever it is on the map.
- **Sprig carries** the Remedy to a Heart. The Heart is cured with a big bloom: its Blight turns to grassland, withered ground stays, and you earn **1 Victory Point**.

## 8. Power, and weather

- **Level 1:** restoring the Old Mill / Water Wheel House gives the **first clean power**. A first electric machine (an Electric Furnace) runs on it without smoke.
- **Level 2:** wind turbines, poles and batteries become research. Going smoke-free becomes a real route to points (Clean factory, Clean Power).
- **Power has rhythms.** Wind gusts (the same breeze that sways the trees), water is steady but only on rivers, and solar works by day only.
- **Weather:**
  - **Breezy days:** more wind power, and the trees sway harder.
  - **Rainy days:** crops water themselves, the river runs faster, solar dims.

## 9. Sprig and the Directive

Sprig keeps her bubbly personality, but a **pre-programmed Directive** sometimes overrides her for a moment to explain something. Her portrait changes to a **warning triangle with an exclamation mark** while it speaks. Example, the first time you fly near a ruin:

> **Sprig:** Huh? What's this thing? It looks like an old building.
> **Directive ⚠:** This is a ruin. Restore these to gain a bonus, uncover the past, and gain a Victory Point.
> **Sprig:** Well, that answers that.

The Directive teaches rules and mechanics; Sprig reacts, jokes and wonders.

## 10. Level 0: the tutorial

- **Fully scripted, on a hand-made map; it plays out the same way every time.** It's offered on the Story Mode level select; experienced players can skip straight to Level 1.
- **Menus are taught by dialogue** (opening crafting, the hotbar). **Everything else is triggered by what the player does.** For example, after smelting the first iron plate by hand:
  > **Sprig:** That sure was tedious. Maybe I can use the drill and conveyor belts to automate it.
- **The lessons, in order:**
  1. Fly; fast flight.
  2. Mine by hand.
  3. Craft and place a furnace (its spout and facing).
  4. Load it; take plates.
  5. A Burner Drill on ore.
  6. **Painting belts:** hold A and fly; they turn corners and face the way you fly.
  7. Drill → belt → furnace. **Machines take items in at the back and spit them out the spout.**
  8. Furnace → Core.
  9. Removing things; precision mode.
- **Ghost outlines** on the map show where to put things during the lessons.
- **The story** stays out of Level 0. It starts in Level 1 with a short opening scene; after that it comes from restored ruins, the Landmark and short Sprig/Archivist moments.

## 11. Goals panel: back

The **Goals panel returns in the top left, toggled on and off like before**. Playtesters forgot what they were doing. It shows the current goal and the **Victory Points tally** (see Still open).

## 12. Flowers and dye

- **Flowers** grow for fun.
- **Their light job:** the Fabricator turns them into **Dye**, and a **Paint tool** recolours buildings and belts.
- **Pollinators** and the **Decorations** points (painted buildings count) give them a reason to be there.

## 13. Buildings: more sizes

Everything is 1×1 or 2×2 today (the Core is 3×3), which feels samey. Proposed:

| Size | Buildings *(first guess)* |
|---|---|
| 1×1 | belts, poles, lamps, beehive, wind turbine (tall), flower bed |
| 2×2 | Burner Drill, Stone Furnace, Pebble Thrower |
| **3×3** | **Fabricator** (the hub should feel big), **Greenhouse**, Electric Drill, Apothecary |
| **2×3 / 3×2** | Stone Crusher, Water Wheel (must touch a river), Battery bank |
| **4×4** | Horticulture Tower base, Landmarks |

Non-square buildings need **rotation support in the engine** (agreed, worth it).

## 14. Smaller agreed changes

- **Stone Furnace is made of stone again.**
- **Lamps give light for free** (no coal, no smog). Their kit costs a little more to compensate (*first guess:* 4 iron plates + 2 stone, was 3 iron plates). Burning all the coal and causing a blackout isn't the play we want.
- **Renames:** Campaign → **Story Mode**, Sandbox → **Freeplay**.

## 15. Suggested build order (once you say go)

1. **Quick wins (small and independent):**
   - the Goals panel back;
   - lamps free;
   - the Stone Furnace from stone;
   - renaming the modes and difficulties, with the new default.
2. **Foundations:**
   - non-square buildings;
   - Victory Points and point-based medals;
   - the Directive in dialogue;
   - ruin arrows that show only nearby.
3. **Research rework:**
   - Nature Samples, intermediates and research at the Core;
   - the Seed Library removed.
4. **Ruins:**
   - delivery, stages, memories and rewards;
   - the Level 1 power ruin and the Electric Furnace.
5. **Rebuild Levels 1 and 2** around all of this, and **Freeplay** with Victory Points.
6. **Level 0**, scripted, once the systems it teaches are final.
7. **Then:** Hearts and Remedies, power and weather, flowers and dye, decorations, and the other Victory Point sources.

## Still open

1. **Difficulty names:** Relaxed / Standard / Wild, or your own? Is a harder "Wild" wanted, or just two settings?
2. **Medal scores:** is Bronze 5 / Silver 8 / Gold 11 the right feel for Level 1, and should the level be won at Bronze?
3. **Goals panel:** with many ways to win, what should it list? A suggested next step plus the points tally? Or the points sources with ticks?
4. **Remedy ruin's name:** Apothecary, Herbalist's Hut, Old Infirmary?
5. **Freeplay:** the same Victory Point target per map size, or no target at all?
