# Game Design Document

> **Sprout & Sprocket** (D60; the working title was *FactoryLite*). This is the game **as it is now**.
> Decision numbers like **(D32)** point to [DECISIONS.md](DECISIONS.md), the source of truth if anything here ever
> disagrees. Details: the overhaul in [CONCEPT.md](CONCEPT.md), the story in [STORY.md](STORY.md), farming in
> [AGRICULTURE.md](AGRICULTURE.md), music in [MUSIC.md](MUSIC.md), each level in [levels/](levels/).

![Gameplay on the RG Rotate at 3x](concept/mockup_rotate_3x.png)

---

## 1. Pitch

*A cozy solarpunk factory game built for your pocket.* You are **Sprig**, a little seed-drone, gliding over a world
eaten by **the Blight**. You mine, belt, smelt and craft. Machines **vacuum** what they need off your belts and spit
out what they make. Step by step a smoky start becomes a clean, flower-covered factory powered by water and wind,
ruins come back to life, and journal pages tell what happened here. In the end: **Awaken the World Tree**.

Factorio's logistics, Mindustry's smooth drone, drawn like a lost GBA cartridge, for a D-pad and the RG Rotate's
3.5" square screen. Under the cozy look, the story is mysterious and a little bleak ([STORY.md](STORY.md)).

## 2. Design pillars

1. **Built for the pocket.** D-pad, ABXY and shoulders. Instant pause, save and resume. Menus pause the game (D33).
2. **Smooth as a drone.** Free, gliding flight. Nothing ever blocks the drone (D7).
3. **Readable at 3.5 inches.** 16 px tiles, single-lane belts, clear icons, tidy particles.
4. **Dirty to clean.** Coal burners make smog that feeds the Blight; water, wind and electric machines replace them,
   and the land visibly heals (D16).
5. **Earn your automation (D64).** Do it by hand first, then build the machine that does it. Every manual step stays
   possible (hand-mining, hand-crafting, hand-loading), so a run can't soft-lock.
6. **Many ways to win.** Victory Points from research, ruins, beauty, healing, defending, exploring (D79).
7. **One set of rules.** Buildings, recipes and mechanics are the same in every level; only research, maps, story
   and targets belong to a level (D81).
8. **Shown, not told.** The story comes in pieces: found journal pages, the world, what the Archivist won't say (D103).

## 3. Setting & story

The full story is in [STORY.md](STORY.md). In short:
- **The world:** far in the future. People built an organism to eat the carbon out of the sky, hardened so poisoned
  fields couldn't kill it. It never stopped. Survivors call it **the Blight**.
- **You:** **Sprig**, a seed-drone from the **Tree of Life** project, woken in a **Seed Vault** (your Core). You love
  growing things, and think that's just who you are. It's the **Directive**, deep in you.
- **The Archivist:** the Vault's AI. Cold, calculating, not evil. It sends your **Victory Points** as reports to a
  coalition that may still be out there, and it doesn't tell you everything.
- **Journal pages:** restored places give scientists' and townspeople's pages, dated, with names unreadable.
- **Lost Sprig Drones** (from Level 2): on the Blight near Hearts, each with an experiment log. Enough logs let the
  Archivist work out how to use the Blight (D105).
- **Tone:** cozy to look at and listen to; mysterious and a little bleak underneath. Enemies are creepy-cute, never
  gory.

## 4. Game modes

### 4.1 Story Mode: a ladder of levels (D3, D21)
- **Level 0** is an optional, scripted tutorial (no story). **Levels 1 and 2** are built. More levels to design;
  Story Mode may be **shorter than 7 levels** (your note); the story is planned in three acts ([STORY.md](STORY.md)).
- **Every level starts from zero** with a little coal, and runs further than the last.
- **Winning:** earn **Victory Points**; **Bronze wins the level** (D79). Silver and Gold are higher scores. Level 1:
  5 / 8 / 11; Level 2: 6 / 10 / 14. The ways to earn them are in [CONCEPT.md](CONCEPT.md) §4.
