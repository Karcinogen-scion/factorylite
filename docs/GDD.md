# Game Design Document

> **Sprout & Sprocket** (D60; the working title was *FactoryLite*).
> Decision numbers like **(D32)** point to [DECISIONS.md](DECISIONS.md), which is the source of truth if anything here ever disagrees. **(P#)** marks a proposal still awaiting your OK.

![Gameplay on the RG Rotate at 3x](concept/mockup_rotate_3x.png)

---

## 1. Pitch

*A cozy solarpunk factory game built for your pocket.* You pilot **Sprig**, a little seed-drone, gliding over a world choked by **the Blight**. You mine, belt, smelt and craft. Machines **vacuum** what they need off your belts and spit out what they make. Step by step you turn a smoky start into a clean, flower-covered factory, research your way to **Victory**, and in the end **Awaken The World Tree**.

Factorio's logistics depth, Mindustry's smooth drone, drawn like a lost GBA cartridge. Made for a D-pad and the RG Rotate's 3.5" square screen.

## 2. Design pillars

1. **Built for the pocket.** Everything works with a D-pad, ABXY and shoulders. Instant pause, save and resume. Menus pause the game (D33).
2. **Smooth as a drone.** Free, gliding flight is non-negotiable. Nothing ever blocks the drone (D7).
3. **Readable at 3.5 inches.** 16px tiles, single-lane belts, shape-coded items, strong but tidy particles. Clarity beats detail.
4. **Dirty to clean.** Early tech burns coal and makes smog that feeds the Blight. Research replaces it with clean tech, and the land around you visibly heals (D16).
5. **Learn by running further.** Every campaign level starts from zero and runs a little further than the last (D21). Practice makes the opening fast and satisfying.
6. **Earn your automation (D64).** The joy of an automation game is *overcoming manual labour*: doing something tediously by hand, then building the machine that does it for you. So we never hand that relief out for free.
   - Levels start with **nothing but a little coal**. The first ore is mined by hand, the first kits are hand-crafted, and the first furnace is loaded by hand.
   - **When designing a feature, ask:** "What's the manual version the player does first, and what does automating it feel like?"
     - Seeds: the Greenhouse, then hand-planting and harvesting, then irrigators and Harvesters.
     - Water: watering by hand, then irrigators.
   - Avoid starting gifts, free resources and unlocks that skip the manual step.
   - **Every manual step must always be possible.** Hand-mining ore, coal and stone, hand-crafting kits and hand-loading machines must never be removed. That is what keeps a run from soft-locking.

## 3. Setting & tone

- **The world:** a garden planet whose old industry ran on smog until the smog came alive as **the Blight**, a slow tide of violet rust, spore-fungus and haze. Old ruins are full of scrap.
- **You:** **Sprig**, a seed-drone woken by the **Seed Vault** (your Core) and its gentle, slightly fussy AI, *the Archivist* (how much story: O4).
- **The World Trees:** ancient trees that once kept the world green, now withered by the Blight. Healing one is the campaign finale. Healing one on every continent is Sandbox's long-term goal (D17).
- **Tone:** warm, hopeful, a little silly. Machines have moss tufts and gold trim. Healed land bursts into flowers. Enemies are creepy-cute, never gory.

## 4. Game modes

### 4.1 Campaign: a ladder of levels (D3, D21)

- **7 levels for now** (D41). The count follows the progression.
- **Every level starts from zero**, like a foot race: Level 1 runs mile 0→1, Level 2 runs mile 0→2. Each level unlocks more of the tech tree, has a bigger goal, and runs longer. Level 1 is about 15 minutes. Later levels can be long, as long as pause/save/resume stays instant (D24).
- **Win condition:** research the level's **Victory** tech (D37). On the final level the same slot is ominously named **"Awaken The World Tree"**.
- **Research cap:** each level limits how far up the tree you can go (D22). Techs beyond the cap show as locked "LV N" teasers (`concept/mockup_research.png`).
- **Maps:** procedurally generated. **Each new playthrough of a level rolls a new random seed**, used for that run's difficulty. You can enter a seed to replay or share a run. The generator **guarantees** each level is winnable (D23, §14).
- **Starting kit:** each level starts with **machine kits**, not resources (D43).

### 4.2 Difficulties = medals (D2, D28)

Every level has three difficulties, each with its own medal:

| Medal | Threat | What happens |
|-------|--------|--------------|
| 🥉 **Bronze** | **Peaceful** | The Blight is static scenery you can't build on until healed. No attacks. |
| 🥈 **Silver** | **Creeping** | Your smog makes the Blight creep toward your factory and spawn attackers (§6). |
| 🥇 **Gold** | **Creeping + Night Waves** | Creeping, **plus waves every night**, stronger each night you survive. |

- **Bronze on Level N unlocks Level N+1.** The whole game can be beaten on Bronze. Silver and Gold are optional challenges.
- **Gold also awards Silver and Bronze.**
- Level select shows your best medal per level (`concept/mockup_level_select.png`).

### 4.3 Sandbox (D3, D17)

- No objectives except one **very late, optional goal**: heal the **World Tree on every continent**. Each continent imposes its own unique limitation (to design later, O12).
- You pick the threat setting (Peaceful / Creeping / Creeping + Night Waves, or custom sliders).
- **Built (D77):** a setup screen picks the world (size, landscape, ore, water, trees, withered ground, Blight patches), threats (preset plus Blight spread, enemy count, enemy strength, day length) and the start (research it or all unlocked; normal, generous or infinite resources). The map is an open map with every ore. No goal yet.

## 5. Day & night (D25)

- A day/night cycle runs in **every difficulty**: about **7 min day, 30 s dusk, 3 min night, 30 s dawn** (11 min total; tune in playtesting).
- **Solar** sleeps at night; batteries carry. Lights, glowing machines and fireflies make nights pretty (`concept/mockup_night.png`).
- **In Gold, nights bring waves.**
- **Level 1 starts in late afternoon** and lasts at least one full cycle, so everyone sees the night and gets a gentle preview of Silver and Gold.

## 6. The Blight & threats (D2, D13, D16)

**Smog.** Burner machines (coal) emit smog. It drifts over a coarse grid and is absorbed by grass, trees, greenhouses and bio-filters.

**What the Blight is (D68).** Smog that came alive, and it's **hungry for the minerals in the soil**. It grows out of **Blight Hearts** like roots and feeds on living ground. Where it has fed and died back, it leaves **withered ground**: grey, drained land with nothing left for it.

**Living Blight.** Violet soil with magenta cracks. You can't build on it (except walls and turrets at its edge). It withers trees and darkens water.
- **It only grows outward from a Heart**, through Blight still connected to that Heart.
- **What it spreads onto**, easiest first:
  1. **prepared ground**: watered and fertilized with nothing growing on it (all food, no competition);
  2. farmland;
  3. grass.

  Spreading onto a tile turns it into living Blight.
- **It never spreads onto withered ground.** That ground is already eaten.
- **Blight cut off from its Heart dies back** into withered ground, one tile a second.
- **Smog feeds the Hearts:** it makes them spread faster and angrier.

**Withered ground.** What the Blight leaves behind. Grey and still. Nothing can be built on it or tilled. It's also a **firebreak**: the Blight can't cross it. You bring it back with water, Minerals and Grass Seeds; once regrown it's ordinary grass again (Level 2, [LEVEL_02.md](levels/LEVEL_02.md)). There's more of it the farther you go from the Core.

**By difficulty:**
- **Peaceful (Bronze):** Hearts sleep. Nothing spreads or attacks; the Blight and the withered ground only limit where you can build.
- **Creeping (Silver):** Hearts spread their Blight, faster with your smog, and send attackers at polluters.
- **Night Waves (Gold):** Silver, plus a wave from the Hearts every night.

**Healing (later levels):** Purifier Spires (lifewater) cleanse living Blight, and destroying a Blight Heart cuts off its zone, which then dies back into withered ground. A way to kill Blight that has crept close to your base is still to be designed (it can't feed the Blight, so not the Bloom Sprinkler).

**Night Waves (Gold).** Each night, Blight Hearts send a wave. Waves grow with each night survived. Red edge arrows point to off-screen threats.

**Creatures:**

| Unit | Role |
|------|------|
| Smogling | Fast fodder |
| Rustbeetle | Armoured; goes for walls and turrets |
| Sporefly | Flies over walls; goes for power poles |
| Creeper Vine | Stationary; slowly strangles buildings |
| Blight Hulk | Boss |
| **Blight Heart** | Stationary spawner; destroy it to cleanse its zone |

**Defense:** Bramble Hedges (walls), Pebble Thrower (belt-fed ammo), Sap Sprayer, Sun Lens, Seed Mortar, a repair node. Plus the **drone's laser** for stragglers (§7).

**Idea parked (I1/I2):** the player eventually uses **Blight-derived technology**, and the music shifts to a minor key near the Creeping Blight or Blight-tech buildings. To be designed later.

**Failure (D47):** if the Core falls, the level is lost, and you choose **retry from the start** or **reload the last autosave**.

## 7. The drone: Sprig (D6–D8, D29, D30)

- **Flight:** free 8-way flight on the D-pad with quick acceleration and a short glide. It flies over everything. Hold **B** to boost. Full numbers are in [CONTROLS_UX.md](CONTROLS_UX.md).
- **Soft snap:** when you stop, the drone settles over the nearest tile, so building is precise without the flight feeling grid-locked.
- **Precision cursor (hold L2):** the drone stops, and the D-pad moves a cursor within build range.
- **Build range:** a **6-tile circle** around the drone by default. A setting changes the radius or switches it to "entire screen" (D29).
- **Laser (D30):** the drone **can't be hurt**. When a Blight enemy is within **3 tiles**, it **auto-locks the nearest one** (red brackets), and **R2 fires** instead of deconstructing (hold to keep firing). Shots are unlimited, but it's weak: enough for a handful of stragglers, not a wave. **Holding L2 breaks the lock**; R2 then acts on whatever is under the cursor.
- **Hand-mining:** hold **A** over ore to mine slowly into the Core. It's the early-game helper and the soft-lock backstop.
- **Repair** (hold A on a damaged building): from the original proposal, kept unless you say otherwise.

## 8. Building: kits (D32, D43, D44)

- **Every building is a kit.** Placing a building **always consumes a kit** stored in the Core. **Resources are never spent at placement**, so materials you're saving are safe.
- **Kits are made by:**
  - **Machines:** e.g. a Fabricator set to "Conveyor kit". This is how you mass-produce common buildings.
  - **Hand-crafting at the Core:** queue kits from the build menu. **1 second per kit**, paid from Core resources only when you order it.
- **Deconstructing returns the kit** to the Core. Nothing is ever lost.
- **Levels start with machine kits**, not raw resources, so you can't soft-lock by spending badly. Hand-mining backs it up.
- The build menu and hotbar show **kit counts**. A building with no kits is greyed out, with a one-press "craft" option.
- Placement feedback: the ghost is teal when valid, red when not, with a plain reason ("NO KIT", "BLIGHTED", "OUT OF RANGE").

## 9. Machines & logistics

### 9.1 Belts (D31)
- **Single-lane** belts, in 3 tiers with rail colour grey, teal and gold (≈6 / 12 / 20 items/s, to tune).
- Paint belts by **holding A while flying**. They face your flight direction and corners form automatically.
- Junctions (crossings), bridges (hop 4 tiles), splitters, sorters, overflow gates, chests.
- **Belts pointing into the Core deliver straight into it.** The Core accepts anything.

### 9.2 Vacuum machines (D46)
- Machines **suck** the items they need off belts and **spit** their products out, with **strong white suction particles** (D35, `concept/vacuum_particles.gif`).
- **One direction through every machine (for now):**
  - **Back:** the only side that sucks items in (from belts behind it; how deep depends on Reach, §9.3).
  - **Front:** a visible gold **spout**, the only side items come out. If the front tile is a machine that wants the item, it spits straight into it, so machines can chain directly. Otherwise it goes onto the belt in front.
  - **Sides:** **fluids only** (pipes connect here).
- **Y rotates** a machine, which turns its back, front and sides together. When placed next to a belt, a machine auto-faces with its back to the belt.
- A row of machines can share one belt behind them. The last machine in the row gets fed less, which is Factorio's classic balancing puzzle.
- Machines only pull what their recipe needs, with a small buffer (about 2 crafts' worth).
- We can rework the side rules later if layouts need it.

### 9.3 Suction reach (D36)
- **Short suction (default):** only the belt directly behind the machine.
- **Long Suction** (research): each machine gets a **Reach** setting, 1 or 2 belts deep behind it (default 1), so two ingredient belts can run side by side behind a machine row (`concept/two_input_options.png`). It's set in the machine's panel, copied by the pipette, and shown as 1–3 bars on the intake grille.
- **Reach 3** is a late-game research.
- Recipes use **at most 2 belt ingredients** until Reach 3. Any extra ingredient arrives as a fluid by pipe, through the machine's sides.

### 9.4 Fuel (D42)
- For now, in every level, **burner machines draw coal straight from the Core**. No fuel belts. You still have to mine coal into the Core, and burners still smoke.
- An empty Core stops all burners and shows a "no fuel" badge. Electricity takes over from burners in a later level.

### 9.4b Ore quality (D69)

- A drill mines at a speed set by **the ore under it**. Each of a 2×2 drill's 4 tiles counts: 4 ore tiles = 100%, 3 = 75%, 2 = 50%, 1 = 25%.
- **Richer ore counts for more**, and richness grows with **distance from the Core**:
  - near the Core: plain ore, each tile ×1;
  - farther out: rich ore, each tile ×1.5;
  - far away: very rich ore, each tile ×2.

  A drill fully on very rich ore runs at 200%.
- **Ore never runs out.** Growing faster means reaching richer ore, which is farther away, more often behind withered ground, and closer to the Blight. Faster, higher-tier drills make the most of it.

### 9.5 Status at a glance
Machines show small badges: starved (missing input icon), blocked (output full), no fuel, no power. The suction particles stop when a machine is idle, so you can see at a glance whether something is working.

## 10. Items & recipes (first pass)

| Tier | Theme | Key items | Science Seed |
|------|-------|-----------|--------------|
| **0 – Smoke** | Burners & coal (dirty) | iron ore, coal, stone, iron plate, copper ore, copper plate, gear | **Pip Seed** (brown): iron plate only (D40) · **Sprout Seed** (green): copper plate + gear |
| **1 – Spark** | Electricity | sand, glass, wire, circuit, motor, pipe | **Gear Seed** (gold) |
| **2 – Green** | Bio-industry | water, biomass, fertilizer, bio-oil, bioplastic, battery cell, **lifewater** | **Bloom Seed** (pink) |
| **3 – Sun** | Advanced | sunstone, scrap, sun lens, alloy, advanced circuit | **Sun Seed** (white-gold) |
| **4 – Heart** | World Tree | blight spore, heartwood, seed core, bloom matrix, nectar | **Heart Seed** |

- **Seeds are seed-shaped icons, one colour per tier** (`concept/mockup_research.png`).
- Fluids: water, bio-oil, lifewater, nectar.
- Rates and recipe times are balanced level by level during playtesting.

## 11. Buildings (first pass)

| Category | Buildings |
|----------|-----------|
| Core | **Seed Vault** (3×3): storage, kit store, hand-crafting queue, fuel source, item sink |
| Extraction | Burner Drill (dirty), Drill (power), Sun Drill (3×3), Pump (on water), Salvager |
| Processing | Stone Furnace (dirty), Electric Kiln, **Fabricator** (crafts parts, Seeds and kits), Greenhouse (3×3, absorbs smog), Press, Refinery |
| Research | **Seed Library**: consumes Seeds (D39) |
| Logistics | Conveyor T1–T3, Junction, Bridge, Splitter, Sorter, Overflow Gate, Chest |
| Power | Burner Generator (dirty), Water Wheel, Wind Turbine, Solar Panel, Battery, Sun Reactor, Power Pole (auto-links) |
| Fluids | Pipe, Underground Pipe, Tank, Valve |
| Defense | Bramble Hedge, Pebble Thrower, Sap Sprayer, Sun Lens, Seed Mortar, Gardener Node (repair) |
| Healing | Bloom Sprinkler, Purifier Spire, Bio-filter |
| Finale | **World Tree** (7×7) |
| Later | **Rail** (D12): designed when a mid-to-late level needs it |

## 12. Power & fluids

- **Power:** poles auto-link to poles within 7 tiles and power buildings within 2 tiles (no manual wiring). Each network has a satisfaction %, and underpowered machines slow down. Solar plus batteries play off the day/night cycle.
- **Fluids:** each pipe network acts as one shared pool (simple and predictable). Pumps push in, consumers draw. Mixing two fluids is blocked at placement with a clear message.

## 13. Research (D22, D37–D40)

- **Science Seeds** are crafted, belted into a **Seed Library**, and consumed to research techs. The Seed Library vacuums them like any machine.
- **Research menu** (Start → Research): a tree of tech nodes you can pan around. It shows done, available and in-progress nodes, a queue, and locked "LV N" teasers beyond the level's cap (`concept/mockup_research.png`).
- **The Victory node** sits where you'd expect it, at the end of the level's tree. On the final level it's **"Awaken The World Tree"**.
- **Story beats through research (D38):**
  - **Level 1:** Pip Seeds (one ingredient) → **Victory**.
  - **Level 2:** **Sprout Seeds** need two ingredients, so you build a clumsy mixed belt → Sprout Seeds pay for **Long Suction** → you rebuild elegantly with side-by-side belts → longer chains → **Victory**.
- The clean-tech techs are highlighted in green on the tree.

## 14. Level generation (D23)

- Seeded procedural maps. Each level defines **generator guarantees**: required ores and distances from the Core, water, blight placement, map size. The generator retries seeds until every guarantee passes, so every seed is winnable.
- Seeds are shown on the level select and can be entered to replay or share a run.

## 15. Level ladder (tentative; each level is designed in detail when we reach it)

| # | Name (working) | New ideas | Spec |
|---|----------------|-----------|------|
| 1 | **First Light** | Flight, hand-mining, burner drill, belts, furnace, Fabricator, Pip Seeds, Seed Library, kits, first night | ✅ [levels/LEVEL_01.md](levels/LEVEL_01.md) |
| 2 | Copper Creek | Copper, gears, **Sprout Seeds**, mixed-belt problem → **Long Suction**, automating kits | to design |
| 3 | *TBD* | Electricity: generator, poles, electric drill, **solar + batteries vs night** | to design |
| 4 | *TBD* | Fluids & bio: pumps, greenhouses, lifewater, **healing the Blight** | to design |
| 5 | *TBD* | Clean replacements (kiln, bio-filter), smog control, bigger defenses | to design |
| 6 | *TBD* | Sun tier, Reach 3, advanced chains | to design |
| 7 | *The First Tree* | Everything, ending in **"Awaken The World Tree"** | to design |

## 16. Screens (all at 240×240 game pixels on the Rotate)

| Screen | Mockup |
|--------|--------|
| Start-up: Continue (shows current run), Campaign, Sandbox, Settings | `concept/mockup_startup.png` |
| Level select on the planet: best medal per level, Bronze/Silver/Gold cards, seed | `concept/mockup_level_select.png` |
| Gameplay HUD | `concept/mockup_rotate_3x.png`, `mockup_rotate_2x.png` |
| Precision cursor (L2) | `concept/mockup_aim.png` |
| Build menu (X) | `concept/mockup_build_menu.png` (to be updated with kit counts and craft) |
| Research menu | `concept/mockup_research.png` |

## 17. Session design

- **Autosave** every 3 min, whenever a menu opens, and when the device suspends. Writes are atomic.
- **Continue** is the default option on the start-up screen. It aims to get you back in under 3 s.
- **Goals panel:** 3 live hints ("Belt iron into a furnace", "Make Pip Seeds"…), so you always know what to do after a break.
- **Menus pause** the game (D33).

## 18. Audio, accessibility, scope

- **Audio:** GBA-style chiptune, tracker music, satisfying SFX (belt tick, bloom-in chime, suction whoosh). Source is still open (O2).
- **Accessibility:** remapping (Nintendo layout by default, D20), Blight marked by pattern as well as colour, items shape-coded, screen shake off, HUD auto-hide.
- **Not planned / later:** multiplayer (D48), logistics drones, Linux CFW handhelds for now (D1), rail until a level needs it (D12), blueprints (O5).
