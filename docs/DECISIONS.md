# Decision Log & Open Questions

Every design choice is recorded here with its status, so nothing gets assumed silently.

- **DECIDED**: you chose it (or approved my proposal).
- **PROPOSED**: my recommendation, waiting for your OK.
- **OPEN**: needs your input before the milestone that depends on it.

Where an entry has been revised, it shows the current answer and notes what changed.

---

## Decided

### Platform, engine, process

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D1 | Target platforms | **RG Rotate / Android** (primary) + **Desktop** (dev & testing) | *Revised:* Linux CFW handhelds **dropped for now** (no test device). Can come back later. |
| D5 | Engine / roles | **LÖVE2D (Lua)**. **I write all the code**; you direct and playtest. | |
| D15 | Ambition | **Personal project** that you'll keep **tinkering with forever** | |
| D27 | Dev cadence | **One campaign level at a time**: build it, you playtest, we refine until it feels good and polished, then start the next level. **First playtest when Level 1 is complete** (no separate flight-only build, since file management on the Rotate is tedious). | Replaces the old M0–M7 roadmap shape |
| D20 | Face-button layout | **Nintendo (A on the right)** default; Xbox preset in settings | |
| D14 | Touch | **Buttons first + touch extras** (tap menus, drag camera) | |

### Game structure

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D3 | Modes | **Campaign** = a ladder of levels (7 for now, see D41). **Sandbox** = no objectives except one very late optional goal. | *Revised:* replaces "sector planet + Endless Wilds" |
| D21 | Campaign levels | Each level **starts from zero** (like a race: Level 1 = mile 0→1, Level 2 = mile 0→2…). It gets more resources, more unlocks, a bigger goal and a longer length. Level 1 ≈ 15 min; later levels can be long. | Repetition is accepted: practice makes the opening faster |
| D22 | Research | **Research stays.** Each campaign level **caps how far you can research**, and research starts from zero every level. | |
| D23 | Maps & seeds | **Procedurally generated**. A **new random seed per playthrough** of a level, shared by that playthrough's Bronze/Silver/Gold. A seed can be entered to repeat or share a run. The generator must guarantee each level is winnable (required ores, water, blight patches near the start). | |
| D24 | Session length | Late levels needn't fit one sitting, **as long as pause/save/resume is instant** | |
| D2 | Threats ↔ medals | Every level has 3 difficulties, one per medal: **Bronze = Peaceful**, **Silver = Creeping**, **Gold = Creeping + Night Waves** (waves every night, stronger each night survived). Sandbox lets you pick. | *Revised.* "Spreading" is **renamed "Creeping"** |
| D28 | Progression | **Bronze on Level N unlocks Level N+1.** You can **beat the game on Bronze only**; Silver and Gold are optional throughout. **Gold also awards Silver and Bronze.** | |
| D25 | Day/night | **Day/night cycle in every difficulty.** Solar sleeps at night. In Gold, nights bring waves. **Level 1 lasts at least one full day/night cycle** (shows the night art and previews Silver/Gold gently). | Was proposal P7 |
| D17 | End goal | **Several World Trees.** The campaign's last level heals one. Sandbox's late goal is healing **one per continent**, each continent with its own unique limitation (to design later). | *Revised* |