- **Maps:** procedurally generated from a seed, with guarantees so every seed is winnable (D23).

### 4.2 Difficulty (D79)
| Difficulty | What happens |
|---|---|
| **Relaxed** | Hearts sleep. No spreading, no attacks. The Blight and withered ground only limit where you build |
| **Standard** (default) | Hearts spread their Blight (faster with your smog and in storms) and send Smoglings at night |
| **Wild** | Standard, with more and stronger Smoglings and faster Blight |

### 4.3 Freeplay (D77, D93)
A customizable map with every Level 1–2 system: world (size, landscape, ore, water, trees, withered ground, Blight,
ruins, weather), threats and start. Scored with Victory Points, no target. Still open: continents or an endless
world (O12).

## 5. Day, night and weather (D25, D90, D101)
- About **7 min day, 30 s dusk, 3 min night, 30 s dawn**. Level 1 starts late in the afternoon.
- **Night:** Lamps light up; Smoglings come on Standard and Wild. The music slows, simplifies and a choir comes in;
  **hand-mining and hand-crafting slow with it** (D101).
- **Weather** (not in the tutorial): clear, breezy, rain, storms. Wind drives Wind Turbines; rain waters farms and
  prepared withered ground; storms make the Blight grow twice as fast, with a 20 s warning.

## 6. The Blight & threats (D68, D86)
- **Living Blight** grows out of **Blight Hearts**, only through Blight still connected to its Heart. It spreads
  onto prepared ground first, then farmland, then grass. You can't build on it.
- **Withered ground:** what it leaves when it's fed and died back. Grey; nothing can be built or tilled; a firebreak.
  Regrow it with water, Minerals and Grass Seeds (Level 2).
- **Cut off from its Heart,** Blight dies back into withered ground.
- **Smog feeds the Hearts.** Coal burners make smog; grass, trees and Greenhouses absorb it.
- **Killing a Heart (D86, D104):** a restored Old Apothecary brews a **Remedy**; with the Remedy tool, A on a Heart
  kills it and turns its whole patch back into grassland. Each Heart killed is a Victory Point. Later in the story,
  the player learns it didn't have to die ([STORY.md](STORY.md)).
- **Smoglings:** the only creature for now. They come from Hearts at night and bite buildings.
- **Defense:** Bramble Hedges (walls), the Pebble Thrower (fires Stone or Iron Plates), and **Sprig's laser**: within
  3 tiles it locks onto the nearest creature, and **B** fires. Sprig can't be hurt (D30).
- **Failure (D47):** if the Core falls, retry the level or reload the last autosave.

## 7. Sprig, the drone
- **Flight:** free 8-way flight with a short glide; **R2** toggles fast flight. Flies over everything.
- **Precision (L2):** toggles a cursor the D-pad moves; the drone stops.
- **Build range:** 6 tiles by default (a setting changes it, or makes it the whole screen; D29).
- **Hand-mining:** hold **A** on ore or a boulder; ores pop on the music's beat (D67).
- **Repair:** hold **A** on a damaged building.
- Full controls: [PLAYTEST.md](PLAYTEST.md) and [CONTROLS_UX.md](CONTROLS_UX.md).

## 8. Building (D96, D98)
- **Craft** a building (player menu, X → Craft) from Core resources; it goes to the **Hotbar** (L1/R1 pick, A
  places, Y rotates, B removes; Select flips to the tool bar). Removing a building returns it to you.
- **Hand-crafting** takes one beat of the music per building (D75); runs of crafts play a little tune.
- Buildings can be any rectangle; a non-square one turns on its side when it faces east or west (D98).
- **Paint** belts, pipes, tilling and paths by holding A while flying.

## 9. Machines & logistics
- **Belts (D31):** single-lane Conveyor Belts and Fast Belts (Level 2), Junctions, Underground Belts, Splitters,
  Chests. Belts pointing into the Core deliver into it; the Core holds **100 of each item** (D112): a full Core backs the
  belt up and the machines rest without burning Coal. Building kits aren't capped; what you put back by hand may go over.
