# Playtest guide

## Installing on the RG Rotate

1. Open the latest **build** run on the repo's **Actions** tab (on the `claude/wizardly-faraday-45ogn3` branch).
2. Under **Artifacts**, download **sprout-and-sprocket-apk**. GitHub delivers it as a `.zip`; unzip it to get `sprout-and-sprocket-<N>.apk`.
3. Copy the `.apk` to the Rotate (USB or SD card) and open it with the file manager. Allow "install unknown apps" for the file manager if Android asks.
4. Installing a newer build over an older one keeps your saves.

It's a debug build, so Android may warn that it's from an unknown developer. That's expected.

## Controls (Nintendo layout)

| Button | What it does |
|--------|--------------|
| D-pad | Fly |
| A | **Interact.** Place the held building or use the held tool · hold A + fly: paint (belts, pipes, tilling, watering, planting) · open a machine or chest · hold on ore to hand-mine · hold on a damaged building to repair · **on a ripe plant: harvest** (hold A + fly for a row) |
| B | **Undo.** Empty your hand · close menus · **empty hand: remove** the building under the cursor, or un-till farmland · hold B and move (or D-pad in precision mode): erase a path · **locked on a creature: fire the laser** |
| X | **Player menu**: Items · Craft · Hotbar · Research · Victory (L1/R1 switch tabs). Craft: UP/DOWN section, LEFT/RIGHT item, A craft one, hold A craft 5 |
| Y | Tap: rotate · hold: copy the building under you |
| L1 / R1 | Hotbar slot (building or tool) |
| L2 | **Toggle** the precision cursor (drone stops, D-pad moves the cursor). Breaks the laser lock |
| R2 | **Toggle fast flight** (FAST shows top-left) |
| Select | **Flip the hotbar between BUILD and TOOLS** (once Cultivation is researched) |
| Start | Pause menu: Resume · Story journal · Sprig's tips · Settings · Save & Quit |
| Select + Y | Performance overlay (FPS, update/draw time) |
| Select + Start | Flight tuning menu |
| Select + L1 / R1 | Skip time −/+30 s (debug) |
| Select + R2 | Spawn a Smogling next to Sprig (debug) |
| Select + X | Input test screen |

## Build #1: all of Level 1 ("First Light")

Everything Level 1 needs is in: flight, building, belts and machines, the soundtrack, research, Victory and the medal, and all three difficulties.

- **Goal:** make Pip Seeds (2 iron plates each in a Fabricator), feed them to a Seed Library, and research **Victory** (60 seeds) from Start → Research. Sprig's tips walk you through it.
- **Bronze** is peaceful. **Silver**: your smog makes the Blight creep, and angry Blight Hearts send a few Smoglings at your burners. **Gold**: Silver plus a wave every night (2–3 Smoglings the first night).
- Clearing Level 1 awards its medal and unlocks Level 2 on the planet. Level 2 itself isn't built yet.

## New since playtest #1

- **Sprig talks:** start a new run from the level select and she'll ask if you want guidance. Her tips can be switched on or off in the pause menu.
- **Research bar** at the top right while something is being researched.
- **Player menu (X)** with three tabs: Inventory, Crafting and Research.
- The **build cursor** sits one tile down-right of Sprig.
- **Stone** is now tan cobbles: chunky rocks on the map and a tan icon. A Stone Furnace kit costs 10 **iron ore**. Iron ore shows in the top bar.
- **Lamps:** research them (4 seeds), then build them from the logistics tab. They light up at night and burn a little coal.
- Things you haven't unlocked no longer show in menus.
- **Music:** a longer song with a second section, a night arrangement that fades in at dusk, and 5 versions of every instrument.

## Newest: the smelting rebalance, the Core cap, ruins drawn at random (D112, D113)

