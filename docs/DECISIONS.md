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
| D43 | Machine kits | *Starting kits superseded by D64 (levels now start with nothing but coal); kits themselves remain.* Levels start with **machine kits** in the Core instead of raw resources. **Deconstructing returns a kit.** Hand-mining is the backstop. | Prevents soft-locks from wasted resources. See D32 |
| D44 | Kit crafting | Kits are crafted **in machines** (e.g. a Fabricator set to Conveyor kits) **and** by **explicit hand-crafting queued at the Core** from the build menu: **1 second per kit**, using Core resources only when you order it. | Machines remain the way to mass-produce kits |
| D45 | Level 1 spec | **Approved**: [levels/LEVEL_01.md](levels/LEVEL_01.md) ("First Light") | Numbers tuned in playtesting |
| D46 | Vacuum machines | Machines **suck** needed items off belts (strong particles, D35) and **spit** products out. **For now: suck only from the back, spit only from the front, fluids only through the sides.** Y rotates; auto-faces with its back to an adjacent belt. Front can feed another machine directly. Rows of machines share a belt (end-of-row balancing). | Your design (replaced direct insertion). May be reworked later |
| D47 | Failure | If the Core falls, the level is lost and you choose **retry from the start** or **reload the last autosave** | Was P8, approved |
| D48 | Multiplayer | **None** | Was P11, approved |
| D49 | Screen rotation | **Settings → Screen rotation (0/90/180/270°)**, done inside the game (instant, no rebuild) instead of the Android orientation setting | Your request; covers a wrongly-oriented picture on the Rotate |
| D50 | Music source | **I build the music**: composed by me, rendered with my own synth and free SoundFont instruments, mixed live in game. Previews get sent here for you to listen to (I can't hear audio). | Replaces open question O2 |
| D51 | Music style | **Not chiptune.** Chill, light and *forward moving*, with an instrument that carries the tempo. References: Forager's music; *Shimmering Sunshine* by Kevin Day (a wind ensemble piece). | Details under discussion |
| D52 | Adaptive music | **Every building is an instrument** that fades in and out with its distance from you. **What each building plays is chosen at random from a pre-generated set** of parts, all written to fit together. | Your design |
| D53 | Feedback timing | You'll give feedback once **all of Level 1's stages are complete**, to judge everything in context. | Matches D27 |
| D54 | Music specifics | Take from *Shimmering Sunshine*: **bright woodwinds/brass, driving rhythm, soaring melody**. **Soft piano pulse** carries the tempo. **Blend palette** (acoustic over soft synth). Random parts chosen **per building type** (one per run, seeded). | See [MUSIC.md](MUSIC.md) |
| D55 | Effects in the music | **All sounds snap to the next 16th note** of the music (111 ms): factory, your actions and menus. Pitched ones follow the current chord. | Your decision |
| D56 | Final music arrangement | **6/8**, 270 eighths/min (dotted quarter = 90). **Cello carries the beat** (bass → fifth → octave in eighths). **Piano** takes the Stone Furnace (chords). The **arpeggio flute melody** is back as the main flute variant. Bass guitar dropped. Every accompaniment note is a chord tone (fixes the clash). | After four rounds of your feedback; "final change" |
| D57 | Research details (Stage 7, my calls; easy to change) | Each Seed Library studies **one seed at a time, 6 s each**; several libraries work in parallel and never over-spend. **Queueing a tech queues its missing prerequisites first**; un-queueing drops what depends on it and **keeps seeds already put in**. A on a Seed Library opens Research. After Victory the card offers **Level select** or **Keep building** (the medal is awarded either way, once). The header counts seeds waiting in libraries rather than in the Core, since only libraries use them | Stage 7 |
| D58 | Threat details (Stage 8, my calls; tuning in Stage 9) | **Smog** drifts on a grid of 4×4-tile cells (finer than TECH's 8×8, since Level 1 is 64×64) and is soaked up by grass, trees and, most of all, the Blight. **Creeping** (Silver, Gold): what the Blight soaks up lets it grow a tile at a time toward the smoggiest land, never onto buildings or water; each tile costs a little more than the last. Calibrated: ~3 burners creep ~20 tiles and bring about one small attack in 15 min; 10 burners can reach your door. **Hearts** grow angry from the smog they soak and send 1–2 Smoglings at your polluters (90 s cooldown); Hearts can't be destroyed yet (healing comes in later levels). **Gold night waves:** 2–3 Smoglings on night 1, +2 each night. **Smoglings** (3 hp) walk to the nearest burner (else the Core), hop over belts, go around buildings when that's cheap and chew through them when it isn't; **destroyed buildings lose their kit**. **Repair:** hold A on a damaged building with an empty hand (free, 6 hp/s); on a damaged machine A repairs instead of opening its panel. **Laser:** 1 damage per shot, a shot every 0.3 s held. **Pebble Thrower:** range 5.5 tiles, one stone or plate = 4 pebbles of 2 damage, holds 6. **Core falls:** Retry (same seed), Reload last autosave, or Quit. **HUD:** a violet Blight-anger meter (Silver/Gold), "WAVE n" at night (Gold), red arrows to off-screen creatures. The smog haze shows on every difficulty | Stage 8 |
| D59 | Stage 9 tuning | **Victory costs 60 Pip Seeds** (was 30; your choice) so fast replays still see the night: about 14–16 min for a first-timer, about 6 min for a fast replay with one Fabricator. A replay that builds extra Fabricators and Libraries can still finish before dawn. **Starting coal 20** (was 10), so a drill and a furnace run ~100 s before the coal line has to deliver. **Smoglings bite for 1** (was 2) and **the Core has 300 health** (was 150): an ignored night-1 Gold wave now takes minutes, not seconds, to eat a factory, with "SMOGLINGS ARE BITING YOUR ..." and "THE CORE IS UNDER ATTACK!" warnings. **Performance:** the Blight's frontier search and the creatures' flow field were rewritten to stay cheap: worst simulation step ~2 ms on desktop, an estimated ~10 ms on the Rotate (16.7 ms per frame), average ~1 ms (`luajit tools/bench.lua`). **Select + Y** shows a performance overlay for playtests | Stage 9 |
| D60 | Name & controls (after playtest build #1) | The game is called **Sprout & Sprocket**. The logo puts "SPROUT" in leaf green and "SPROCKET" in brass. Internal names (save folder, Android package id, repo) keep the working title so saves and installs carry over. **Settings → Controls:** any action can be bound to any input the device reports: gamepad buttons and triggers, plus raw joystick buttons, axes and hats SDL's gamepad mapping misses (likely the Rotate's L2/R2). Binding a button takes it off its old action; Y resets one action, and there's a "reset all". **Menus can be tapped** on the touchscreen, so a broken button can't lock you out | Your request: some buttons didn't work |
| D61 | Playtest #1 feedback | **HUD research bar** (top right). **Furnace kit = 10 iron ore**; stone stays for the Seed Library, hedges and Pebble Thrower, with a tan cobble icon and chunky boulders; iron ore shows in the HUD. **Sprig's guidance:** on a new run she asks if you want it; if yes, a tip each time the main goal changes (and on the first Smoglings); pausing like a menu; toggle in the pause menu. **Inventory** in the pause menu. **Build cursor one tile down-right** of Sprig. **Lamps** (research, 4 seeds): burn one coal from the Core per 30 s while it's dark, a little smog. **Locked things don't show** (build menu, Fabricator kits, next-level research, Sandbox). **Music:** 16-bar song with a B section, a night arrangement, 5 variants per instrument | Your playtest |
| D62 | Player menu | **X opens one player menu with tabs Inventory · Crafting · Research** (your design). It opens on the tab you used last; L1/R1 (or a tap) switch tabs. Inventory: raw materials, building kits and the research progress bar. Crafting replaces the build menu: Logistics, Production and Defense rows, UP/DOWN for section, LEFT/RIGHT for item. Research is the tech tree. Research and Inventory leave the Start menu, which keeps Resume, Sprig's tips, Settings and Save & Quit | Your request; opening button and last-tab behaviour were my call (easy to change) |
| D63 | Agriculture | Seeds now **grow**. A starting Greenhouse makes the first seeds; **Cultivation** unlocks tilling, watering and planting; Pip plants give 3 seeds in 60 s. **Water** is pumped into pipes, and a pipe network works like one long chest of water; underground pipes work as in Factorio; pipes and belts never share a tile. **Irrigator** (4 tiles) and **Harvester** automate farms. Minerals build things; seeds pay for research and defense (hedge and thrower kits). **R2** flips BUILD/TOOLS bars. **B**: fire the laser when locked on; with an empty hand, tap to remove or hold to erase; hold while flying to boost. Blight creeps under buildings (Silver/Gold) and they lose health. Chests can be opened. Ambient bugs. Round-chibi Sprig. Full design: [AGRICULTURE.md](AGRICULTURE.md) | Your design, worked through together |
| D64 | **Earn your automation** (design principle) | Levels start with **nothing but 20 coal**: no kits, no resources. The fun of an automation game is overcoming manual labour, and starting gifts take that away. The opening is manual: hand-mine 10 iron ore, hand-craft a Stone Furnace, place it with its spout against the Core, then **load it by hand** (A on a machine, Y loads from the Core, X takes its output). Plates go into the Core; 8 make the first drill, and automation takes over. Hand-mining, hand-crafting and hand-loading must always stay possible, so a run can't soft-lock. **For future features:** design the manual version first, make automating it the reward, and avoid giving away what the player could earn. Written into the GDD pillars (§2) | Your call, from game-design reading; supersedes D43's starting kits |
| D65 | Controls v3 and playtest #2 | **A interacts, B undoes** (the rule for every future control): A places, opens, mines, repairs and **harvests**; B empties your hand, closes menus and **removes** (hold B and move, or hold B + D-pad in precision mode, to erase a path; B on farmland un-tills it). B still fires the laser while locked on. **Select** flips the BUILD/TOOLS hotbar (held, it's still the debug modifier). **R2 toggles fast flight** (a FAST tag shows top-left). The map is unbound for now. L2/R2 default to SDL's triggers **and raw buttons 16/17**, which is how the Rotate reports them. No Harvest tool: **A on a ripe plant picks it** (hold A and fly for a row; with a tool in hand, a ripe plant is picked first and the Pip Seed tool replants). No "B: REMOVE" prompt; a thin red outline shows while B is held. **No Goals panel**: goals run quietly and drive Sprig's tips (D66 put their full length back and cut their number from 16 to 10 instead). **Irrigator range 2.** **Bugs** appear in view every 8–30 s and are bigger. **Menus** sit inside a margin (Settings → Menu margin, 0–15%, default 8%) and slide up from the bottom. **Machine spouts** are 8×5 and stick out 1 px; a held machine shows a gold arrow out of its spout and a cream arrow into its back | Your playtest #2 and your control scheme |
| D66 | Same world every run (bug) and map variety | **Bug:** the map hash multiplied 32-bit numbers into ~2^61 and passed them to `bit.tobit`, which is only defined within ±2^51. x86 LuaJIT wraps such numbers; the RG Rotate's ARM build evidently clamps them, so every seed hashed alike and every run (typed seeds too) got the same world. Simulating a clamping `tobit` on desktop reproduces it exactly. **Fix:** the hash multiplies with exact 32-bit arithmetic (`Rng.mul32`), and nothing outside 32 bits reaches the bit library; a test fails if it ever does again. Maps for a given seed changed with the fix. **Variety:** each seed rolls a landscape flavour (meadow, lakeland, forest, river, rocky); ore patches are blobs or veins, with extra patches further out; boulders cluster; water may come within 4.5 tiles of the Core; the Core can sit anywhere in the middle half | Your playtest: "same world every time, even with a typed seed" |
| D67 | Hotbar tab; sounds on the beat | The player menu's tabs are now **ITEMS · CRAFT · HOTBAR · RESEARCH** (the short names fit four tabs). The **Hotbar** tab arranges both bars (mock-up 3 of `concept/mockup_hotbar_*.png`): rows BUILD BAR, TOOL BAR and ALL BUILDINGS. **A** picks up and drops, **Y** clears a build slot, **B** puts back what you hold (or closes). A building from the grid that's already on the bar swaps places, so nothing is listed twice; slot to slot swaps; tools stay on the tool bar, which is now 8 arrangeable slots like the build bar. Crafting's A still puts a building in your hand. **Craft-complete and hand-mining sounds land on the beat** (the dotted quarter of 6/8, 667 ms), not just the 16th-note grid; hand-mining is paced by the music, one ore every 2 beats (1.33 s), popping as its sound plays | Your pick of the hotbar options; your request about the two sounds |
| D9 | Tile size | 16×16 px | |
| D10 | Screen size | Dynamic: view = screen ÷ integer scale | |
| D11 | Art references | Golden Sun + Advance Wars | |
| D19 | Brightness | **Classic style +25% brighter** | `concept/style_compare.png` |
| D12 | Systems | Power grid, fluids & pipes; **rail comes later** (mid-to-late game; we'll design it when we get there) | *Revised:* rail deferred |
| D13 | Enemy | **The Blight** | |
| D16 | Pollution | Dirty-to-clean arc: early tech emits smog that feeds the Blight | |
| D18 | Name | *Superseded by D60:* the game is **Sprout & Sprocket** | `concept/name_ideas.png` |

---

## Ideas parked for later (yours)

| # | Idea | Notes |
|---|------|-------|
| I1 | **Blight-derived technology.** The player uses tech built from the Blight, adding to the story (the cure comes partly from the corruption itself). | To design when we reach the relevant levels: which buildings, what they cost, any trade-offs. |
| I2 | **Minor key near the Blight.** The music shifts to a minor key when you're near the **Creeping Blight** or near **buildings made from Blight tech**. | Every part needs a minor-key twin, and the mixer crossfades major ↔ minor by proximity. Planned into the music engine from the start (MUSIC.md). |
| I3 | **Underground belts and splitters.** Wanted, but not in Level 1: you liked the challenge of routing without them. | A later level (Level 2 or 3), as research. |

## Open

| # | Question | Needed by |
|---|----------|-----------|
| O11 | **Sandbox research:** everything already unlocked, or research the whole tree with no cap? | Sandbox |
| O12 | **Sandbox world:** a fixed set of continents (one World Tree each) or an endless world? What makes each continent unique? | Sandbox |
| O3 | **Art production:** my coded pixel art by default, or an artist/tool later? | Any time |
| O4 | **Story amount** | Later levels |
| O5 | **Blueprints** priority | Later levels |
