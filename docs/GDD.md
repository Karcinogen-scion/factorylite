# Game Design Document

> Working title **FactoryLite** (name TBD, see `concept/name_ideas.png`).
> ⚠️ **Being reworked:** campaign structure, threat modes, research gating, rail timing, build range and drone combat changed in discussion. Where this doc disagrees, [DECISIONS.md](DECISIONS.md) wins. This doc gets fully rewritten once the Level 1 questions are settled.
>
> Status markers: items tagged **[P#]** are *proposals* awaiting your OK (see [DECISIONS.md](DECISIONS.md)). Everything else follows your decisions.

![Gameplay on the RG Rotate at 3x](concept/mockup_rotate_3x.png)

---

## 1. Elevator pitch

*A cozy solarpunk factory game built for your pocket.* You pilot **Sprig**, a little seed-drone, as it glides over a world choked by **the Blight**. You mine, belt, smelt and assemble, and turn a smoky early industry into a clean, solar-powered, flower-covered machine that pushes the Blight back. Your goal is to grow a **World Tree** and heal the planet.

Factorio's logistics depth plus Mindustry's smooth drone and sector campaign, drawn like a lost GBA cartridge. Made for a D-pad and a 3.5" square screen.

## 2. Design pillars

1. **Built for the pocket.** Every system must work with a D-pad, ABXY, and shoulders. A 5-minute session must make real progress, and a 5-hour session must stay interesting. Resume in under 3 seconds.
2. **Smooth as a drone.** Flying is a joy in itself: free 8-way flight, quick acceleration, a gentle glide. Nothing in the world blocks you. *(D7)*
3. **Readable at 3.5 inches.** Every building, item, and enemy is identifiable at a glance at 16px. Clarity beats detail (Advance Wars rule). Color alone never carries meaning.
4. **Dirty to clean.** Progress is visible as the factory transforms from smoke-belching burners to sun, wind and greenhouses, and the land around it turns from grey-violet to green. *(D16)*
5. **Cozy pressure.** Threats are real but tunable per save, never permanently punishing. You always have a way to retry. *(D2, P8)*

## 3. Setting & tone

- **The world.** A garden planet whose Old Industry ran on smog until the smog came alive as **the Blight**: a slow tide of violet rust, spore-fungus and choking haze. The old cities are ruins full of scrap. The Blight's creatures wander the haze.
- **You.** **Sprig**, a seed-drone woken by the **Seed Vault** (your Core), a buried archive that holds the planet's last seeds and a gentle, slightly fussy AI (working name *the Archivist*). It talks to you in Golden Sun-style dialogue boxes. *(Amount of story: O4)*
- **The irony.** At first the only tech you can build is the same dirty tech that caused the Blight. To fight it you must out-research it.
- **Tone.** Warm, hopeful, a bit whimsical. Machines have moss tufts and gold trim. Healed land bursts into flowers. Enemies are creepy-cute, never gory.

## 4. Game modes *(D3)*

| Mode | Structure | Goal | Session shape |
|------|-----------|------|---------------|
| **Campaign** | ~12 hand-designed + seeded **sectors** on a planet map (see `concept/mockup_level_select.png`). Each sector is finite (64×64 to 160×160 tiles). | Each sector: a goal (heal X% / destroy N Hearts / survive N waves / produce Y). Finale: plant the World Tree in the Blight's heart. | Bite-sized: 20–90 min per sector, saveable anywhere |
| **Endless Wilds** | One infinite procedural world (chunked), biomes, ruins, ore fields at increasing distance | Grow the **World Tree** megaproject through 5 stages. Each stage heals a larger radius; the final stage cleanses the world. Keep playing after. | Long-haul save |

**Threat setting (chosen per save, both modes)** *(D2)*:

| Setting | Behaviour |
|---------|-----------|
| **Waves** (Mindustry) | Blight Hearts at the map edges launch waves on a visible countdown. Composition escalates. You can *call the next wave early* for bonus resources. Campaign sectors define their own wave tables. |
| **Spreading** (Factorio) | Your smog drifts across the map. Blighted ground absorbs it and grows. Hearts that soak up enough smog send attack parties at polluters, and new Hearts sprout in smoggy chunks. |
| **Peaceful** | No attackers. The Blight is static terrain you can't build on until you cleanse it, so it's still a reason to go green. |

Plus sliders: Blight aggression, spread speed, starting resources, day/night on/off **[P7]**.

## 5. Core loop

```
 fly & scout ──► find ore ──► place drills + belts ──► smelt / fabricate
      ▲                                                     │
      │                                                     ▼
 heal land & ◄── defend vs Blight ◄── research (Seeds) ◄── Core stores items
 expand Root                                │
 Network                                    ▼
      └──────────── unlock cleaner tech, bigger machines, rail ─────────┘
```

- **Minute-to-minute:** fly, paint a belt, place a machine, watch items flow, fix a bottleneck.
- **Session-to-session:** reach a research milestone, push back a Blight front, open an outpost, finish a sector.
- **Long arc:** dirty → clean → lush, then the World Tree.

## 6. The drone (Sprig) *(D6, D7, D8)*

- **Flight:** free 8-direction movement on the D-pad with acceleration and glide (numbers in [CONTROLS_UX.md](CONTROLS_UX.md) §3). Flies over everything. Hold **B** while moving to boost.
- **Soft snap:** when you stop, the drone gently settles over the nearest tile centre, so the build cursor is always exact without the flight ever feeling grid-locked.
- **Aim mode (hold L2):** the drone parks, and the D-pad moves a precise cursor up to 6 tiles away (`concept/mockup_aim.png`).
- **Abilities:** hand-mine ore (slow; early game only), build, deconstruct (100% refund), rotate, copy (pipette), repair (hold A on a damaged building) **[P6]**.
- **Not a fighter, can't be hurt** **[P6]**. Enemies ignore it.
- **Upgrades (research):** flight speed, mining speed, build speed, aim reach, a light at night.

## 7. Building rules

- **Costs are pulled from the Core's storage** wherever you are inside the Root Network **[P3, P4]**. The drone has no inventory screen.
- **Root Network:** the Core and **Relay Beacons** each project a build radius (~20 tiles). Outposts need a Beacon. Beacons double as fast-travel points on the map.
- **Construction:** a short "bloom-in" animation (0.2–1.5 s by size), during which the drone beams materials in.
- **Footprints:** 1×1, 2×2, 3×3, plus one-off large structures (World Tree 7×7).
- **Blighted ground can't be built on** until cleansed (exception: defensive walls and turrets on the fringe).
- **Placement feedback:** the ghost is teal-tinted when valid and red when not. A reason pops up ("BLIGHTED", "NO ORE", "NEED POWER").

## 8. Items & recipes (first pass)

Target ≈ **36 items** across 5 tiers. That's deep enough to plan, small enough to read on a hotbar. Icons are 8×8 (see `concept/sprites.png`).

| Tier | Theme | Raw | Intermediate | Science Seed |
|------|-------|-----|--------------|--------------|
| **0 – Smoke** | Burners & coal (dirty) | iron ore, copper ore, coal, stone | iron plate, copper plate, brick, gear | **Sprout Seed** (green): copper plate + gear |
| **1 – Spark** | Electricity | sand (from stone) | wire, glass, circuit, pipe, motor | **Gear Seed** (gold): circuit + motor |
| **2 – Green** | Bio-industry | water (fluid), seeds | biomass, fertilizer, bio-oil (fluid), bioplastic, battery cell, **lifewater** (fluid) | **Bloom Seed** (pink): bioplastic + lifewater |
| **3 – Sun** | Advanced & rail | sunstone, scrap (salvage) | sun lens, alloy plate, rail, engine, advanced circuit | **Sun Seed** (white-gold): sun lens + adv. circuit |
| **4 – Heart** | Megaproject | blight spore (enemy drop) | heartwood, seed core, bloom matrix, **nectar** (fluid) | **Heart Seed**, plus World Tree stage inputs |

Fluids *(D12)*: **water, bio-oil, lifewater, nectar**.
Detail numbers (recipe times, ratios) get balanced in a spreadsheet during M2–M4.

## 9. Buildings (first pass)

Legend: 🟤 dirty (emits smog) · 🟢 clean · ⚡ needs power

| Category | Building | Size | Notes |
|----------|----------|------|-------|
| **Core** | Seed Vault (Core) | 3×3 | Storage, build source, item sink. One per campaign sector. |
| | Relay Beacon | 2×2 | Extends the Root Network; fast-travel point |
| **Extraction** | Burner Drill 🟤 | 2×2 | Burns coal |
| | Drill 🟢⚡ | 2×2 | |
| | Sun Drill 🟢⚡ | 3×3 | Faster, mines sunstone |
| | Pump 🟢 | 1×1 | Placed on water |
| | Salvager 🟢⚡ | 2×2 | Strips scrap from ruins |
| **Processing** | Stone Furnace 🟤 | 2×2 | Coal-fired smelting |
| | Electric Kiln 🟢⚡ | 2×2 | Clean smelting |
| | Fabricator 🟢⚡ | 2×2 | General assembler (pick a recipe) |
| | Greenhouse 🟢 | 3×3 | Water + seeds → biomass. **Absorbs smog.** |
| | Press 🟢⚡ | 2×2 | Biomass → bio-oil |
| | Refinery 🟢⚡ | 3×3 | Fluids → bioplastic, lifewater |
| | Seed Library 🟢⚡ | 2×2 | Research: consumes Science Seeds **[P5]** |
| **Logistics** | Conveyor T1/T2/T3 | 1×1 | Single lane **[P1]**; rail colour = tier (grey/teal/gold) |
| | Junction | 1×1 | Belts cross |
| | Bridge | 1×1 | Hops up to 4 tiles |
| | Splitter (Router) | 1×1 | Round-robin out |
| | Sorter / Inverse Sorter | 1×1 | Item filter |
| | Overflow Gate | 1×1 | Side-output when the front is blocked |
| | Chest / Unloader | 1×1 | Buffer; unloader pulls from chest/Core |
| **Power** | Burner Generator 🟤 | 2×2 | Early, coal |
| | Water Wheel 🟢 | 2×2 | Steady, must sit on a river |
| | Wind Turbine 🟢 | 2×2 | Output varies with weather |
| | Solar Panel 🟢 | 2×2 | Day only **[P7]** |
| | Battery 🟢 | 2×2 | Stores energy |
| | Sun Reactor 🟢 | 3×3 | Late; burns sunstone |
| | Power Pole / Tall Pole | 1×1 | Auto-links to poles in range; powers buildings within 2 tiles |
| **Fluids** | Pipe, Underground Pipe, Tank (2×2), Valve | | Network-level fluid model (see TECH.md) |
| **Defense** | Bramble Hedge | 1×1 | Walls that merge visually; thorns damage attackers |
| | Pebble Thrower | 2×2 | Basic turret, ammo by belt (stone/iron) |
| | Sap Sprayer | 2×2 | Bio-oil: slows and damages in a cone |
| | Sun Lens | 2×2 ⚡ | Beam turret, anti-flyer |
| | Seed Mortar | 3×3 | Long range, splash |
| | Gardener Node | 1×1 ⚡ | Repairs buildings in a radius |
| **Healing** | Bloom Sprinkler | 2×2 | Lifewater → cleanses blight in a radius (`concept/sprites.png`) |
| | Purifier Spire | 3×3 ⚡ | Big radius, late game |
| | Bio-filter | 1×1 | Attaches beside a dirty building and cuts its smog |
| **Rail** *(D12)* | Rail, Curve, Junction, Signal, Station; Solar Tram (loco), Cargo Wagon, Tank Wagon | | See §11 |
| **Megaproject** | World Tree | 7×7 | 5 growth stages, each fed huge item/fluid quantities |

## 10. Logistics rules

- **Single-lane belts [P1].** Items ride one line. Readable even at 3x on a small screen. Mixed belts are allowed but not encouraged; sorters split them.
- **Direct insertion [P2].** A belt pointing *into* a machine feeds it. A machine pushes finished items into any adjacent belt pointing *away* from it (round-robin). Machines never pull from belts that aren't aimed at them.
- **Painting belts.** Hold **A** while flying and belts are laid on each tile you pass, facing the direction you're flying. Corners form automatically when you turn (CONTROLS_UX §4).
- **Throughput tiers (to balance):** T1 ≈ 6 items/s, T2 ≈ 12, T3 ≈ 20.
- **Status icons:** machines show a small badge when starved (input icon), blocked (full output), or unpowered (bolt), so you can debug by flying past.

## 11. Power, fluids & rail *(D12)*

**Power.** Poles auto-link to poles within 7 tiles (no manual wiring on a D-pad) and power buildings within 2 tiles. Each network computes a *satisfaction ratio*; underpowered machines slow down proportionally. HUD shows ⚡%. With the day/night cycle **[P7]**, solar goes to 0 at night and batteries carry the load.

**Fluids.** Pipes form networks. Each network behaves as one shared tank (simple, fast, predictable). Pumps push in, consumers draw out. Underground pipes hop 5 tiles. Distinct fluid colours plus an icon on pipe hubs. Mixing different fluids in one network is blocked when you place the pipe, with a clear message.

**Rail.** Rail moves bulk cargo over long distances and matters most in Endless Wilds and late campaign sectors.
- Rails are 1-tile wide, with straights, 90° curves (3×3) and T/X junctions. No diagonals, which keeps building simple on a D-pad.
- The **Solar Tram** is a cute 2-tile locomotive. Wagons are cargo or tank.
- **Stations** have built-in loaders that belts and pipes feed directly [P2-consistent].
- **Schedules** are a simple ordered list of stations with conditions (full / empty / timer).
- **Block signals** only (no chain signals at first). Junction blocks get auto-placed signals if you want.
- The Blight can attack rails, and Sporeflies love to chew power poles beside them.

## 12. The Blight *(D2, D13, D16)*

**Smog.** Dirty buildings emit smog per minute. Smog lives on a coarse chunk grid (e.g. 8×8 tiles), diffuses to neighbours, and is absorbed by grass, trees (strongly), greenhouses and bio-filters. The smog overlay in Map mode shows it as a violet haze.

**Blighted ground** (violet soil with magenta cracks, see `concept/mockup_rotate_2x.png`):
- Spreads tile by tile, faster where there's more smog (*Spreading* mode), or follows the sector script (*Waves*).
- Blocks construction, withers trees, and darkens water.
- Is **cleansed** by Bloom Sprinklers / Purifier Spires (lifewater), by destroying the Heart that feeds it, and slowly by nearby greenhouses. Cleansed land comes back *lush*: more flowers, plus a fertility bonus for greenhouses.

**Creatures:**

| Unit | Role | Behaviour |
|------|------|-----------|
| Smogling | Fodder | Fast blob, goes for the nearest polluter |
| Rustbeetle | Tank | Armored, prioritises walls & turrets |
| Sporefly | Flyer | Ignores walls, targets power poles & rails |
| Creeper Vine | Static | Grows from blight edges, slowly strangles buildings |
| Blight Hulk | Boss | Slow, huge HP, spawns smoglings on hit |
| **Blight Heart** | Spawner | Stationary nest; destroying one cleanses its zone |

Small-screen UX: off-screen threats get **red edge arrows** pointing at them, and the next wave timer is always in the HUD.

**Failure [P8]:** buildings can be destroyed. If the Core falls in a campaign sector, the sector is lost and can be retried with your research kept. In Endless, you reload the last autosave.

## 13. Research *(P5)*

- **Seed Library** buildings consume **Science Seeds** (5 colours, §8) to research technologies.
- Tech tree screen (Start → Research): a pannable node graph with Advance Wars-style tiles. Shows cost, time, and what each tech unlocks.
- **Campaign:** research is global across sectors. **Endless:** per save.
- Key "clean-tech" milestones are highlighted in green on the tree, because they're the story beats: *Electric Drill → Solar → Kiln → Greenhouse → Bio-filter → Lifewater → Purifier*.

## 14. Campaign structure

- **Planet map** (`concept/mockup_level_select.png`): sectors are nodes. Healed ones turn green, Blighted ones are violet, and locked ones are grey. A "World Healed %" bar runs across the top.
- **Biomes (first pass):** *Meadowlands* (tutorial, iron/copper/coal) → *Mangrove Delta* (water, fluids, bio) → *Sunstone Mesa* (sunstone, wind, rail) → *Rust Ruins* (scrap, heavy Blight) → *The Blight Heart* (finale).
- **Sector goals vary:** heal X%, destroy Hearts, survive N waves, export Y items.
- **Launch Pods:** export items from a finished sector into a planet-wide pool you can bring into the next sector.
- **Tutorial (Sector 1):** the Archivist teaches flight → hand-mine → drill → belt → furnace → research → first wave, in about 15 minutes.

## 15. Endless Wilds

- Infinite chunked world (32×32-tile chunks). Biome bands get harder and richer with distance from spawn.
- Ruins with scrap and lore fragments. Rare *Sunstone geodes*.
- Relay Beacons extend the Root Network, so outposts and rail lines matter.
- **World Tree megaproject:** five stages (Sapling → Young → Grown → Elder → World Tree). Each stage consumes big quantities of Tier 3–4 items, then heals an expanding radius. The final stage cleanses everything and rolls credits. Play continues afterwards.

## 16. Session design (handheld-specific)

- **Autosave** every 3 min (configurable), whenever a menu opens, and on suspend / losing focus. Atomic writes, so a dead battery never corrupts a save.
- **Instant resume:** title → "Continue" is the default option. Target under 3 s from launch to gameplay on the RG Rotate.
- **Menus pause the game [P9].** Pick it up, put it down.
- **Goals panel:** 3 current suggestions ("Automate copper plates", "Build a Seed Library"), so you always know what to do after a break.
- **Low-battery friendly:** a 30 fps option, plus reduced effects.

## 17. Audio (direction; source is O2)

- GBA-style chiptune: square/wave/noise channels plus a few samples. Tracker music (.xm/.mod, which LÖVE plays natively).
- **Adaptive layers:** calm "factory groove" tracks gain percussion as the factory grows, and switch to a tense layer during waves.
- **Satisfying SFX:** belt place "tick", building bloom-in chime, item-delivered blip at the Core, drone whirr pitch tied to speed.

## 18. Accessibility & options

- Full button remapping, plus a Nintendo (default, D20) / Xbox face-button preset.
- Colour-blind safety: the Blight has its own *pattern* (cracks, dither) as well as its colour. Items differ by *shape*, not only hue.
- Screen shake off, flashing reduced, text size (font scale ×1/×2 on 2x screens), HUD auto-hide.
- Game-speed / difficulty sliders per save.

## 19. Out of scope (for now)

Multiplayer **[P11]**, logistics drones (not chosen in D12), circuit/logic networks, modding API (data files will be mod-friendly anyway), web build.
