# Controls & UX

Designed for the **Anbernic RG Rotate**: 3.5" 720×720 touchscreen that swivels over the controls; D-pad, A/B/X/Y, Start/Select, L1/R1/L2/R2, **no analog sticks**; Unisoc T618, 3 GB RAM, Android 12. Everything must also work on 640×480 Linux CFW handhelds and on desktop (keyboard or gamepad).

## 1. Principles

1. **The D-pad is the analog stick.** Flight must feel smooth on 8 digital directions (§3).
2. **One-handed hotkeys for common actions, menus for rare ones.** Placing, painting, rotating and deleting never open a menu.
3. **Hold = continuous, tap = single.** Hold A to paint belts, hold R2 to erase, hold L2 to aim.
4. **Never more than 2 buttons at once** for anything you do often.
5. Labels say "A" / "B" logically. **Default is the Nintendo layout (A right, B bottom), matching the RG Rotate (D20).** A settings preset swaps to Xbox positions for other devices.

## 2. Button map (in the world, default)

| Button | Tap | Hold |
|--------|-----|------|
| **D-pad** | Fly (8-way) | Keep flying |
| **A** | Place held building / interact with the building under you (inspect, pick recipe) / hand-mine ore | **Paint**: place along your flight path (belts auto-orient) · hand-mine continuously · repair a damaged building |
| **B** | Cancel: empty your hand, close panel | **Boost** while flying (B + D-pad) |
| **X** | Open **Build menu** | — |
| **Y** | **Rotate** held building (or the building under you) | **Pipette**: copy the building under you into your hand |
| **L1 / R1** | Previous / next **hotbar** slot (8 slots) | — |
| **L2** | — | **Aim mode**: drone parks, D-pad moves a precise cursor ≤ 6 tiles away; A places; release to return |
| **R2** | **Deconstruct** the building under you | **Erase**: remove along your flight path |
| **Select** | **Map** (zoomed-out overview, beacons, smog overlay) | — |
| **Start** | **Pause menu**: Research · Goals · Save · Settings · Quit | — |

In menus: D-pad navigates, A confirms, B goes back, L1/R1 switch tabs, X/Y are context actions (shown in a hint bar).

## 3. Flight model (the "Mindustry smooth" requirement, D7)

| Parameter | Start value (tune on device) | Why |
|-----------|-----------------------------|-----|
| Max speed | 7 tiles/s (112 game px/s) | Crosses a 15-tile screen in ~2 s |
| Boost | ×1.7 (hold B) | Long trips without a fast-travel menu |
| Acceleration | 0 → max in **0.12 s** | Responsive, not twitchy |
| Deceleration (glide) | max → 0 in **0.18 s** | A brief, satisfying drift |
| Diagonals | Normalised (no faster diagonal) | |
| Turn | Velocity steers toward the input direction (no instant snap) | Smooth arcs on a digital pad |
| Position | Floating point, sub-pixel | Smooth at every scale |
| **Soft snap** | After ~80 ms with no input and speed < 1 tile/s, a spring eases the drone to the nearest tile centre (~120 ms) | Exact build placement without grid-locking flight (D8) |
| Collision | **None.** Flies over everything | No getting caught (D7) |

**Camera:** critically damped follow, plus a *look-ahead* of up to 2 tiles in the flight direction so you see where you're going on a small screen. Rendering uses a **sub-pixel scroll** (the world is drawn to the internal canvas at integer pixels, then shifted by the fractional remainder at the *screen* scale), so slow drifts don't judder in 1-game-pixel steps. Details in TECH.md §4.

**Feel details:** the sprite tilts into the direction of travel (±1 frame lean), the propeller-leaf spins faster under boost, the shadow sits 7 px below and stays put while the body bobs ±1 px, and dust/petals puff up when boosting low over grass.

## 4. Building interactions

**Place:** the cursor is the tile under the drone (corner brackets, see the mockups). A teal-tinted ghost of the held building shows exactly what you'll get. Press A.

