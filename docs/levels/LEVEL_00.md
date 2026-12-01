# Level 0: "Wake Up" (the tutorial)

> Built (D79, D94–D96). Data: `data/levels/level00.lua`. Script runner: `src/game/script.lua`. Test: `tests/test_tutorial.lua`.

- **On the Story Mode level select** as "Tutorial", before Level 1. New players start with it selected; anyone can
  skip it, and Level 1 never needs it.
- **Fully scripted, on a hand-made 28×20 map:** the same every time. No threats, no night, no weather, **no story**
  (the story starts in Level 1, D95). One research node, Victory, ends it.
- **Sprig and the Directive** (D95): Sprig reacts in the first person; the Directive teaches, rule then task, in the
  same words every time. Style: [DIALOGUE_STYLE.md](../DIALOGUE_STYLE.md).
- **Teaching:** every step waits for the player to *do* the thing. Ghost outlines show where to place machines,
  bobbing arrows what to mine, a dotted path where to paint the belt. The Objectives panel shows only the current step.

## Steps

| # | Goal | Done when |
|---|------|-----------|
| 1 | Fly around | flown far enough |
| 2 | Try fast flight (R2) | fast flight used |
| 3 | Mine 10 Stone | 10 Stone mined by hand |
| 4 | Craft a Stone Furnace | crafted |
| 5 | Place the Stone Furnace next to the Core, spout into it | placed |
| 6 | Mine 20 Iron Ore | mined by hand |
| 7 | Smelt Iron Ore (A on the furnace, pick Iron Plate, load it) | it's working (re-checks the spout) |
| 8 | Make 20 Iron Plates | in the Core |
| 9 | Craft a Burner Drill and Conveyor Belts | crafted |
| 10 | Place the drill on the Iron | on ore |
| 11 | Transport the Iron Ore (paint a belt to the furnace's back) | the furnace pulls one in |
| 12 | Automatically smelt 4 plates | 4 more plates |
| 13 | Place 3 Greenhouses (3×3), spouts into the Core | three spouts touch the Core |
| 14 | Grow Pip Seeds | all three set |
| 15 | Queue Victory (X, Research tab) | queued |
| 16 | Research Victory: the Core spends 30 Pip Seeds, one a second | researched |

Then the **Tutorial Complete** card offers Level 1, the level select, or keep flying.

## Reactions (each fires once, at most)

| When | What |
|------|------|
| First stone | Sprig reacts |
| Furnace placed with its spout away from the Core | Sprig spots it; the Directive: Y on a building rotates it |
| A building turned away later on | the same, during steps 6–12 |
| Out of Coal (any step after the furnace) | the Directive: automate Coal with a drill and a belt into the Core |
| Out of ore while making plates | mine more, then load the furnace |
| A Greenhouse's spout away from the Core | rotate it |
| Drill placed off the ore | a drill only works on ore |
| A belt that ends at the wrong side | the belt must end at the furnace's back |
