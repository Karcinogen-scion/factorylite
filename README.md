# Sprout & Sprocket

A cozy **solarpunk factory-building game** made for **small retro handhelds**, first of all the Anbernic **RG Rotate** (720×720, D-pad, no sticks).
Inspired by **Factorio** (logistics depth, pollution) and **Mindustry** (smooth drone flight), drawn like a **GBA** game (**Golden Sun** × **Advance Wars**).

![Gameplay mockup: RG Rotate at 3x](docs/concept/mockup_rotate_3x.png)

> **Status:** design complete for Level 1; building it next. Engine: LÖVE2D (Lua). Target: the RG Rotate (Android), with desktop for testing.

**The game in one breath:** fly a little seed-drone, build factories where machines *vacuum* items off belts and spit out products, craft Science Seeds to research **Victory**, and climb a ladder of levels that each start from zero and run a little further. Every level can be played for a Bronze (Peaceful), Silver (Creeping Blight) or Gold (Creeping + Night Waves) medal. The finale: **Awaken The World Tree**.

## Design docs

| Doc | What's in it |
|-----|--------------|
| [docs/GDD.md](docs/GDD.md) | Game design: campaign ladder & medals, Sandbox, day/night, the Blight, drone, kits, vacuum machines, research, level ladder |
| [docs/levels/LEVEL_01.md](docs/levels/LEVEL_01.md) | Level 1 "First Light": the full, approved spec |
| [docs/CONTROLS_UX.md](docs/CONTROLS_UX.md) | Button map, flight model, building, laser lock-on, menus, HUD, touch |
| [docs/ART.md](docs/ART.md) | Palette, scaling, sprite rules, animation, lighting, concept art index |
| [docs/TECH.md](docs/TECH.md) | Engine, budgets, architecture, suction/kit simulation, level generation, saves, CI |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Level-by-level plan: Level 1's build stages, then playtest → refine → next level |
| [docs/MUSIC.md](docs/MUSIC.md) | Music direction, the factory-as-ensemble design, instrument mapping |
| [docs/PLAYTEST.md](docs/PLAYTEST.md) | How to install the APK on the RG Rotate, controls, and what to look for |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Every decision made so far, proposals awaiting approval, open questions |

## Concept art

| | |
|---|---|
| ![2x](docs/concept/mockup_rotate_2x.png) | ![4:3](docs/concept/mockup_4x3_2x.png) |
| ![Start-up screen](docs/concept/mockup_startup.png) | ![Level select](docs/concept/mockup_level_select.png) |
| ![Build menu](docs/concept/mockup_build_menu.png) | ![Night](docs/concept/mockup_night.png) |
| ![Research](docs/concept/mockup_research.png) | ![Vacuum machines](docs/concept/vacuum_particles.gif) |
| ![Aim mode](docs/concept/mockup_aim.png) | ![Two-ingredient options](docs/concept/two_input_options.png) |

Also see [sprites](docs/concept/sprites.png), the [palette](docs/concept/palette.png), [style options](docs/concept/style_compare.png) and [name ideas](docs/concept/name_ideas.png).

Regenerate all concept art (needs Python 3 + Pillow + NumPy):

```bash
make concept
```

## Building & running

| Command | What it does |
|---------|--------------|
| `make run` | Run the game on desktop (needs [LÖVE 11.5](https://love2d.org)) |
| `make test` | Headless tests (needs LuaJIT) |
| `make love` | Package `build/factorylite.love` (internal names keep the old working title, so saves carry over) |
| `make assets` | Regenerate palette, fonts and Android icons from `tools/concept_art` |

**Desktop keys:** arrows = D-pad, X = A, Z = B, S = X, A = Y, Q/W = L1/R1, 1/2 = L2/R2, Enter = Start, Right Shift = Select.

**RG Rotate:** every push builds a debug-signed APK in GitHub Actions (the `sprout-and-sprocket-apk` artifact on the run's page), ready to sideload. See [docs/TECH.md](docs/TECH.md) §10.

## Credits

- Sequenced music samples: **MuseScore General** SoundFont by S. Christian Collins (MIT; parts CC0/PD),
  based on Fluid (R3) by Frank Wen (MIT).
- Recorded music loops: **Fluid (R3) GM** SoundFont by Frank Wen (MIT).