**Paint lines (hold A while flying):**
- Each tile you newly enter gets the held building.
- **Belts/pipes/rails** face the direction you're *leaving* the tile, so a turn produces a correct corner automatically.
- Already-correct tiles are skipped. Painting over a belt with a different direction re-orients it (with a small "flip" animation).
- Painting stops at obstacles and resumes after them. Bridges are not auto-placed (yet).

**Aim mode (hold L2)** (`concept/mockup_aim.png`):
- The drone stops and the world outside a 6-tile radius dims.
- The D-pad moves a tile cursor (key repeat: 180 ms delay, 60 ms rate). A places, Y rotates, R2 removes.
- Useful for placing a turret behind a wall or a building next to the drone without flying over it.

**Deconstruct:** tap R2 for the building under you. Hold R2 and fly to erase a path. Items inside go to the Core.

**Copy (pipette):** hold Y over a building to take its type, rotation and recipe.

**Blueprints** (timing is O5): Select-hold + L2 to drag out a rectangle, then A to copy, then place like a building.

## 5. Screen layout

Every UI element is drawn at **game-pixel scale** with the 5×7 font (numbers in 3×5), so text is ≥ 2.1 mm tall at 3x on the Rotate.

```
┌──────────────────────────────────────────────┐
│ [icon]248 [icon]96 [icon]37    ⚡86%  WAVE 4 1:24 │ ← top bar (12 px, translucent)
│                                              │
│                                          [!] │ ← off-screen threat arrow
│                     ⌜🛸⌝                      │ ← drone + cursor, screen centre
│                                              │
│              ┌──────────┐                    │
│              │ CONVEYOR │                    │ ← held item label
│  L [▣][▣][▣][▣][▣][▣][▣][▣] R               │ ← hotbar (8 × 18 px)
└──────────────────────────────────────────────┘
```

- **Top bar:** the 3 most relevant Core items (configurable / context-sensitive), power satisfaction, and the threat indicator (wave countdown, or a smog/expansion meter in Spreading mode).
- **Bottom:** hotbar and held-item label. It auto-hides when idle for 3 s, if enabled.
- **Inspect panel:** pressing A on a building opens a compact panel docked to whichever half of the screen the building *isn't* on.
- **Wider screens** (2x on the Rotate, 4:3, 16:9) keep the same HUD pixel size, so you just see more world (`concept/mockup_rotate_2x.png`, `concept/mockup_4x3_2x.png`).

## 6. Menus

| Menu | Open with | Layout |
|------|-----------|--------|
| **Build** | X | Category tabs (Logistics, Production, Power, Fluids, Defense, Rail, Nature), with L1/R1 to switch; 5×2 grid; info panel shows cost (red when short), power, and **smog yes/no**. A puts it in your hand and the current hotbar slot. Y assigns it to another slot. (`concept/mockup_build_menu.png`) |
| **Map** | Select | Zoomed-out minimap (2 px per tile at 3x), with D-pad pan, L1/R1 zoom, filters (smog, power, blight), and A on a beacon to fast-travel |
| **Pause** | Start | Research tree, Goals, Save/Load, Settings, Quit |
| **Research** | Start → Research | Pannable node grid; A queues research |
| **Planet map** (campaign) | Between sectors | `concept/mockup_level_select.png` |

All menus pause the simulation **[P9]**.

## 7. Touch extras (D14)

Buttons stay primary. Touch adds:
- Tap any menu item / tab / hotbar slot.
- Drag in the world to **pan the camera**. The drone glides to follow when you let go.
- Tap a tile: the drone smoothly flies there.
- Long-press a building: inspect.
- Two-finger pinch: switch zoom level (map ↔ world).

When the Rotate's screen is swivelled over the controls you can still navigate menus and watch the factory by touch, but building is designed for buttons.

## 8. Feedback & notifications

- **Toasts** (top-centre, 2 s): "Research complete: Solar Panel", "Wave incoming".
- **Edge arrows:** red = enemies off-screen, yellow = an unpowered or blocked machine you recently built.
- **Rumble:** none (the Rotate has no rumble motor), so audio cues carry the weight.
- **Placement errors** speak plainly: "BLIGHTED", "NEEDS ORE", "OUT OF RANGE", "NOT ENOUGH IRON PLATE".
