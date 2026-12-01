# Roadmap

We build **one level at a time** (D27):

```
Build → you playtest on the RG Rotate → refine until it feels good and polished → next
```

Every push builds an APK (GitHub Actions, `sprout-and-sprocket-apk`). No dates: this is a personal project you'll tinker with forever (D15).

---

## Where we are

**The overhaul is built** ([CONCEPT.md](CONCEPT.md), D79–D98). Everything below plays the new way: Victory Points, Nature Samples researched in the Core, ruins and Landmarks, one set of rules for every level.

| Part | State |
|---|---|
| **Foundations** (engine, flight, world generation, menus and saving, building, factory, threats) | Built in Level 1's stages 1–9; refined over six playtests |
| **Level 0, "Wake Up"** ([spec](levels/LEVEL_00.md)) | Scripted tutorial; dialogue rewritten by you (D94–D96) |
| **Level 1, "First Light"** ([spec](levels/LEVEL_01.md)) | Rebuilt for the overhaul (D80); Old Water Wheel, Old Greenhouse, Old Observatory, World Tree Sapling |
| **Level 2, "Copper Creek"** ([spec](levels/LEVEL_02.md)) | Rebuilt (D85); copper, regrowth, power, the Apothecary and Remedies, Old Fountain |
| **Freeplay** | Every Level 1–2 system on a custom map, scored with Victory Points (D93) |
| **Systems added in the overhaul** | Power (D89), weather (D90), flowers, dye and decorations (D91), Beehives, Landmarks, Story Journal (D92), non-square buildings (D98) |
| **Writing** | Normal capitalization; dialogue style guide; Levels 0–2 in the new style (D94–D97) |
| **Music** | Played note by note from recorded instruments (MuseScore General); 16 layers; night slower and simpler with a choir; minor key near the Blight; weather and Smogling layers; stingers (D99–D102, [MUSIC.md](MUSIC.md)) |
| **Story** | The story bible ([STORY.md](STORY.md), D103); journal pages in the game; Levels 1–2 written as Act I |

## Next

1. **Playtest the whole overhaul** on the Rotate. What to look for: [PLAYTEST.md](PLAYTEST.md) (newest notes first).
2. **Refine** from what you find: balance (Victory Point targets, costs, timings), readability, controls.
3. **Design Level 3** together, before building it (§ below).

## Later levels (to design together)

Story Mode **may be shorter than 7 levels** (your note); it depends on how much content and story there is. The
story is planned in **three acts** ([STORY.md](STORY.md) §6): Act I (Levels 1–2) is built; Acts II and III and the
ending get however many levels there turn out to be. The finale stays **"Awaken the World Tree"**, and the ending is
B: a world restored and waiting for people, and the Archivist's first reply.

Each new level brings, by the overhaul's pattern:
- a **new need** (its seed) and a **new intermediate**, which make its **Nature Sample**;
- new ruins with their bonuses and **journal pages**, and a **Landmark** that carries the story;
- new research, its own Endless Research and Victory Point target.

**Level 3 stays sparse on story** (D106): Level 2 introduces a lot, so Level 3 lets it sink in. The research into
using the Blight comes in **Level 4 at the earliest**.

The story asks for, in Acts II–III:
- drone shells shaped like Sprig, a ruin already half restored, pages with missing lines;
- the engineer's pages and other Sprigs' logs (the twist);
- **using the Blight** to rebalance the air: calmed Hearts as carbon stores, Blight tech (idea I1), and the moment the player realizes the Hearts they killed didn't have to die (D104).

Ideas not yet used, to draw from:
- **solar power** and night;
- fluids and bio (lifewater);
- clean replacements (kiln, bio-filter);
- **Reach 3**;
- rail (D12);
- the Signal Tower and Tram Station ruins;
- Glass, Circuit, Motor;
- a Horticulture Tower.

## Freeplay

Built (D77, D93). Each new level's content joins it. Still open: a fixed set of continents with a World Tree each, or an endless world (O12).

## Later / someday

Inventory and hotbar management (parked by you), blueprints (O5), final name (O1), Linux CFW handhelds (D1). The story's open questions are in [STORY.md](STORY.md) §8.

---

## What I need from you at each playtest

1. Install the APK on the Rotate.
2. Play (Level 0 if it changed, then Level 1 and 2, or Freeplay).
3. Tell me what felt good, what felt clunky, what was unreadable, and what you wanted to do but couldn't.
