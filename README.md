# FactoryLite *(working title)*

A cozy **solarpunk factory-building game** made for **small retro handhelds**, first of all the Anbernic **RG Rotate** (720×720, D-pad, no sticks).
Inspired by **Factorio** (logistics depth, pollution) and **Mindustry** (smooth drone flight, sector campaign), drawn like a **GBA** game (**Golden Sun** × **Advance Wars**).

![Gameplay mockup: RG Rotate at 3x](docs/concept/mockup_rotate_3x.png)

> **Status:** planning and concept art. No game code yet. The engine will be LÖVE2D (Lua).
> **Note:** the scope was reworked in discussion (7-level campaign with Bronze/Silver/Gold medals, Sandbox, rail deferred). [docs/DECISIONS.md](docs/DECISIONS.md) is the source of truth. GDD, roadmap and controls docs get rewritten to match once the open Level 1 questions are settled.

## Design docs

| Doc | What's in it |
|-----|--------------|
| [docs/GDD.md](docs/GDD.md) | Game design: pillars, modes, drone, items, buildings, logistics, power/fluids/rail, the Blight, research, campaign, Endless Wilds |
| [docs/CONTROLS_UX.md](docs/CONTROLS_UX.md) | Button map, the smooth flight model, building interactions, HUD & menus, touch |
| [docs/ART.md](docs/ART.md) | Palette, scaling, sprite rules, animation, lighting, concept art index |
| [docs/TECH.md](docs/TECH.md) | Engine choice, performance budgets, architecture, simulation design, saves, CI |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Milestones M0–M7 and the playtest loop |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Every decision made so far, proposals awaiting approval, open questions |

## Concept art

| | |
|---|---|
| ![2x](docs/concept/mockup_rotate_2x.png) | ![4:3](docs/concept/mockup_4x3_2x.png) |
| ![Start-up screen](docs/concept/mockup_startup.png) | ![Level select](docs/concept/mockup_level_select.png) |
| ![Build menu](docs/concept/mockup_build_menu.png) | ![Night](docs/concept/mockup_night.png) |
| ![Aim mode](docs/concept/mockup_aim.png) | ![Style options](docs/concept/style_compare.png) |

Also see [sprites](docs/concept/sprites.png), the [palette](docs/concept/palette.png), [name ideas](docs/concept/name_ideas.png).

Regenerate all concept art (needs Python 3 + Pillow + NumPy):

```bash
make concept
```
