# Decision Log & Open Questions

Every design choice is recorded here with its status, so nothing gets assumed silently.

- **DECIDED**: you chose it (or approved my proposal).
- **PROPOSED**: my recommendation, waiting for your OK.
- **OPEN**: needs your input before the milestone that depends on it.

Where an entry has been revised, it shows the current answer and notes what changed.

---

## Decided

### Platform, engine, process

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D1 | Target platforms | **RG Rotate / Android** (primary) + **Desktop** (dev & testing) | *Revised:* Linux CFW handhelds **dropped for now** (no test device). Can come back later. |
| D5 | Engine / roles | **LÖVE2D (Lua)**. **I write all the code**; you direct and playtest. | |
| D15 | Ambition | **Personal project** that you'll keep **tinkering with forever** | |
| D27 | Dev cadence | **One campaign level at a time**: build it, you playtest, we refine until it feels good and polished, then start the next level. **First playtest when Level 1 is complete** (no separate flight-only build, since file management on the Rotate is tedious). | Replaces the old M0–M7 roadmap shape |
| D20 | Face-button layout | **Nintendo (A on the right)** default; Xbox preset in settings | |
| D14 | Touch | **Buttons first + touch extras** (tap menus, drag camera) | |

### Game structure

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D3 | Modes | **Campaign** = a ladder of **7 levels** (number arbitrary for now). **Sandbox** = no objectives except one very late optional goal. | *Revised:* replaces "sector planet + Endless Wilds" |
| D21 | Campaign levels | Each level **starts from zero** (like a race: Level 1 = mile 0→1, Level 2 = mile 0→2…). It gets more resources, more unlocks, a bigger goal and a longer length. Level 1 ≈ 15 min; later levels can be long. | Repetition is accepted: practice makes the opening faster |
| D22 | Research | **Research stays.** Each campaign level **caps how far you can research**, and research starts from zero every level. | |
| D23 | Maps & seeds | **Procedurally generated**. A **new random seed per playthrough** of a level, shared by that playthrough's Bronze/Silver/Gold. A seed can be entered to repeat or share a run. The generator must guarantee each level is winnable (required ores, water, blight patches near the start). | |
| D24 | Session length | Late levels needn't fit one sitting, **as long as pause/save/resume is instant** | |
| D2 | Threats ↔ medals | Every level has 3 difficulties, one per medal: **Bronze = Peaceful**, **Silver = Creeping**, **Gold = Creeping + Night Waves** (waves every night, stronger each night survived). Sandbox lets you pick. | *Revised.* "Spreading" is **renamed "Creeping"** |
| D28 | Progression | **Bronze on Level N unlocks Level N+1.** You can **beat the game on Bronze only**; Silver and Gold are optional throughout. **Gold also awards Silver and Bronze.** | |
| D25 | Day/night | **Day/night cycle in every difficulty.** Solar sleeps at night. In Gold, nights bring waves. **Level 1 lasts at least one full day/night cycle** (shows the night art and previews Silver/Gold gently). | Was proposal P7 |
| D17 | End goal | **Several World Trees.** The campaign's last level heals one. Sandbox's late goal is healing **one per continent**, each continent with its own unique limitation (to design later). | *Revised* |

### Feel, look, systems

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D4 | Setting | **Cozy sci-fi fantasy / solarpunk** | |
| D6 / D7 | Avatar & feel | **Flying drone**; **smooth, free flight is a must**. Nothing blocks it. | |
| D8 | Build aiming | Soft snap to the tile under the drone **+** hold-L2 precision cursor | |
| D29 | Build range | **The area the RG Rotate shows at its default scale (15×15 tiles), centred on the drone, on every device.** Bigger screens and the 2x setting show more world but can't build farther. | Was P4 (Root Network). Your version; wording to confirm, see below |
| D30 | Drone combat | The drone **can't be hurt**. It has a **weak laser** that can only finish off a handful of weak stragglers, so you don't need to dig through menus for one enemy, while real defenses still matter long term. | Was P6. Control scheme to confirm |
| D31 | Belt lanes | **Single-lane belts** | Was P1, approved |
| D32 | Build costs | **Paid from the Core's storage**; the drone has no inventory | Was P3, approved |
| D33 | Menus | **Opening any menu pauses the game** | Was P9, approved |
| D34 | Default scale | **3x on the Rotate** (240×240, 15×15 tiles), 2x one setting away. **Subject to change after playtesting.** | Was P10, approved |
| D9 | Tile size | 16×16 px | |
| D10 | Screen size | Dynamic: view = screen ÷ integer scale | |
| D11 | Art references | Golden Sun + Advance Wars | |
| D19 | Brightness | **Classic style +25% brighter** | `concept/style_compare.png` |
| D12 | Systems | Power grid, fluids & pipes; **rail comes later** (mid-to-late game; we'll design it when we get there) | *Revised:* rail deferred |
| D13 | Enemy | **The Blight** | |
| D16 | Pollution | Dirty-to-clean arc: early tech emits smog that feeds the Blight | |
| D18 | Name | Working title *FactoryLite* until you pick | `concept/name_ideas.png` |

---

## Proposed: still waiting on you

| # | Topic | Proposal | Alternative |
|---|-------|----------|-------------|
| P2 | Getting items into and out of machines | **DENIED (direct insertion).** Alternatives are under discussion. | See the chat / next update |
| P5 | How research works | **Science "Seeds"** crafted and fed to a **Seed Library** building | Spend raw items in a tech-tree menu |
| P8 | Failure | If the Core falls: **level lost**, and you choose **retry from the start or reload the last autosave** (important now that late levels can be long) | Restart only |
| P11 | Multiplayer | **Not planned** | Co-op |

---

## Open

| # | Question | Needed by |
|---|----------|-----------|
| O8 | **P2 replacement:** how items get into and out of machines | Level 1 |
| O9 | **Drone laser controls:** fires automatically at nearby enemies, or on a button? | Level 1 (Silver/Gold) |
| O10 | **Level 1 spec:** unlocks, starting resources, goal (I'll draft it for you) | Level 1 |
| O11 | **Sandbox research:** everything already unlocked, or research the whole tree with no cap? | Sandbox |
| O12 | **Sandbox world:** a fixed set of continents (one World Tree each) or an endless world? What makes each continent unique? | Sandbox |
| O1 | Game **name** | Any time |
| O2 | **Music & SFX** source | Polish |
| O3 | **Art production:** my coded pixel art by default, or an artist/tool later? | Any time |
| O4 | **Story amount** | Later levels |
| O5 | **Blueprints** priority | Later levels |
