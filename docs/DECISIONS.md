# Decision Log & Open Questions

Every design choice is recorded here with its status, so nothing gets assumed silently.

- **DECIDED**: you chose it.
- **PROPOSED**: my recommendation. It goes into the plan, but needs your OK before we build it.
- **OPEN**: needs your input before the milestone that depends on it.

---

## Decided

| # | Topic | Decision | Notes |
|---|-------|----------|-------|
| D1 | Target platforms | **RG Rotate / Android**, **Linux CFW handhelds** (muOS, Knulli, ROCKNIX via PortMaster), **Desktop** (Win/Mac/Linux) | No web build. |
| D2 | Threat model | **Selectable per save**: Mindustry-style *Waves*, Factorio-style *Spreading* (pollution-driven), or *Peaceful* | All three must be first-class. |
| D3 | World structure | **Both**: a *Campaign* of finite sectors on a planet map, plus an *Endless Wilds* procedural world | |
| D4 | Setting | **Cozy sci-fi fantasy / solarpunk** | |
| D5 | Engine / roles | **LÖVE2D (Lua)**, my recommendation. **I write all the code**; you direct and playtest. | |
| D6 | Avatar | **Flying drone**, Mindustry-style | |
| D7 | Movement feel | **Smooth, free flight is a must.** No grid-stepping, no getting caught on terrain. | Your follow-up after the first round of questions. |
| D8 | Build aiming | **Both**: build on the tile under the drone with a *soft snap* by default, plus a *hold-L2 precision cursor* | |
| D9 | Tile size | **16×16 px** | |
| D10 | Screen size | **Dynamic**: view = screen ÷ integer scale; extra screen space shows more world. Scale is user-selectable. | See ART.md §2 |
| D11 | Art references | **Golden Sun** (lush nature) + **Advance Wars** (clean, readable units/buildings/UI) | |
| D12 | Systems in scope | **Power grid**, **Fluids & pipes**, **Rail / trains** | Logistics drones were *not* chosen. |
| D13 | Enemy fiction | **The Blight**: creeping corruption (smog, rust, spores) that spawns creatures | |
| D14 | Touch | **Buttons first + touch extras** (tap menus, drag camera). Not fully touch-playable. | |
| D15 | Ambition | **Personal project** (fun first, polish later) | Keeps scope honest. |
| D16 | Pollution | **Dirty-to-clean arc**: early tech emits smog that feeds the Blight; research unlocks clean replacements | |
| D17 | End goal | **Heal the world**: cleanse sectors and grow the **World Tree** | |
| D18 | Name | **Pitch names.** Working title stays *FactoryLite* until you pick. | See `concept/name_ideas.png` |

---

## Proposed: please confirm or change

| # | Topic | Proposal | Why | Alternative |
|---|-------|----------|-----|-------------|
| P1 | Conveyor lanes | **Single-lane belts** (Mindustry) | Factorio's two lanes are hard to read at 16px on a 3.5" screen and double the UI work for mixing. | Two lanes (Factorio) |
| P2 | Inserters | **None. Belts feed machines directly**, and machines push into adjacent outgoing belts | Halves the pieces you place with a D-pad. Fewer fiddly 1-tile parts. | Factorio-style inserter arms |
| P3 | Build costs | **Costs come from the Core's storage** (Mindustry). The drone has no inventory to manage. | No inventory juggling on a tiny screen. | Drone carries a limited inventory (Factorio) |
| P4 | Build range | **Anywhere inside your "Root Network"** (Core + Relay Beacons, ~20-tile radius each). Aim-mode cursor reach is 6 tiles from the drone. | Lets you fly anywhere freely but keeps outposts meaningful. | Unlimited range |
| P5 | Research | **Science "Seeds"** (packs) crafted and fed to a **Seed Library** building (Factorio) | Gives automation a purpose. | Spend raw items in a tech-tree menu (Mindustry) |
| P6 | Drone & combat | The **drone can't be hurt and has no weapon**. It can **repair** buildings (hold A). | Cozy. Defense is about building, not twitch aiming with a D-pad. | Drone has a small zapper / can be knocked out |
| P7 | Day/night | **Day/night cycle** (≈8 min day / 3 min night). Solar sleeps at night, batteries carry. Toggle per save. | Gives power a puzzle, and night palettes look great. | No cycle |
| P8 | Failure | Campaign: if the Core falls, the sector is **lost but retryable**. Research and launched resources are kept. Endless: reload last autosave. | No permanent loss in a cozy game | Hardcore option |
| P9 | Pause behaviour | **Opening any menu pauses** the simulation (in every mode). | Handheld play gets interrupted constantly. | Real-time menus (Factorio) |
| P10 | Default scale on the Rotate | **3x (240×240 view)**, with 2x (360×360) one setting away | 3x matches real GBA pixel size (≈4.2 mm tiles) | Default to 2x. Compare `mockup_rotate_3x.png` vs `mockup_rotate_2x.png` |
| P12 | Brightness / cuteness | Move toward the **"bright" style**: high-key palette, slate outlines instead of near-black, flatter grass, light belts with warm chevrons, bigger flat shadows. If yes, a second pass follows: rounder, chunkier, more toy-like silhouettes and a bigger, cuter Sprig. | You shared your original inspiration image: cute, bright, cartoony (but *not* its exact style). Compare `concept/style_compare.png` (classic · classic +25% brighter · bright). | Keep the classic tones, or **classic +25% brighter** (`FL_BRIGHTEN=0.25`, `concept/mockup_rotate_3x_bright25.png`) |
| P11 | Multiplayer | **Not planned** | Personal project, handheld-first | Local/online co-op (very large scope) |

---

## Open: needed before the milestone in brackets

| # | Question | Needed by |
|---|----------|-----------|
| O1 | Which **name** do you like? (or mix-and-match) | M7 (title screen); fine to wait |
| O2 | **Music & SFX**: should I generate chiptune SFX procedurally and use tracker (.xm/.mod) music from CC0 sources, or do you want to commission or compose? | M7 |
| O3 | **Art production**: is programmatic/hand-authored pixel art by me (like the concept sheets) the plan, or will a pixel artist or an AI art tool contribute later? (A SpriteCook plugin is installed in this environment, but its connection was blocked by the network policy this session.) | M1 (sets the asset pipeline) |
| O4 | **Story amount**: just a few Golden Sun-style dialogue boxes from the Seed Vault's AI, or a fuller narrative with characters per biome? | M5 |
| O5 | **Blueprints** (copy/paste factory sections): must-have early, or late polish? | M4 |
| O6 | Your **RG Rotate's button layout**: does A sit on the right (Nintendo) or bottom (Xbox)? I'll support both, but the default should match your device. | M0 |
| O7 | Which **Linux CFW** and device do you own, if any, for testing (e.g. RG35XX + muOS)? | M0 |