### Feel, look, systems

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D4 | Setting | **Cozy sci-fi fantasy / solarpunk** | |
| D6 / D7 | Avatar & feel | **Flying drone**; **smooth, free flight is a must**. Nothing blocks it. | |
| D8 | Build aiming | Soft snap to the tile under the drone **+** hold-L2 precision cursor | |
| D29 | Build range | **Default: a 6-tile circle around the drone.** A setting changes the radius or switches it to "entire screen". No Relay Beacons needed for building. | Was P4 (Root Network). *Revised twice* |
| D30 | Drone combat | The drone **can't be hurt**. It has a **weak laser** for a handful of weak stragglers; real defenses still matter. **Controls:** when an enemy is in range the drone **auto-locks the nearest one**, and **R2 (deconstruct) fires** instead (hold = keep firing). **Holding L2 (precision cursor) breaks the lock**: the drone stops and R2 acts on whatever is under the cursor (enemy = shoot, building = remove). **Unlimited shots** for now. **Lock-on range: 3 tiles** by default. | Was P6 |
| D31 | Belt lanes | **Single-lane belts** | Was P1, approved |
| D32 | Build costs | **Buildings are kits.** Placing a building **always consumes a kit** from the Core. **Resources are never spent at placement.** Kits must be crafted beforehand, which protects saved resources and encourages automating common buildings. The drone has no inventory. | *Revised* (was: costs paid from Core resources). See D44 |
| D33 | Menus | **Opening any menu pauses the game** | Was P9, approved |
| D34 | Default scale | **3x on the Rotate** (240×240, 15×15 tiles), 2x one setting away. **Subject to change after playtesting.** | Was P10, approved |
| D35 | Suction particles | **Strong** intensity (denser streams, glow arc over the intake, bigger spit puff) | `concept/vacuum_particles.gif`, right panel |
| D36 | Long Suction | Machines default to **short suction** (only belts touching them). **Long Suction** is a research: once unlocked, each machine gets a **Reach** setting (1 or 2 belts deep; default 1) in its panel, copied by the pipette and shown by bars on the intake grille. **Reach 3** is a late-game research. Recipes use at most 2 belt ingredients until Reach 3 (extra ingredients via pipes). | `concept/two_input_options.png`, option A |
| D37 | Level win condition | Each level is won by researching its **Victory** tech, sitting where you'd expect in the tree. Each level's Victory is a different, bigger tech. **Final level:** the same slot is ominously named **"Awaken The World Tree"** instead. It does more or less the same thing; it's there for character. | |
| D38 | Level 1 & 2 research beats | **Level 1:** craft a **single-ingredient Seed** (working name *Pip Seed*), research Victory. **Level 2:** make **Sprout Seeds** (2 ingredients, forcing a clumsy mixed belt), research **Long Suction** with them, then use it for longer chains on the way to Level 2's Victory. | Problem, then preview, then elegant solution. Replaces my "discovery tech" idea |
| D39 | Research system | **Science Seeds** crafted and fed to a **Seed Library** building | Was P5, approved |
| D40 | First Seed | **Pip Seed**: single ingredient (iron plates), crafted in a Fabricator; Level 1's Seed | |
| D41 | Level count | **7 for now**, but not fixed: we'll use however many fit the progression | |
| D42 | Burner fuel | **In every level (for now), burner machines draw coal straight from the Core's stock**; no fuel belts. Mining coal into the Core is still required, and burners still emit smog. | Keeps Level 1 single-ingredient. Clockwork machines were rejected because they would kill smog and with it Creeping (Silver) |
| D43 | Machine kits | Levels start with **machine kits** in the Core instead of raw resources. **Deconstructing returns a kit.** Hand-mining is the backstop. | Prevents soft-locks from wasted resources. See D32 |
| D44 | Kit crafting | Kits are crafted **in machines** (e.g. a Fabricator set to Conveyor kits) **and** by **explicit hand-crafting queued at the Core** from the build menu: **1 second per kit**, using Core resources only when you order it. | Machines remain the way to mass-produce kits |
| D45 | Level 1 spec | **Approved**: [levels/LEVEL_01.md](levels/LEVEL_01.md) ("First Light") | Numbers tuned in playtesting |
| D9 | Tile size | 16×16 px | |
| D10 | Screen size | Dynamic: view = screen ÷ integer scale | |
| D11 | Art references | Golden Sun + Advance Wars | |
| D19 | Brightness | **Classic style +25% brighter** | `concept/style_compare.png` |
| D12 | Systems | Power grid, fluids & pipes; **rail comes later** (mid-to-late game; we'll design it when we get there) | *Revised:* rail deferred |
| D13 | Enemy | **The Blight** | |
| D16 | Pollution | Dirty-to-clean arc: early tech emits smog that feeds the Blight | |
| D18 | Name | Working title *FactoryLite* until you pick | `concept/name_ideas.png` |

---

## Proposed: still waiting on you

| # | Topic | Proposal | Alternative |
|---|-------|----------|-------------|
| P2 | Getting items into and out of machines | **Your idea: vacuum machines.** Machines suck what they need off adjacent belts (white particles show the pull) and spit products out the opposite side. A row of machines can share one belt, with Factorio's end-of-row balancing challenge. **My refinement to confirm:** each machine has a visible **front spout** (Y rotates it). It sucks from belts on its **back and both sides**, always spits out the **front**, and auto-faces away from the belt when placed. If the front tile is a machine that wants the item, it spits straight into it. Particle intensity: see `concept/vacuum_particles.gif`. | Grabber arms, fixed ports (original direct insertion was denied) |
| P8 | Failure | If the Core falls: **level lost**, and you choose **retry from the start or reload the last autosave** (important now that late levels can be long) | Restart only |
| P11 | Multiplayer | **Not planned** | Co-op |

---

## Open

| # | Question | Needed by |
|---|----------|-----------|
| O8 | **Vacuum machines:** confirm the front-spout rule (P2). The docs are written assuming it. | Level 1 |
| O11 | **Sandbox research:** everything already unlocked, or research the whole tree with no cap? | Sandbox |
| O12 | **Sandbox world:** a fixed set of continents (one World Tree each) or an endless world? What makes each continent unique? | Sandbox |
| O1 | Game **name** | Any time |
| O2 | **Music & SFX** source | Polish |
| O3 | **Art production:** my coded pixel art by default, or an artist/tool later? | Any time |
| O4 | **Story amount** | Later levels |
| O5 | **Blueprints** priority | Later levels |