- **Drills are slower** (iron, copper and salt 6.7×, stone 2.7×, coal the same) and **furnaces 3.3×**, but a furnace
  costs only 6 Stone. (Playtest #9: 50% faster than the first try.) Expect to build several drills and furnaces. A plate costs the same Coal as before.
- **Each ore tile under a drill adds 25%**, so the Electric Drill (3×3) is the fastest. **Ore wears down**: fresh ore
  mines at 125%, slowing to 75% after about 30 items a tile (ore more than 42 tiles from the Core: 150% to 100%). The glints twinkle and fade as it
  wears. Level 0 keeps the old speeds.
- **The Core holds 100 of each item.** At 100 the belt backs up and the machine rests ("Resting: Core full") without
  burning Coal; spend some and it starts again. Kits aren't capped.
- **Every level has a World Tree.** Level 2's Old Fountain is now its own (optional) ruin; Level 2 also has the
  Apothecary and one ruin drawn at random from Level 1's (and the Pump House).
- If Level 2 draws the Old Greenhouse or the Old Observatory, each has a new journal page of its own.
- Improving the Water Wheel gives 4 more Power Poles and a second Electric Drill.
- Fixed: a level with 5+ points now counts as won the moment the World Tree is restored. The golden butterfly is
  bigger and glows.

What to look at: how long does Level 1 take now, and how many drills and furnaces did you end up with? Do you notice the
ore wearing down?

## Faster seeds, farming in Level 2 (D109–D111)

- **Greenhouses grow a Pip or Sprout Seed every 4 s** (8 s at night). Farms are faster still: a Pip plant ripens in
  20 s, a Sprout in 30 s, so a 2×4 farm with a Harvester makes about 48 Pip or 32 Sprout Seeds a minute.
- **Farming is Level 2's now**: Cultivation, Irrigation, the Harvester, Water Pumps, Pipes and Beehives. Level 1 has
  Greenhouses and Flower Beds, and its tips point you at Bramble Hedges instead of Cultivation.
- The Old Greenhouse ruin gives a Pip Seed every 3 s (1.5 s improved).
- **The melody** is half as loud and plays about 40% of the time.
- **Ruins remember being found**, so the "found a ruin" scene doesn't play again after you load.
- **Bloom Sprinklers** come from the **Regrowth** research (Level 2), after Copper and Gears and Minerals.

What to look at: does Level 2 move along now? Is a farm worth the trouble next to a Greenhouse?

## Playtest #7 fixes and the building menus (D107, D108)

- **Building menus have tabs** (L1/R1), like the player menu. **Overview** shows what a machine makes and how fast ("every 1.6 s · 37 a minute"), its progress, what's inside and its fuel. **Load** lets you choose how many to put in (left/right: 1, 5, Fill; A) and take the output out. **Recipe** lists each choice with its time. Y still fills and X still takes out from any tab.
- **Chests** have **Contents** and **Put in** tabs: put things in from the Core (1, 10, 50 or All). Any machine pulls what it needs from a chest touching its back, so **a chest behind a Pebble Thrower keeps it stocked**.
- **Requests** are on the player menu's new **Victory** tab: accept one with A, then only what you belt into the Core from then on counts (a bar at the top right shows it). Victory Points moved there from the pause menu.
- **To win, restore the level's Landmark** as well as reaching Bronze.
- **Waves:** Standard is 3 waves a night of 4 Smoglings, +2 every second night. Wild is 3 waves, +3 Smoglings a wave every night. Hedges are tougher and regrow by day.
- Stone drills mine at full speed; rain comes less often and falls slower; Level 1's map is bigger and its places further apart.
- Level 0's lines wait a moment after each step, and the fast-flight step wants some real fast flying.
- The melody and the machines' parts **rest for a phrase now and then**, so the song breathes.
- Coming next: Level 1 splits in two, with a new farming and decorating Level 2 (the Old Windmill).

What to look at: is "every X s · N a minute" what you expected? Does Load's 1 / 5 / Fill feel right, and do you still use Y? Does the chest behind a turret do the job?

## The story (D103)

- **Level 1 and 2 openings** are new: the Archivist is colder and doesn't answer everything.
- **Journal pages:** restoring a ruin or a Landmark shows a page from someone who was there, on paper, with its
  date. They're kept in the pause menu's **Story journal**, in the order they were written.
- **Level 2: a lost Sprig Drone** near a Blight Heart (D105). Find it, read its log, and ask the Archivist about it
  back at the Core. The Archivist now always says "Sprig Drone".
- **Hearts are now killed, not cured** (D104): "A Heart killed.", **Kill Hearts**. Sprig is quiet about it.
- Tell me: do the pages read well on the Rotate's screen, is the tone right (cozy on top, a little bleak under),
  and does anything give too much away?

## Slower, simpler night music (D101)

- At dusk the music slows (90 → 66 beats a minute), a choir comes in, the drums fade, each part plays fewer notes,
  and only the 3 nearest building groups play. Hand-mining and hand-crafting slow with the music at night.
- Tell me: is night calm enough, is the slower crafting and mining OK to play, and does dawn pick back up nicely?

## The music, played note by note (D99, D100)

- **New instruments:** every instrument is now a recorded note from MuseScore General, played by the game itself,
  instead of a recorded loop. Listen for warmth, how notes end, and whether the timing feels tight.
- **New layers:** strings near farming, vibraphone near power, glockenspiel near flowers, hives and decorations, a
  French horn near restored ruins and Landmarks. The melody is back near the Core.
- **Minor key** near Blighted ground (darker near a Heart) and in storms.
- **Weather:** a soft pad in the rain (the drums step back), wind chimes when it's breezy, timpani and low strings
  from a storm's warning. **Smoglings:** low brass and pizzicato strings, louder the closer the nearest one is.
- **Stingers** for a ruin's stage, a Landmark's stage and its restoring, a Victory Point, a cured Heart, and
  Bronze, Silver and Gold.
- Tell me: any layer too loud or too quiet, clicks, notes cutting off, a stinger that clashes, and how the room
  (reverb) sounds. Select + Y shows the performance overlay if it stutters.

## Non-square buildings (D98)

- New sizes: **Greenhouse** and **Electric Drill** are 3×3; **Stone Crusher** and **Battery** are 2×3.
- Press **Y** while holding a Stone Crusher or Battery to turn it on its side; Y on a placed one turns it if there's room.
- Old saves: a building that no longer fits goes back to your Hotbar.
- Do the bigger Greenhouses make Level 0 feel cramped? Is turning a 2×3 building on its side easy to read?

## Playtest fixes (D94)

- Text is in **normal capitalization** now, with real lower-case letters. Is it easy to read on the device?
- Level 0's objectives clear when done. Level 1's tips start at what's new.
- If you run out of coal with tips on, Sprig suggests automating it.
- **Big Freeplay maps** should fly smoothly now (try 512 and 1024).
- Want to reword dialogue? See `docs/EDITING_DIALOGUE.md`.

## Landmarks, the last point sources, the story journal, Freeplay (D92, D93)

- **Landmarks** (2 points): Level 1's **World Tree sapling** and Level 2's **Old Fountain** are big 4×4 projects far out, three stages each. They tell the story when finished.
- **Beehive** (DECOR/FARMING tab): next to a blooming Flower Bed it makes nearby crops grow 25% faster. **Pollinators** point: 3 such hives each with 8 farm tiles near.
- **Clean Power** (Level 2): burn no coal for 5 minutes while 6 electric machines work.
- **A Rare Visitor**: decorate (or regrow 50 tiles) and a golden butterfly appears somewhere out there. Follow the sparkles.
- **Story journal**: pause menu → STORY JOURNAL, to re-read every scene you've seen.
- **Freeplay**: a Victory Point score (no target), ruins (new RUINS option), the World Tree, endless Archivist's Requests, and a WEATHER option.
- Is the World Tree too expensive for the end of Level 1? Does the butterfly feel findable?

## Flowers, dye, paint and decorations (D91)

- New **DECOR** tab: **Flower Bed** (pick red, yellow or blue; it grows a flower every 20 s), **Fence**, **Stone Path**, **Bench**, **Statue**, **Fountain**, and lamps.
- The **Fabricator** turns a flower into 2 dye of its colour.
- The **Paint tool** is on the tool bar from the start: **Y picks the colour** (or scrub), A paints a building, hold A and fly to paint a row. Each costs 1 dye.
- **The three seed tools are now one Plant tool**: Y switches the seed.
- Decorations points: lamps, Flower Beds, benches, statues, fountains, fences and paths count, and paint adds more. Level 1 needs 20, Level 2 needs 25.
- Is 20 s per flower too slow? Does painting feel worth doing?

## Weather (D90)

Every level now has weather (not the tutorial): clear, breezy, rain and storms, a minute or few each. **Rain waters your farms** (and withered ground you've started preparing). **Wind** turns Wind Turbines faster. **Storms make the Blight grow twice as fast**, with a 20-second warning. A little icon by the clock shows the weather. Is the rain too often or not often enough? Are storms scary in a good way?

## Electricity (D89)

- **Level 1:** restore the Old Water Wheel and it gives you **4 Power Poles and an Electric Drill**. Chain the poles from the wheel to some iron (each pole reaches 6 tiles to the next, and powers what's within 2 tiles), then place the drill by the last pole. It mines with no coal and no smog.
- **Level 2:** research **Electricity** (poles and Electric Drills to craft), then **Wind Power** (Wind Turbines and Batteries). A on a pole, turbine or battery shows how much power is made, used and stored.
- Does chaining poles feel fiddly on the D-pad? Is 4 poles enough to reach iron from the wheel?

## Ruin panel, Blighted ruins, plainer descriptions (D87)

- **Ruins look Blighted** until you clear them (violet veins, crust, goo); cleared ruins keep dead veins until restored.
- **Ruin panel:** separate headings for what it does now, what it's brewing, and what the next stage needs (the Apothecary's IMPROVE is clearly optional). Up/down scrolls when it's long.
- **Descriptions** trimmed to what things do (Victory now just says "WINS THE LEVEL.").

## Hearts and the Remedy (D86)

Level 2 has a fourth ruin, the **Old Apothecary**, the farthest out. Restore it, then feed it 10 Salt, 10 Minerals and 5 Riverbank Samples (belt it in, or A on it and Y) and it brews a **Remedy** into the Core. The **Remedy tool** appears on your tool bar (Select). Fly next to a Blight Heart and press A: the whole patch turns to grass, and you get a Victory Point. Is the Apothecary too far, or too expensive? Is the cure satisfying to watch?

## Level 2 redone (D85)

Level 2 is won with Victory Points (Bronze 6). New: **Greening** points for regrowing withered ground (50, 150, 300 tiles), the **Old Pump House** ruin by the pocket (keeps nearby farms watered), Level 2's own Endless Research, and an opening from the Archivist. Does greening feel like a good main route here? Is 6 points the right length?

## Level select medals; tips

- **Level select:** the difficulty cards no longer show medals (the medal is your Victory Point score). Each level shows its targets ("GOAL: 5 POINTS (SILVER 8, GOLD 11)") and your best medal and score.
- **Sprig's tips:** the three-ingredient hint only appears with Sprig's tips on.

## The 3×3 Fabricator and ways to assemble (D84)

The Fabricator is now 3×3. A 3-ingredient recipe like the Grassland Sample can be fed several ways; try them:

- three belts side by side into its back;
- **one mixed belt running along its back** (not into it). It picks what it needs and the rest rolls on, for example to the Core;
- a furnace or crusher spitting straight into its side;
- a chest behind it;
- Y to load it from the Core.

Which one did your testers use without being told? Did any feel fiddly?

## One set of rules (D81)

Buildings, recipes and mechanics are now the same in every level and in Freeplay; only research belongs to a level.

- **No more Seed Library anywhere.** Research is spent in the Core in Level 2 and Freeplay too.
- **Level 2:** copper ore can only be mined once Copper and Gears is researched, and salt rock once Salting is. The crusher's Minerals and Salt also need their research.
- **Level 0** asks for three Greenhouses (no more speeded-up Greenhouse).
- **All research is paid in Nature Samples (D82).** Level 2's first techs take Grassland Samples; after Sprout Seeds, its research takes **Riverbank Samples**: Sprout Seed + Stone Brick + Minerals (D83: every sample is the level's seed, a Stone Brick pot, and the level's new intermediate).

## Level 1 rebuilt (D80)

Level 1 now plays the new way. The full list is in `docs/levels/LEVEL_01.md` (top section). Things to try:

- **The opening:** the Archivist (the Core's AI) tells the story. Does it read well and stay short enough?
- **Research:** build a Greenhouse (Pip Seeds), a Stone Crusher (Dirt) and a furnace on Stone Brick, then a Fabricator set to **Grassland Sample**. Belt samples into the Core and queue research: it spends one a second. Is feeding a Fabricator three things fun or fiddly?
- **Ruins:** the Old Water Wheel is near the Core. Press A on it, then Y gives it what the Core has. Restored, it powers the nearest burners (a teal bolt shows) so they burn no coal. Two more ruins are out there to find.
- **Victory Points:** the panel in the top left lists the ways to earn them. The pause menu's VICTORY POINTS shows how each works. 5 points wins the level (Bronze), 8 is Silver, 11 is Gold. Which routes did you take, and did any feel too easy or too hard?
- Level 2 hasn't been updated yet (it still uses Seed Libraries).

## Level 0, the tutorial (D79, D80)

**Story Mode → TUTORIAL** (the node before Level 1; new players start on it). A scripted 6–9 minute lesson: fly, mine stone, craft and place a furnace, mine iron, load it, make plates by hand, craft a drill and belts, place the drill, paint the belt into the furnace's back, watch it run by itself, then grow Pip Seeds in a Greenhouse and research **Victory** with 30 of them. Sprig chats; her **Directive** (warning-sign portrait, red name tag) explains the rules. Outlines on the map show where things go. Things to watch:

- Did your testers know what to do at every step? Which line confused them?
- Was any step too long? (Making 16 plates by hand is meant to feel tedious, but not *too* tedious.)
- Try doing things wrong: furnace spout away from the Core, the drill off the ore, the belt into the furnace's side. Do the hints help?

Details: `docs/levels/LEVEL_00.md`.

## Overhaul quick wins (D79)

- **Goals panel is back** (top left). Turn it off or on in the pause menu or Settings.
- **Lamps light for free** (no coal, no smoke). Their kit is 4 iron plates + 2 stone.
- **Stone Furnace is made of 10 stone** again. Level 1's first goal is now mining stone.
- **Story Mode** (was Campaign) and **Freeplay** (was Sandbox).
- **Difficulties:** Relaxed (peaceful), **Standard** (the default: creeping + night waves, what Gold used to be) and **Wild** (more, tougher Smoglings, faster Blight). Medals still follow the difficulty for now (Relaxed bronze, Standard silver, Wild gold) until they become a Victory Point score.

## Freeplay (D77, was Sandbox)

**Title → SANDBOX.** Set up the world and press A. For testing Level 2 quickly: **Research: All unlocked** and **Resources: Infinite** (or Generous, to test the economy). Things to try:

- Each world option at its extremes (Large + Lots of withered ground + Many Blight patches, Small + Dry + Few trees). Does every map feel fair to start on?
- Threats: Night Waves with Enemy count Horde and Strength Strong. Always day: no nights at all.
- Leave and press Continue: the Sandbox run comes back as it was ("SANDBOX - 96X96 - DAY 1").
- **Map size** is a number now (48–1024; Left/Right steps by 16, Y types it). How long does a 512 or 1024 map take to appear on the Rotate, and does flying around it stay smooth?
- Fly more than 32 tiles from the Core: a **gold arrow** at the screen edge points home with the distance.
- Is anything missing from the setup screen you'd want to change?

## Level 2, Copper Creek, is playable (D74)

On the level select once Level 1 has a Bronze medal. Sprig's tips walk you through it; the short version:

1. A cramped start in a pocket of good land. Furnaces and Greenhouses make nothing until you pick (A on them).
2. **Logistics II**: Underground Belts (up to 5 tiles; place the entrance facing the way items go, then the exit) and Splitters, to reach the **copper** across the creek. They need **gears**: a Fabricator's PARTS row.
3. **Copper and Gears**: furnaces can smelt copper.
4. **Stone Crusher**: stone + iron ore → **Minerals** (the fertilizer); salt rock → **Salt**. Two ingredients on one belt jams; **Long Suction** lets a machine reach two belts (L1/R1 in its panel).
5. **Sprout Seeds**: a Greenhouse set to Sprout Seed (fed Minerals) makes the first ones; then farm them: till, water, **Fertilize**, plant. Later research is paid in Sprout Seeds.
6. **Regrowth**: water withered ground, fertilize it, plant a **Grass Seed** (from a Greenhouse) and watch the grass spread. The **Bloom Sprinkler** (from an Irrigator kit) does the watering and fertilizing. **Salt** kills Blight that creeps too close.
7. **Upgrades**: Fast Belt, Geared Drill, Brick Furnace are crafted from the old building and built on top of it. Speed upgrades stack.
8. **Victory**: 300 Sprout Seeds.

**What I'd like to know:** does the cramped-then-open arc work? Is anything unclear (Underground Belts, Long Suction, regrowth)? How long did it take, and where did you wait?

## Level 2's world, as a preview (D73)

- You start in a **small pocket of good land** with a little iron, coal, stone and a pond. Withered ground closes in around it.
- A **creek** crosses the map nearby. **Copper** is on the far bank, in a small pocket of its own (no way across yet).
- **Salt** (white crystals) lies in a few deposits farther out.
- Bigger, **richer ore** lies farther away, mostly among withered ground.

**What I'd like to know:** does the start feel cramped (in a good way)? Is the creek easy to spot? Is there too much or too little withered ground?

## Playtest #4 tuning (D72)

- **Gold nights: 3 waves on night 1, 5 on night 2, 7 on night 3**, and so on, and each wave is a little bigger than the one before.
- **Research costs about 3× as much** (Cultivation 10, Victory 180), so a few Greenhouses won't carry you: the farm should matter now.

## Playtest #3 fixes (D71)

- **The Craft tab scrolls** (UP/DOWN), so Defense is reachable again.
- **The hotbar fills and empties itself.** Run out of a kit and its slot empties, leaving a faint outline; craft more and it comes back to the same slot. New kits take the first free slot. The **Hotbar tab** still lets you arrange it, and its grid shows only kits you have.
- **Harder threats.** Smoglings are tougher (5 health), hit twice as hard and are a bit faster. Angry Hearts attack sooner, more often and in bigger groups (3–5). **Gold nights bring 3 waves**, about a minute apart, of 6–7 Smoglings each on night 1, and more each night. Expect to need hedges and Pebble Throwers.

## The rules update (D68–D70), before Level 2

These are game-wide rules, tried out in Level 1 first:

- **The furnace and Greenhouse make nothing until you pick.** Press A on one, choose from its list (UP/DOWN, then A): Iron Plate for the furnace, Pip Seed for the Greenhouse. A "!" badge shows on one that's waiting. Switching hands anything loaded back to the Core.
- **Drills mine at the speed of the ore under them.** 4 ore tiles = 100%, 3 = 75%, 2 = 50%, 1 = 25%. **Ore far from the Core is richer** and sparkles: gold glints mean ×1.5, more glints ×2. The drill's ghost shows its speed before you place it, and its panel shows the details.
- **The Blight has rules now.** Every patch grows from its **Heart**. On Silver and Gold it spreads only from Blight still joined to its Heart, going for farmland before grass, and it **can't cross withered ground**.
- **Withered ground** (grey-brown, cracked) is what the Blight leaves when it dies back. It rims every Blight patch and appears more often the farther you go from the Core. Nothing can be built on it (except defences). Level 2 will let you regrow it.
- **Precision is a toggle:** tap L2 to turn it on or off.

**What I'd like to know:** do the furnace and Greenhouse lists feel natural or fiddly? Do the drill percentages make you place drills more carefully, or go looking for rich ore? Does withered ground read clearly?

## Hotbar tab and on-beat sounds (D67)

- **X → Hotbar tab** (tabs are now Items · Craft · Hotbar · Research): pick a building from ALL BUILDINGS with A, move to a slot on the BUILD BAR and press A to drop it. A on a slot picks it up to move it; Y clears a slot; B puts back what you're holding. The tool bar can be rearranged the same way.
- **Crafting-complete and hand-mining sounds land on the beat.** Hand-mining now pops one ore every 2 beats, in time with the music.

## A new world every run (D66)

- **Fixed:** every run had the same map on the Rotate, even with a typed seed. The map hash relied on number handling that differs on ARM. Now each seed should give its own world. **Please check:** start two runs and see whether they differ.
- **More variety:** every map rolls a landscape (meadow, lakeland, forest, river or rocky). Ore comes as blobs or veins, sometimes with extra patches further out, and boulders gather in clusters.
- **Sprig's tips** are back to full length, but there are 10 instead of 16.

## Playtest #2 fixes (D65)

- **Controls:** A interacts, B undoes. **Select** flips BUILD/TOOLS, **R2** toggles fast flight, B removes (no prompt; hold B and move to erase, also in precision mode). **L2/R2 work without rebinding** (buttons 16/17 are now defaults). If you rebound them, Settings → Controls → Reset all puts the new defaults in.
- **A harvests** ripe plants (no Harvest tool). **B on farmland un-tills it.**
- **No Goals panel.** Sprig's tips no longer assume the iron is next to the Core.
- **Irrigators** reach 2 tiles.
- **More bugs:** one shows up in view every 8–30 s, and they're bigger.
- **Menus slide up** and leave a gap around the screen: Settings → Menu margin (default 8%).
- **Facing:** bigger spouts, and arrows on a held machine show where it spits out (gold) and takes in (cream).

## Earlier: you start with nothing (D64)

Only 20 coal. Hand-mine iron ore (hold A on it), craft a Stone Furnace (X → Crafting → Y), put it with its spout against the Core, and **load it by hand** (A on it, then Y). Your first plates make your first drill. Sprig's tips walk you through it.

**What I'd like to know:** does the manual start feel like a satisfying climb, or a chore? How long until your first drill?

## New since the player-menu build: agriculture (D63, [AGRICULTURE.md](AGRICULTURE.md))

- **Seeds grow now.** A starting **Greenhouse** makes the first Pip Seeds (slower at night). The Fabricator makes kits only.
- **Cultivation** (5 seeds) unlocks the **tool bar (Select)**: Till, Water, Pip Seed. Paint them with A like belts.
- **Water**: a **Water Pump** next to the pond fills **pipes**. Pipes hold water like a long chest. Connect the Core to water by hand. **Underground pipes** pair up to 5 tiles apart (Irrigation).
- A Pip plant on wet farmland ripens in 60 s and gives 3 seeds; A picks it. **Irrigators** water farmland within 2 tiles; the **Harvester** picks and replants.
- **Seeds pay for defense:** Bramble Hedge kits cost seeds, Pebble Thrower kits plates + seeds.
- **B removes** (empty hand) and **fires the laser**.
- **Chests** open with A: send a stack or everything to the Core.
- **Sprig** has a new round portrait with expressions.
- **Bugs**: butterflies, beetles, bees by farms, fireflies at night.
- **Recipe lines** everywhere ("2 PLATE → 1 SEED · 4 S"), and the Fabricator picks recipes in the Crafting grid.
- **Silver/Gold:** the Blight now creeps under buildings (they wither), withers crops, and Smoglings eat ripe plants.

## What I'd most like to know

1. **Pacing.** How long did Bronze take you? The target is about 15 minutes with one full night. Was there a stretch where you were just waiting?
2. **Was it always clear what to do next?** Especially the jumps from "plates" to "Pip Seeds" to "research".
3. **Flight and building feel** with the D-pad: painting belts, rotating, copying, the precision cursor.
4. **Vacuum and spit:** do the suction and spit particles read well and feel satisfying? Are they too much?
5. **Music:** does the factory-as-ensemble come through as you fly between buildings? Do the snapped sound effects feel in time or laggy?
6. **Threats (Silver/Gold):** too gentle, too harsh, or right? Did the laser lock-on feel good? Did you use hedges and the Pebble Thrower?
7. **Smoothness:** Select + Y shows FPS. Note any stutter (especially at night or during a wave), plus heat and battery drain.
8. **Readability at 3x:** is everything legible? Try Settings → Pixel scale → 2X too.
9. **Saving:** put the device to sleep or press Home mid-game, then come back. Does Continue drop you where you were?
10. Anything that felt clunky or confusing, or anything you wanted to do but couldn't.

If the picture is sideways: Start → Settings → Screen rotation. If A/B are swapped: Settings → Swap A/B and X/Y.

**If a button does nothing: Settings → Controls.** Pick the action (D-pad and A, or just tap the row on the touchscreen), then press the button you want for it. It accepts anything the Rotate reports, including buttons Android doesn't recognise as gamepad buttons. Y resets one action; "Reset all to defaults" undoes everything. Settings → Input test shows what each button is bound to ("LAST: BUTTON 9 -> PRECISION"); a photo of it helps me fix the defaults.

## Known rough edges

- Levels 3–7 are locked or "coming soon".
- No map view yet (unbound for now, D65).
- Blight Hearts can't be destroyed in Level 1, and there's no healing yet (later levels).
- The performance overlay ignores the screen-rotation setting.
- Art and sounds are mine and placeholder-quality in places (O3).
- No underground belts or splitters yet, on purpose (I3).
