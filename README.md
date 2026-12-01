# Sprout & Sprocket

A cozy **solarpunk factory-building game** made for **small retro handhelds**, first of all the Anbernic **RG Rotate** (720×720, D-pad, no sticks).
Inspired by **Factorio** (logistics depth, pollution) and **Mindustry** (smooth drone flight), drawn like a **GBA** game (**Golden Sun** × **Advance Wars**).

![Gameplay mockup: RG Rotate at 3x](docs/concept/mockup_rotate_3x.png)

> **Status:** Levels 0–2 and Freeplay are playable, after the overhaul (Victory Points, ruins and Landmarks,
> power, weather, farming, decorations, a new soundtrack and the story's first act). Engine: LÖVE 11.5 (Lua).
> Target: the RG Rotate (Android), with desktop for testing. Next: playtest, refine, then design the next levels.

## Synopsis

Far in the future, people tried one last quick fix for the sky they'd ruined: an organism built to eat carbon,
hardened so the poisoned fields couldn't kill it. It worked, and then it never stopped. It ate the smoke, then the
fields, then the soil itself. The survivors called it **the Blight**, and left.

**Sprig** wakes in a Seed Vault in an empty valley. She's a little seed-drone, made by something called the **Tree
of Life** project, and she loves growing things. The Vault's AI, **the Archivist**, tells her what to do and not much
else. So she gets to work: mining, belting, smelting, building a factory that starts out smoky and grows clean,
powered by water and wind, full of gardens, flowers and bees. She restores the valley's old ruins, and in each she
finds a page from someone who was there: a scientist proud of a trial, a miller glad of a blue sky, a note left in a
fountain on the way south.

The pages don't agree with the cozy picture. Someone built the Blight. The World Trees that held the land went dark.
And somewhere in the Archivist's records is the answer to the question Sprig keeps asking: where did everyone go?

How you play is up to you: every level is won with **Victory Points**, earned by research, restoring ruins, healing
the land, making it beautiful, defending it or exploring. At the end of the road: **Awaken the World Tree**.

## Design docs

| Doc | What's in it |
|-----|--------------|
| [docs/GDD.md](docs/GDD.md) | The game as it is now: modes, difficulty, the Blight, the drone, building, machines, research, buildings |
| [docs/CONCEPT.md](docs/CONCEPT.md) | The overhaul in detail: Victory Points, Nature Samples, ruins, Landmarks, power, weather, decorations, sizes |
| [docs/STORY.md](docs/STORY.md) | The story bible: the true history, the cast, journal pages, the three acts, the ending |
| [docs/levels/](docs/levels/) | Level 0 (tutorial), Level 1 "First Light", Level 2 "Copper Creek" |
| [docs/AGRICULTURE.md](docs/AGRICULTURE.md) | Farming: seeds, Greenhouses, tilling, water, harvesting |
| [docs/MUSIC.md](docs/MUSIC.md) | The adaptive soundtrack: layers, night, the minor key, weather, stingers, how it's made |
| [docs/DIALOGUE_STYLE.md](docs/DIALOGUE_STYLE.md) | How dialogue and journal pages are written |
| [docs/EDITING_DIALOGUE.md](docs/EDITING_DIALOGUE.md) | Where the words live and how to edit them |
| [docs/CONTROLS_UX.md](docs/CONTROLS_UX.md) | Button map, flight, building, laser, menus, HUD |
| [docs/ART.md](docs/ART.md) | Palette, scaling, sprite rules, animation, lighting |
| [docs/TECH.md](docs/TECH.md) | Engine, budgets, architecture, simulation, saves, CI |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Where we are and what's next |
| [docs/PLAYTEST.md](docs/PLAYTEST.md) | Installing the APK on the RG Rotate, controls, what to look for |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Every decision so far, ideas, open questions |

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
| `python3 tools/music/compose.py && python3 tools/music/sampler.py` | Rebuild the music (needs FluidSynth and MuseScore General; see [docs/MUSIC.md](docs/MUSIC.md)) |

**Desktop keys:** arrows = D-pad, X = A, Z = B, S = X, A = Y, Q/W = L1/R1, 1/2 = L2/R2, Enter = Start, Right Shift = Select.

**RG Rotate:** every push builds a debug-signed APK in GitHub Actions (the `sprout-and-sprocket-apk` artifact on the run's page), ready to sideload. See [docs/TECH.md](docs/TECH.md) §10.

## Credits

- Music samples (`assets/music/samples`): recorded from the **MuseScore General** SoundFont by
  S. Christian Collins (MIT; parts CC0/PD), based on Fluid (R3) by Frank Wen (MIT).
