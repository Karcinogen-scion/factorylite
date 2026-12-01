# Dialogue style guide

Drawn from your rewrite of Level 0 (commit f4d6bb5). Use it for every new line,
and when revising old ones. Where the files are and how to edit them:
[EDITING_DIALOGUE.md](EDITING_DIALOGUE.md).

## Who Sprig is

**Sprig is a friendly AI who knows she's a robot.** She's like a person: warm,
curious, excited, sometimes worried. **The Directive is the robotic part of her**:
built-in knowledge she calls on when she needs it, the way an AI assistant uses a
skill. When the Directive speaks, it's Sprig looking something up inside herself.

**We play as Sprig**, so the game is told from her point of view: her lines are in
the first person.

**She's never excited about killing** (D104). Killing a Heart is a bad thing, even while she believes she's the
hero: *"So I can kill the Hearts."*, with no exclamation mark and no excited or happy face. She can be glad the
land grows back.

**She doesn't know the story** (D103, [STORY.md](STORY.md)): not the history, not the other Sprigs, not that
the Directive is what makes her love growing things. Write her as unaware: warm, curious, a step behind the
player.

## 1. Each voice has one job

| Voice | Job | Says | Never |
|---|---|---|---|
| **Directive** `[directive]` | Sprig's built-in know-how: rules and controls. | Imperatives: *"Use the D-pad to move around."* | Jokes, feelings, story, chatter |
| **Sprig** (mood tags) | Reacts as herself: notices, wonders, celebrates. | First person, short: *"How do I get the Iron Ore from the drill to the furnace?"* | Instructions, controls, costs, numbers to hit (she leaves those to the Directive) |
| **Archivist** `[archivist]` | The Vault's AI (from Level 1 on): what to do now, the targets, what it logs. Cold, calculating, not evil: just a machine (D103, D105). **Always calls her "Sprig Drone"**, never just "Sprig". | Short, flat sentences: *"Begin, Sprig Drone."*, *"Logging it."*, *"That record is not available to you."*, *"The data gathered is useful."* | Warmth, jokes, controls, **explaining the history** (the pages show it) |
| **Experiment log** `[log:DATE]` | A lost Sprig Drone's log (D105), on a dark screen. | A voice exactly like Sprig's: cheerful, curious, numbered experiments. Stops mid-sentence. | Explaining what happened to it |
| **Journal page** `[page:DATE]` | The story, in pieces: one person's journal or letter, on one day (D103). | First person, plain, personal. 2–4 short sentences. Writers count "Year 3 after release". | Names (Sprig's scans can't read them, and nobody in a page is named), explaining what the player should feel |

Before → after (yours):
- Sprig: *"Sixteen plates! Enough for a Burner Drill and some conveyor belts."* → *"Twenty plates! I bet I could use these for something."* (the Directive says what to craft)
- Sprig: *"See the pale blue rocks to the east? That's iron!"* → *"Now it needs something to smelt. My scans say there's iron to the east."*

## 2. Sprig says "I", and knows what she is

Sprig is the player, so she says "I", not "we": *"How do **I** get the ore…"*, *"**I** did it!"*, *"**I've** automated Iron Plates!"*.
She's a person who happens to be a robot, and she knows it: *"Initiating systems test."*, *"My scans say…"* are her
talking about herself, not a machine voice. The cold, exact voice belongs to the Directive.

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

## 6b. Don't talk down: no selling the instruction

Give the instruction and stop. Don't add a sentence telling the player why it's a good idea or what they'll gain;
they can see it for themselves, and it reads as talking down to them.
- ~~"Place a Burner Drill on Coal and use a Conveyor Belt to carry it into the Core. **Then it never runs out.**"~~
- ~~"**Then it keeps itself topped up. One less thing to do by hand!**"~~
- ~~"A Fabricator fed by belts **saves a lot of crafting**."~~

A plain rule is fine ("An Electric Drill runs on power instead of Coal."): it says how something works, not why
the player should be pleased about it.

## 7. Goals name the outcome, not the button

The goal panel says **what** to achieve; the dialogue says **how**.
- *"Mine 10 stone (hold A on a boulder)"* → *"Mine 10 stone"*
- *"Load the furnace (A on it, then Y)"* → *"Smelt iron ore"*
- *"Paint a belt from the drill to the furnace's back"* → *"Transport the iron ore"*
- *"Set the Greenhouses to Pip Seed (A on each)"* → *"Grow Pip Seeds"*

## 8. Fix hints: Sprig spots the problem, the Directive gives the fix

- `[worried]` Sprig names what's wrong: *"Hmm, the Stone Furnace isn't pointing into the Core."*
- `[directive]` gives the quickest fix, fixing in place before rebuilding (rotate with Y rather than remove with B and place again).

## 9. Plain words, and capitals for things in the game

- Machines **suck items in at their back and push them out of their front**; things point **into** the Core.
- **If it's a thing in the game, capitalize its name**: buildings, items, resources, tools, places (Conveyor Belts,
  Burner Drill, Stone Furnace, Iron Ore, Copper, Pip Seeds, Hotbar, the Core).
- **A general word stays lower case**, even when it refers to game things, because nothing in the game is
  named just that: drill, furnace, belt, machine, seeds.
  - *"I should use a drill to mine Copper."*
  - *"I should use an Electric Drill to mine Copper."*
- Plurals keep the capital: Conveyor Belts, Pip Seeds.
- **No "Kit"** (playtest: it confused people). A crafted building is just called by its name: "Craft a Stone
  Furnace", "Crafted buildings appear in the Hotbar".
- Tags stay lower case: `[directive]`, `[archivist]`, `[curious]`.

## 9b. Journal pages: show, don't tell (D103)

The full rules are in [STORY.md](STORY.md) §4. In short:
- A page is **one person on one day**, writing for themselves. The history comes out sideways:
  *"Strain Nine cleared the sealed room of carbon in four hours. Someone opened champagne."*, not *"We made an organism."*
- **They don't know the ending.** Let the player feel the dread.
- **No names**, ever. The Directive's scan says so: *"Document scanned. Name unreadable."* A letterhead or place can
  be readable.
- **The date** goes on the tag: `[page:14 March 2131]`. A long page splits into several `[page:...]` lines with the
  same date.
- **Sprig reacts after**, cheerfully and often wrongly: *"Strain Nine? It cleaned the air? That sounds like a helpful plant!"*
- **The Archivist** may add one cold line, or a refusal. It never explains.

## 10. The tutorial has no story

Level 0 ends on the player's success (*"I did it! I think I'm ready."*), not on lore. The story starts in Level 1.

## Numbers

Use whatever amounts feel good to play; there's no rule.
