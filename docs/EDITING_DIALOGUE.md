# Editing the dialogue yourself

All the game's dialogue is plain text in a handful of data files. You can rewrite
any line without touching the game code.

## Where each piece of dialogue lives

| What | File | Look for |
|---|---|---|
| **Tutorial (Level 0):** everything Sprig and the Directive say | `data/levels/level00.lua` | each step's `say = { ... }` (when the step starts) and `done = { ... }` (when it's finished); the `reactions` list near the bottom (one-off comments, e.g. "its spout isn't pointing at the Core") |
| **Tutorial goal text** (top-left panel) | `data/levels/level00.lua` | each step's `goal = "..."` |
| **Level 1 / Level 2 opening scene** | `data/levels/level01.lua`, `level02.lua` | `opening = { ... }` |
| **Sprig's tips in Levels 1 and 2** | same files | each goal's `tip = { ... }` |
| **Experiment logs** from lost Sprig Drones (D105) | `data/journal.lua` | `logs = { ... }`; where the drones lie: each level's `map.corpses`; finding one and asking the Archivist: `corpse_seen`, `corpse_ask` in `data/dialogue.lua` |
| **Journal pages** (found when a ruin or Landmark is restored, D103) | `data/journal.lua` | each page in `pages = { ... }` (its `date`, `title` and `lines`); `levels` says which page each place gives in each level |
| **Everything else**: the "do you want tips?" question, out of coal, first ruin found, Smoglings, the first Remedy, the golden butterfly... | `data/dialogue.lua` | one named entry each |

The story journal reads from these same files, so editing a line changes it there too.

## How a line is written

```lua
say = { "[curious] I just woke up. Let's see if my propellers still work...",
        "[directive] Move: D-pad. Fast flight on and off: R2." },
```

- **Each line is one dialogue box** (long lines turn into extra pages by themselves).
- Lines go **between double quotes** `"..."`, separated by **commas**, inside `{ }`.
- **Apostrophes are fine** (`Let's`, `isn't`). **Don't use double quotes inside a
  line**; use single quotes for quoting (`Her last note: 'A Heart can be calmed.'`).
- The **tag at the start** says who's talking or how Sprig looks:
  - `[directive]`: Sprig's built-in Directive (warning-sign portrait, red name);
  - `[archivist]`: the Archivist (dome portrait, teal name);
  - `[page:14 March 2131]`: a found journal page, shown on paper, with the date on its tag;
  - `[log:4 August 2297]`: a lost Sprig Drone's experiment log, on a dark screen;
  - `[happy]` `[excited]` `[curious]` `[worried]` `[sad]` `[proud]`: Sprig's face. No tag means `[happy]`.
- In `data/dialogue.lua`, `{name}` is filled in by the game (the ruin's name, for example).
- Write in normal capitalization. Buttons are written as they appear on the device:
  A, B, X, Y, L1, R1, L2, R2, D-pad, Start, Select.

To add a line, copy an existing one (with its comma) and change the text. To remove
one, delete it and its comma.

## Option 1: edit on GitHub, no install

1. On github.com, open the repository and switch to the branch
   `claude/wizardly-faraday-45ogn3` (the branch menu at the top left of the file list).
2. Open the file (for example `data/levels/level00.lua`) and click the **pencil** (Edit).
3. Change the text, then **Commit changes** (commit straight to the same branch).
4. Open the **Actions** tab: a new **build** run starts. When it finishes (about
   10 minutes), open it and download **sprout-and-sprocket-apk** at the bottom.
5. If the run's **test** job fails, the error names the file and line: usually a
   missing comma or quote. Fix it the same way.

## Option 2: edit on a computer and try it at once

1. Install [LÖVE 11.5](https://love2d.org) and get the repository (GitHub Desktop, or
   "Download ZIP" on the branch).
2. Edit the files in any text editor.
3. Run the game from the repository folder: `love .` (Windows: drag the folder onto
   `love.exe`). Changes show the next time you start it.
4. Handy shortcuts (set them before `love .`; on Windows use `set NAME=value` first):
   - `FL_FRESH=1` ignores your saves;
   - `FL_STATE=play FL_LEVEL=0` starts the tutorial straight away, and `FL_STEP=5`
     starts it at step 5 (counting from 1 in `level00.lua`);
   - `FL_STATE=play FL_LEVEL=1` starts Level 1 (its opening plays first);
   - `FL_RUINS=!old_greenhouse` shows the page that place gives (here, in Level 1);
   - `FL_LEVEL=2 FL_CORPSE=-4` starts 4 tiles from Level 2's lost Sprig Drone.
5. Optional: `luajit tests/run.lua` checks every file still loads (the same check
   the build runs).

## How to write it

Follow the [dialogue style guide](DIALOGUE_STYLE.md): what each voice says, how the
Directive teaches, what to leave out, and how goals are worded. For the story (what
the pages may reveal, and when), see the [story bible](STORY.md).
