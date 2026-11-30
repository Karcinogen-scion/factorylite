# Level 0: "Wake Up" (the tutorial)

> Built (D79). Data: `data/levels/level00.lua`. Script runner: `src/game/script.lua`. Test: `tests/test_tutorial.lua`.

- **On the Story Mode level select** as "TUTORIAL", before Level 1. New players start with it selected; anyone can skip it, and Level 1 never needs it.
- **Fully scripted, on a hand-made 28×20 map:** it plays out the same way every time. No threats, no night, no research, no story (the story starts in Level 1).
- **Sprig and the Directive:**
  - Sprig is bubbly.
  - Her pre-programmed **Directive** cuts in to explain rules. Its portrait is a warning triangle and its name tag is red.
- **Teaching:** menus are taught by dialogue; every step waits for the player to *do* the thing.
- **Guidance on the map:** ghost outlines show where to place machines, bobbing arrows show what to mine, and a dotted path shows where to paint the belt.
- **The Goals panel** shows only the current step.

## Steps

| # | Goal | Done when |
|---|------|-----------|
| 1 | Fly around (D-pad; R2 fast flight) | flown 220 px |
| 2 | Mine 10 stone (hold A on a boulder) | 10 stone mined by hand |
| 3 | Craft a Stone Furnace (X, then Y) | a furnace kit owned |
| 4 | Place the furnace, spout into the Core (outline at 9,8 facing west) | a furnace whose spout touches the Core |
| 5 | Mine 20 iron ore | 20 iron ore mined by hand |
| 6 | Load the furnace (A on it, pick Iron Plate, Y) | it has ore or is working |
| 7 | Make 16 iron plates (reload by hand) | 16 plates in the Core |
| 8 | Craft a Burner Drill and 6 conveyor belts | owned |
| 9 | Place the drill on the iron (outline at 16,8 facing west) | a drill on ore |
| 10 | Paint a belt from the drill to the furnace's back (path 15,8 → 11,8) | the furnace's intake pulls in an item |
| 11 | Let it make 10 plates on its own | 10 more plates in the Core |

Then the **Tutorial Complete** card offers Level 1, the level select, or keep flying.

## Reactions (each fires once, at most)

| When | Who | What |
|------|-----|------|
| First stone | Sprig | "Oof, heavy! Nine more." |
| Furnace placed with its spout away from the Core | Sprig, Directive | B removes it, Y turns it |
| First iron plate | Sprig | "That sure was tedious. Maybe I can use a drill and conveyor belts to automate it." |
| Furnace sits empty | Sprig, Directive | mine more, then A + Y to reload |
| Drill placed off the ore | Directive | a drill only works on ore |
| Belt down for 14 s and nothing gets in | Sprig, Directive | the belt must end at the furnace's back |
