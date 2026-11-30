# Dialogue style guide

Drawn from your rewrite of Level 0 (commit f4d6bb5). Use it for every new line,
and when revising old ones. Where the files are and how to edit them:
[EDITING_DIALOGUE.md](EDITING_DIALOGUE.md).

## 1. Each voice has one job

| Voice | Job | Says | Never |
|---|---|---|---|
| **Directive** `[directive]` | Teaches. Rules and controls. | Imperatives: *"Use the D-pad to move around."* | Jokes, feelings, story, chatter |
| **Sprig** (mood tags) | Reacts. Notices, wonders, celebrates. | First person, short: *"How do I get the ore from the drill to the furnace?"* | Instructions, controls, costs, numbers to hit |
| **Archivist** `[archivist]` | Story (from Level 1 on). | | Controls (that's the Directive's) |

Before → after (yours):
- Sprig: *"Sixteen plates! Enough for a Burner Drill and some conveyor belts."* → *"Twenty plates! I bet I could use these for something."* (the Directive says what to craft)
- Sprig: *"See the pale blue rocks to the east? That's iron!"* → *"Now it needs something to smelt. My scans say there's iron to the east."*

## 2. Sprig says "I", and sounds like a little robot

Sprig is the player: *"How do **I** get the ore…"*, *"**I** did it!"*, *"**I've** automated iron plates!"*. Not "we".
A little machine flavour is welcome: *"Initiating systems test."*, *"My scans say…"*.

## 3. The Directive teaches in two beats: the rule, then the task

1. **The rule:** how something works, in general. *"Hold A on a boulder to mine it."*, *"Use Conveyor Belts to move items from one place to another."*
2. **The task:** what to do now, which matches the goal. *"Mine 10 stone."*, *"Use a conveyor belt to transport the iron ore from the Burner Drill to the Stone Furnace."*

## 4. One idea per line

Split a line that teaches two things.
- *"Kits wait in the hotbar at the bottom. Pick one with L1 and R1, then press A to place it. Y turns it."* →
  *"Building Kits appear in the Hotbar. Scroll through the Hotbar with L1 and R1."* / *"Press A to place buildings."*
- *"Two more tools: B removes a building… L2 turns on a precision cursor…"* →
  *"Press B on a building to remove it."* / *"Press L2 to toggle precision building."*

## 5. Control first, in the same words every time

- Start with the button: **"Press A…"**, **"Hold A…"**, **"Use R2…"**, **"Press Y on a building to rotate it."**
- The same action is always taught with the same sentence (both "facing the wrong way" hints use exactly *"Press Y on a building to rotate it."*).

## 6. Say only what the player needs right now

Cut anything the screen already shows or the player will find out by doing:
- **costs** (the Craft menu shows them): ~~"A Burner Drill costs 8 plates, a conveyor belt 1."~~, ~~"Each costs 6 plates and 4 stone."~~
- **side notes**: ~~"What you mine goes straight into the Core. The top bar shows what's in the Core."~~, ~~"We have a little."~~
- **motivation the next step gives anyway**: the "That sure was tedious…" reaction went; the next step automates it.
- **extra detail in a hint**: *"The belt has to end at the furnace's back."* (not "…the side opposite its spout, pointing into it").

## 7. Goals name the outcome, not the button

The goal panel says **what** to achieve; the dialogue says **how**.
- *"Mine 10 stone (hold A on a boulder)"* → *"Mine 10 stone"*
- *"Load the furnace (A on it, then Y)"* → *"Smelt iron ore"*
- *"Paint a belt from the drill to the furnace's back"* → *"Transport the iron ore"*
- *"Set the Greenhouses to Pip Seed (A on each)"* → *"Grow Pip Seeds"*

## 8. Fix hints: Sprig spots the problem, the Directive gives the fix

- `[worried]` Sprig names what's wrong: *"Hmm, the Stone Furnace isn't pointing into the Core."*
- `[directive]` gives the quickest fix, fixing in place before rebuilding (rotate with Y rather than remove with B and place again).

## 9. Plain words, game names

- Machines **suck items in at their back and push them out of their front**; things point **into** the Core.
- Call things by their in-game names, capitalized like the game does: Stone Furnace, Burner Drill, Greenhouse, Hotbar, Building Kits.

## 10. The tutorial has no story

Level 0 ends on the player's success (*"I did it! I think I'm ready."*), not on lore. The story starts in Level 1.

## Still to decide

- **Common nouns:** your lines use both "Conveyor Belts" and "conveyor belt", and both "Victory" and "victory". Which way should they go?
- **Numbers:** round numbers (20 stone, 20 plates) read well. Should that be the rule?