- **Vacuum machines (D46):** a machine **sucks** what it needs in at its **back** and **spits** its product out of its
  **front** (a gold spout), straight into the next machine if it wants it. Pipes connect at the sides.
- **Ingredients (D84):** at most 3; a machine's back is at least as wide as its ingredient count. **Long Suction**
  (research) lets a machine reach 1–2 belts deep behind it.
- **Fuel (D42):** coal burners draw Coal straight from the Core. **Power (D89)** travels only along Power Poles; electric
  machines use it instead of Coal, with no smog.
- **Ore (D69, D112):** each ore tile under a drill adds 25% of its base speed (iron, copper, salt 13.3 s an item; stone
  5.3 s; coal 2 s), times the tile's **richness**: 1.25 fresh, wearing down to 0.75 after 30 ± 7 items (more than 42
  tiles from the Core: 1.5 to 1.0), then staying there. Twinkling glints show how fresh it is. It never runs out.
- **Furnaces** take 6.7 s a plate (D112). Fuel is used **per item made**. Level 0 keeps the old, faster speeds.
- **Status at a glance:** badges for starved, blocked, no fuel, no power; idle machines stop their particles and fall
  silent in the music.

## 10. Items, research and Victory
- **Items** (24): ores and Coal, Stone and Stone Bricks, plates, Gears, Dirt, Minerals, Salt, seeds, flowers and dyes,
  Nature Samples, the Remedy.
- **The rule (D109):** research should wait on the player; the player shouldn't wait on research.
- **Research (D80):** **Nature Samples** made in a Fabricator and belted into the Core; the Core spends one a second
  on what's queued (X → Research). Each level's sample = its seed + a Stone Brick + its new intermediate (D83).
- **Victory Points** ([CONCEPT.md](CONCEPT.md) §4): Endless Research, ruins, Landmarks, a clean factory, holding the
  line, the Archivist's Requests, decorations, pollinators, a rare visitor, greening, Hearts killed, clean power.

## 11. Buildings

| Category | Buildings |
|---|---|
| Core | **Seed Vault** (3×3) |
| Extraction | Burner Drill, Geared Drill, Electric Drill (3×3), Water Pump |
| Processing | Stone Furnace, Brick Furnace, Stone Crusher (2×3), **Fabricator** (3×3) |
| Farming | Greenhouse (3×3), Harvester, Irrigator, Bloom Sprinkler, Pipe, Underground Pipe ([AGRICULTURE.md](AGRICULTURE.md)) |
| Logistics | Conveyor Belt, Fast Belt, Junction, Underground Belt, Splitter, Chest |
| Power | Power Pole, Wind Turbine, Battery (2×3); the restored Old Water Wheel |
| Defense | Bramble Hedge, Pebble Thrower |
| Decoration | Lamp, Flower Bed, Beehive, Fence, Stone Path, Bench, Statue, Fountain |
| Story | Ruins (3×3), Landmarks (4×4) |

## 12. Level generation (D23)
Seeded procedural maps with generator guarantees per level (ores and distances, water, Blight, ruins, withered
ground). The seed is shown on the level select and can be entered to replay a run.

## 13. Session design
- **Autosave** every 3 min, whenever a menu opens, and when the device suspends. **Continue** on the title screen.
- **Objectives panel:** one line, "Win the level", with points toward the next medal (D88).
- **Sprig's tips:** offered at the start of a run; the Directive teaches as you go (D95).
- **Story Journal** (pause menu): every scene and journal page found, pages in the order they were written.

## 14. Audio, accessibility, scope
- **Music:** chill, forward-moving 6/8, played note by note from recorded instruments; every building group is an
  instrument (D52, D99, D100). Sound effects land on the music's grid (D55). [MUSIC.md](MUSIC.md).
- **Accessibility:** remappable controls (Nintendo layout by default, D20), Blight marked by pattern as well as colour,
  an adjustable menu margin.
- **Not planned / later:** multiplayer (D48), rail until a level needs it (D12), blueprints (O5), inventory and hotbar
  management (parked), Linux CFW handhelds (D1).
