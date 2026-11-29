# Roadmap

We build **one campaign level at a time** (D27):

```
Build level → you playtest on the RG Rotate → refine until it feels good & polished → next level
```

The first playtest build arrives **when Level 1 is complete**, not before, since moving files onto the Rotate is tedious. Between playtests I'll send screenshots and short GIFs from the desktop build so you can follow along and steer without sideloading anything. No dates: this is a personal project you'll tinker with forever (D15).

---

## Level 1, "First Light" ([spec](levels/LEVEL_01.md))

Level 1 contains most of the game's foundations, so it's the biggest step. I'll work through these internal stages (not separate playtests), with screenshots or GIFs as they land. The **Shell** (menus, saving, settings) comes right after the World, so everything after it is built inside the real game flow.

| Stage | What gets built |
|-------|-----------------|
| **1. Foundation** ✅ | LÖVE project, CI producing the APK + .love, resolution manager (3x default, D34), input layer (Nintendo layout), headless test runner |
| **2. Flight** ✅ | Drone flight model, soft snap, camera look-ahead, sub-pixel scrolling, precision cursor. All tunables exposed in a debug menu |
| **3. World** ✅ | Seeded generator with Level 1 guarantees, terrain baker, ore, water, Blight patches, trees; **day/night cycle** and night lighting |
| **4. Shell** ✅ | Start-up screen, level select with medals and seeds, save / autosave / Continue, settings (build range, scale), Goals panel |
| **5. Building** ✅ | Kits in the Core, build menu with kit counts and **hand-craft queue (1 s/kit)**, hotbar, placement, paint, rotate, pipette, deconstruct → kit, build-range ring |
| **6. Factory** ✅ | Transport-line belts, junctions, burner drill, stone furnace, Fabricator (Pip Seeds + kits), **vacuum suction with strong particles**, spout output, **fuel from the Core**, hand-mining, status badges |
| **7. Research** ✅ | Seed Library, research menu, Level 1 tree (Hedges, Pebble Thrower, Drone Tune-up), **Victory → level complete** |
| **8. Threats** ✅ | Smog, Creeping Blight (Silver), Blight Heart + **Night Waves** (Gold), Smoglings, **drone laser lock-on**, Bramble Hedge, Pebble Thrower |
| **9. Polish** ✅ | Tuning to the spec's pacing (~15 min, one full night), SFX placeholders, performance check |

➡️ **Playtest build #1** (APK). Then we refine Level 1 together until it feels good and polished.

**After playtest #1 (D61):** HUD research bar, iron-ore furnace kit and readable stone, Sprig's guidance, inventory, down-right build cursor, lamps, hidden locked items, a longer soundtrack with a night arrangement and 5 variants. Underground belts and splitters are saved for a later level (I3).

**Agriculture (D63, [AGRICULTURE.md](AGRICULTURE.md)):** Greenhouse, farming with tools on a second hotbar, water pumps and pipes (and underground pipes), Irrigator, Harvester, seed-paid defenses, Blight creeping under buildings, chests you can open, ambient bugs, Sprig's portraits. Next playtest: pacing of the new seed economy.

## Level 2, "Copper Creek" ([spec](levels/LEVEL_02.md), approved: D70)

Growth: a cramped start ringed by withered ground → Underground Belts and Splitters across the creek to copper → gears → Fertilizer (two ingredients) and Long Suction → Sprout Seeds → the Stone Crusher, Grass Seeds and **regrowing withered ground** → room to scale → higher-tier buildings and stackable upgrades → research at volume → Victory. Costs scale fast.
Salt kills Blight that comes too close. **Steps 2 and 3 are built** (D73 world, D74 content): ready for its first playtest. Build order: **(1)** the general rules in Level 1 first (machine selectors, drill ore quality D69, Hearts and withered ground D68), then a playtest; **(2)** Level 2's world; **(3)** Level 2's content in stages.

## Levels 3–7 (tentative, each designed when we reach it)

| Level | Likely focus |
|-------|--------------|
| 3 | Electricity: generator, poles, electric drill, **solar + batteries vs. night** |
| 4 | Fluids & bio: pumps, greenhouses, lifewater, **healing the Blight** |
| 5 | Clean replacements (kiln, bio-filter), smog control, stronger defenses |
| 6 | Sun tier, **Reach 3**, advanced chains; rail if it's needed here (D12) |
| 7 | The finale: **"Awaken The World Tree"** |

The level count can change to fit the progression (D41).

## Sandbox (timing open)

**Built early (D77)** so new content can be tested without replaying the campaign: a setup screen with world, threat and start options, an open map with every ore, research-it or all-unlocked, and normal, generous or infinite resources. Still to come: continents with their World Trees (O12) as the long-term goal, and each new level's content joining it.

## Later / someday

Rail (when a level needs it), blueprints (O5), music & SFX (O2), story depth (O4), final name (O1), Linux CFW handhelds (D1).

---

## What I need from you at each playtest

1. Install the APK on the Rotate.
2. Play the level (Bronze first; Silver and Gold if you're curious).
3. Tell me what felt good, what felt clunky, what was unreadable, and what you wanted to do but couldn't.
