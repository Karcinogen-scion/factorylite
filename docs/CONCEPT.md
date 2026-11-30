# Concept: What Sprout & Sprocket Is About (DRAFT for discussion)

> Status: **draft, nothing decided.** This is the "north star" for the overhaul you asked for: the game's concept, what a cozy late-game solarpunk factory looks like, and what that tells us is missing. No game code changes until we agree. Decisions land in DECISIONS.md once made.

![The valley, late game](concept/vision_valley_late_labels.png)

| Same valley, at the start | Same valley, late game, at night |
|---|---|
| ![Early](concept/vision_valley_early.png) | ![Night](concept/vision_valley_night.png) |

![A ruin, before and after restoring it](concept/vision_restore.png)

*Concept art made with `tools/concept_art/vision.py` in the game's own pixel style. Everything new here (turbines, water wheel, horticulture towers, flower beds, beehives, solar canopy, the mill, the tram, helper drones) is a proposal, not a promise.*

---

## 1. The fantasy, in one line

**You are a little seed-drone, and the factory you build becomes the garden.**

Most factory games end with a planet paved over. Ours ends with the opposite: the factory is woven *into* the land, and the land gets greener *because* of it. The late-game picture is not "more machines". It's a valley where turbines turn on the hill, a water wheel hums by the river, vines climb the towers, bees work the flower beds, and lanterns come on at dusk.

## 2. Pillars (proposed additions to GDD §2)

The existing pillars stay (pocket, smooth drone, readable, dirty to clean, learn by running further, earn your automation). Four to add:

1. **Everything gives something back.** Clean buildings add to the world: shade, flowers, water, habitat. A tidy factory *looks* lovely, and players should want to make it lovely.
2. **Power comes from the world.** Wind on the hills, water in the rivers, sun by day. Each has a rhythm (day and night, gusts, the river's flow), so planning power is a calm puzzle, not a grind.
3. **Growing is building.** Plants aren't a side system. Seeds, crops, flowers and bees are real production chains that feed research and restoration.
4. **Restore, don't conquer.** Ruins from the old world are rebuilt, the Blight is healed back, and each restored place tells a bit of the story.

## 3. The arc: smoke → spark → garden

The pictures above are the same valley:

| Stage | What you see | What you do |
|---|---|---|
| **Smoke** (start of every level) | Withered ground, a ruin, smog drifting violet, the Blight on the horizon | Mine by hand, burner drills, a furnace, the first belts |
| **Spark** (mid) | Turbines go up, power poles, electric machines, the first ruin restored | Replace burners with clean tech, start feeding a Fabricator, grow seeds |
| **Garden** (late) | Turbines, towers, flower beds, bees, the restored mill, lanterns, the tram | Big research, restoring the last ruins, healing land, decorating for fun |

Each level replays this arc a little further (the "foot race" of D21). The campaign as a whole replays it once more: Level 1 is all smoke, the last level is all garden.

## 4. What the picture shows, and what we have

| In the art | What it does in play | Today |
|---|---|---|
| Wind turbines | Power anywhere; more on open ground, gusts vary it | ❌ missing |
| Water wheel | Steady power, only on a river (our water shader already knows which way rivers flow) | ❌ missing |
| Solar field, solar canopy over belts | Day-only power; the canopy shares a tile with a belt | ❌ missing |
| Batteries, power poles | Carry power through the night; connect it | ❌ missing |
| Horticulture towers | Vertical farms: lots of crops on a small footprint, need water and power | ❌ missing |
| Flower beds, wildflowers | Grown for fun (see §6.5) | ❌ missing |
| Beehives | Pollinate nearby plants (see §6.5) | ❌ missing |
| Restored Old Mill | A ruin rebuilt as a quest (see §6.3) | ❌ missing |
| Helper drones | Late-game carriers (like logistics bots) | ❌ missing |
| Solar tram | Long-distance transport (rail, D12) | ❌ missing |
| Lanterns, string lights, bench, trellis | Cozy decorations | 🟡 lamps only |
| Fabricators everywhere | The hub of intermediate products | 🟡 exists, rarely needed |
| Electric drills on rich ore | Clean mining | 🟡 burner and geared only |
| Greenhouse, Stone Crusher, belts, splitters | | ✅ have |

The big gaps are **power**, **horticulture**, **intermediate products**, **quests (ruins)** and **decoration**.

## 5. Introduction: tutorial and story, separated

### 5.1 Level 0, "Wake Up" (controls and one small factory)

A tiny map with no threats and no night, about 5–8 minutes. Sprig teaches one thing at a time, and **a ghost outline on the map shows exactly where to put things**. Each step waits until you've done it.

1. Fly with the D-pad. R2 toggles fast flight.
2. Hold A on iron rock to mine it by hand.
3. Open crafting (X), craft a Stone Furnace, place it. What the spout means, and which way it faces.
4. Load the furnace (Y), take plates.
5. Craft a Burner Drill and place it on ore, facing a tile where a belt will go.
6. **Painting belts:** hold A and fly. The belt follows you, **turns corners by itself** and **faces the way you're flying**.
7. Paint drill → furnace. Sprig explains that **machines suck items in at the back and spit them out the spout**, so the belt must arrive at the back.
8. Paint furnace → Core. The first plates arrive by themselves. The "earn your automation" moment.
9. Remove something (B), and the precision cursor (L2).

It ends with: "You know how to build now. Let's go wake the world." Level 1 unlocks. Level 0 can be replayed from the level select and skipped by anyone who's played before.

**Needs:** ghost placement markers, button icons in Sprig's text, a "show me again" option, and a tiny hand-made map (not generated).

### 5.2 The story starts in Level 1 (prologue)

Level 1 opens with a short scene of 3–5 still panels and text. The Archivist wakes Sprig, the valley is grey with smog, and far away the World Tree has gone dark. After that, story comes in small pieces, never as long text:
- **Restored ruins** each give a memory from the old world: who lived here, what went wrong.
- Short **Sprig and Archivist exchanges** at milestones.
- Each level's Victory reveals a little more about the Blight.

## 6. Systems that follow from the concept

### 6.1 Research, reworked (your idea)

- The **Seed Library goes; the Greenhouse stays** and still grows seeds.
- **Seeds + a material → a research item.** The Fabricator makes it; it's belted to the Core, and **the Core spends one per second** on the current research (180 items = 180 s, taken one at a time, stopping when they run out).
- This puts research at the end of a real supply chain, gives the Fabricator a job, and makes the Core the heart of the base.

**Names for the research item** (my suggestions):
- **Seed Pods** (seed + iron plate shell), my favourite. Tiers: Pip Pod, Sprout Pod, then later Bloom Pod and so on.
- **Seed Packets**.
- **Field Notes** ("studying" a seed).
- **Sample Jars** (seed + glass, later tiers).

**Each tier adds ingredients.** Pip Pod = Pip Seed + Iron Plate. Sprout Pod = Sprout Seed + Copper Wire + Gear. Later pods need intermediates from the next tier.

### 6.2 More intermediate ingredients (your latest idea)

Intermediates make the Fabricator the hub of the base, give ruins something to ask for, and turn short chains into a web. A proposed ladder:

| Level | New intermediates | Made from |
|---|---|---|
| 1 | **Stone Brick** (furnace), **Iron Rod** | stone; iron plate |
| 2 | **Gear**, **Copper Wire**, **Pipe Fitting**, Minerals, Salt | iron plate; copper plate; iron + copper |
| 3 (power) | **Glass**, **Circuit**, **Motor**, **Turbine Blade** | sand; wire + plate; gear + wire + rod; planks + glass |
| 4 (bio) | **Planks**, **Fiber/Rope**, **Compost**, **Honey/Wax**, **Dye** | trees; fiber plants; crop waste; beehives; flowers |
| 5+ | Solar Cell, Battery Cell, Bioplastic, … | glass + circuit; …; … |

**Fabricator-only recipes?** If the player can hand-craft intermediates and research items, they'll skip the Fabricator again (your playtest). I suggest kits stay hand-craftable, so the "every manual step stays possible" pillar holds, but **intermediates and research items are machine-only**, or very slow by hand.

### 6.3 Ruins and restoration (quests)

- Each level has **2–4 ruins** from the old world.
- **Restoring takes stages**, and each stage asks for a list of materials, mostly **intermediates**:
  1. **Clear:** cheap; stone and plates, by hand.
  2. **Rebuild:** intermediates; best fed by belt.
  3. **Improve:** optional, bigger, for a bigger reward.
- **Delivery:** a ruin accepts items like a Core, from belts or by Sprig dropping them off.
- **Rewards:** the restored building *works*, a perk, and a story memory. Ideas:

| Ruin | Restored, it… | Improved, it… |
|---|---|---|
| Old Mill | gives a little free power (its sails) | grinds Minerals |
| Pump House | joins a water network for free | waters crops around it |
| Signal Tower | shows ore and ruins on the map | reaches the next valley (a level's last quest?) |
| Old Greenhouse | grows seeds without care | grows Sprout Seeds too |
| Tram Station | a tram line to a far ore field | faster tram |
| Observatory | research goes faster | Sun-tier teaser |

**How big?** I'd aim for a Clear stage of about 2 minutes, a Rebuild stage of about 5–10 minutes of production, and an Improve stage of 10+ minutes. Bigger in later levels.

**Victory:** maybe it needs both the Victory research *and* one key ruin restored, so quests aren't optional fluff. Or ruins stay optional and give medals or stars.

### 6.4 Power (the "Spark" stage, Level 3 in the ladder)

- **Wind turbine:** works anywhere, more on open ground away from trees, and gusts make it vary. We already have a breeze for the trees, so it could drive both.
- **Water wheel:** must sit on a flowing river; steady output, and rivers become precious land.
- **Solar:** daytime only. The **solar canopy** stands over a belt line, so power and belts share space.
- **Batteries** fill by day and carry you through the night. **Poles** link it all automatically (GDD §12).
- **Weather (idea):** breezy days (more wind, trees sway harder), rainy days (crops water themselves, the river runs faster, solar dims). Gentle, and something to plan around.

### 6.5 Horticulture, flowers and bees

- **Horticulture towers:** vertical farms. Lots of crops on 2×2 tiles, needing water and power. This is the late-game answer to big flat farms.
- **Flowers, grown for fun:** many colours, planted with a Flower Seed tool or in flower beds. Purely cosmetic is fine. Or:
- **Bees (idea):** a beehive pollinates plants nearby. Crops grow faster near flowers and hives, and hives make Honey/Wax, an intermediate for later pods and cozy items. Flowers stay "for fun" but have a reason to sit next to the farm.
- **Dye from flowers (idea):** recolour belts, roofs and banners. Pure decoration, collected through play.

### 6.6 Coziness everywhere (ideas)

- **Living buildings:** clean buildings slowly grow moss, vines and flowers over time. Old factories look loved.
- **Decorations** cost a little and do nothing but please: lanterns, string lights, benches, trellis arches, paths, fences, banners.
- **Wildlife returns** to healed land: more butterflies and bees, fireflies at night, birds on the turbines.
- **Helper drones** in the late game carry items between chests and buildings, like little Sprigs. They're logistics bots, but adorable.

## 7. Questions for you

1. **The research item's name**: Seed Pods, Seed Packets, Field Notes, Sample Jars, or something else? And should it (and intermediates) be **machine-only**?
2. **Ruins:** visible from the start, or **found** by exploring? Required for Victory, or optional for extra rewards?
3. **Flowers:** purely for fun, or should bees give them a light job (pollination, honey)?
4. **Power:** still Level 3? And do you like weather (wind and rain days)?
5. **Level 0:** must it be played before Level 1 (skippable), or is it just offered?
6. Anything in the picture that **doesn't** fit your idea of the game, or anything missing from it?

Once these are settled, I'd update the GDD and level plan, then redo Levels 1 and 2 around the new research and ruins before building new tiers.
