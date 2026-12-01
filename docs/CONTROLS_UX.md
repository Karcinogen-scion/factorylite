# Controls & UX

Designed for the **Anbernic RG Rotate**: a 3.5" 720×720 touchscreen that swivels over the controls; D-pad, A/B/X/Y, Start/Select, L1/R1/L2/R2, **no analog sticks**; Unisoc T618, 3 GB RAM, Android 12. Desktop (keyboard or gamepad) is supported for development and testing (D1).

Decision numbers like **(D29)** point to [DECISIONS.md](DECISIONS.md).

## 1. Principles

1. **The D-pad is the analog stick.** Flight must feel smooth on 8 digital directions (§3).
2. **Hotkeys for common actions, menus for rare ones.** Placing, painting, rotating, deleting and shooting never open a menu.
3. **Hold = continuous, tap = single.** Hold A to paint, hold B to erase or keep firing. Modes are toggles: R2 fast flight, L2 precision.
4. **A interacts, B undoes (D65).** A places, opens, mines, repairs and harvests. B empties your hand, closes menus and removes. New controls follow this rule.
5. **Never more than 2 buttons at once** for anything you do often.
6. **Nintendo layout by default** (A right, B bottom), matching the Rotate (D20). An Xbox preset is in settings.

## 2. Button map (in the world)

| Button | Tap | Hold |
|--------|-----|------|
| **D-pad** | Fly (8-way) | Keep flying |
| **A** | Place the held building · open the panel of the building under you · hand-mine ore · **harvest a ripe plant** (D65) | **Paint**: place along your flight path (belts auto-orient) · hand-mine continuously · repair a damaged building · harvest a row of ripe plants |
| **B** | Cancel: empty your hand, close a panel · **empty hand: remove** the building under the cursor, or un-till farmland · **locked on a creature: fire the laser** (D63) | Empty hand, move (or D-pad the precision cursor): **erase** a path (thin red outline) · keep firing when locked on |
| **X** | Open the **player menu** (Inventory · Crafting · Research) | — |
| **Y** | **Rotate** the held building or the one under you (for machines this turns the spout) | **Pipette**: copy the building under you (type, rotation, recipe, Reach) |
| **L1 / R1** | Previous / next **hotbar** slot (8 slots) | — |
| **L2** | **Toggle the precision cursor**: the drone stops and the D-pad moves a cursor within build range (a PRECISION tag shows top-left). **Also breaks laser lock-on.** | — |
| **R2** | **Toggle fast flight** (×1.7; a FAST tag shows top-left, D65) | — |
| **Select** | **Flip the hotbar** between BUILD and TOOLS (Till, Water, Plant, Paint, Remedy, …; D65, D91) | Debug modifier (Select + another button) |
| **Start** | **Pause menu**: Resume · Story journal · Goals panel · Sprig's tips · Settings · Save & quit | — |

In menus: D-pad navigates, A confirms, B goes back, L1/R1 switch tabs, and X/Y are context actions shown in a hint bar.

## 3. Flight model (D7)

| Parameter | Start value (tune on device) | Why |
|-----------|-----------------------------|-----|
| Max speed | 7 tiles/s (112 game px/s) | Crosses a 15-tile screen in ~2 s |
| Fast flight | ×1.7 (R2 toggles it, D65) | Long trips without fast travel |
| Acceleration | 0 → max in **0.12 s** | Responsive, not twitchy |
| Deceleration (glide) | max → 0 in **0.18 s** | A brief, satisfying drift |
| Diagonals | Normalised | No faster diagonal |
| Turning | Velocity steers toward the input direction | Smooth arcs on a digital pad |
| Position | Floating point, sub-pixel | Smooth at every scale |
| **Soft snap** | After ~80 ms with no input and speed < 1 tile/s, a spring eases the drone to the nearest tile centre (~120 ms) | Exact placement without grid-locked flight (D8) |
| Collision | **None** | Nothing ever blocks the drone |

**Camera:** a critically damped follow plus up to 2 tiles of *look-ahead* in the flight direction. **Sub-pixel scrolling:** the world is drawn at integer pixels, then the whole canvas is shifted by the fractional remainder at *screen* scale, so slow drifts never judder (TECH.md §4).

**Feel details:** the drone leans into turns, the leaf-propeller spins faster in fast flight, the body bobs ±1 px over a steady shadow, and petals puff up when you boost low over grass.

## 4. Building

**Build range (D29):** a **6-tile circle** around the drone by default, drawn as a faint ring while you hold a building. Settings → Build range offers a different radius or **Entire screen**.

**Place:** the cursor is the tile **one down-right of the drone** (corner brackets), so the drone never hides what you place or which way it faces (D61). A ghost of the held building shows the result: **teal = OK**, **red = not allowed**, with a plain reason ("None left", "Blighted", "Edge of map"). Press A. **Each placement uses one of the buildings you crafted (D96).**

**Paint (hold A while flying):** every new tile you enter gets the held building. Belts and pipes face the direction you're leaving the tile, so turns produce correct corners automatically. Correct tiles are skipped. Painting over a belt with a different direction re-orients it. Painting stops when you run out ("None left" pops up).

**Machines** suck from their **back**, spit from their **front** spout, and take fluids from their **sides** (D46). When placed next to a belt they auto-face with their back to it. Press Y to rotate.

**Precision cursor (L2 toggles it)** (`concept/mockup_aim.png`): the drone stops and everything outside build range dims. The D-pad moves a tile cursor (key repeat: 180 ms delay, 60 ms rate). A places, Y rotates, B removes (hold B and move the cursor to erase a path, D65).

**Facing (D65):** spouts are 8×5 and stick out past the building. While you hold a machine, a gold arrow points out of its spout and a cream arrow into its back.

**Deconstruct:** with an empty hand, tap B to remove the building under you, or hold B and fly to erase a path. No prompt; a thin red outline shows while B is held. B on farmland turns it back to grass. **The building comes back to you**, and any items inside it go to the Core.

## 5. Laser (D30)

- When a Blight enemy comes within **3 tiles**, the drone **auto-locks the nearest one**. Red corner brackets mark the target and a small crosshair appears on the drone.
- While locked, **B fires** (tap = one shot, hold = continuous; D63). It's weak, but shots are unlimited.
- The lock moves to the next-nearest enemy when the target dies or leaves range.
- **Hold A on a damaged building** (empty hand) to repair it. A damaged machine is repaired rather than opening its panel.
- **Precision mode (L2) breaks the lock.** That's how you deconstruct near enemies.

## 6. Menus

| Menu | Open with | Contents |
|------|-----------|----------|
| **Building menu** | A on a machine (L1/R1 tabs, D108) | **Overview**: what it makes, how fast ("every 1.6 s · 37 a minute"), progress, what's inside, fuel or power. **Load**: up/down an item, left/right 1 / 5 / Fill, A puts it in from the Core; the output row takes it out; **Reach** once Long Suction is researched (D36). **Recipe**: the choices with their times, or the Fabricator's grid. On any tab Y fills it from the Core and X takes the output out (D64) |
| **Chest** | A on a chest (L1/R1 tabs, D108) | **Contents**: A sends a stack to the Core, Y sends all. **Put in**: from the Core, left/right 1 / 10 / 50 / All, A. A machine pulls from a chest touching its back |
| **Player menu** | X (opens on the last tab used; L1/R1 or tap to switch) | **Items**: raw materials, buildings and research progress. **Craft**: Logistics, Production, Farming and Defense rows (UP/DOWN section, LEFT/RIGHT item, A craft one, hold A for 5; D107). **Hotbar**: arrange the build and tool bars (A pick up / drop, Y clear a slot, B put back; D67). **Research**: the tech tree; the Core spends Nature Samples on the queue (D80). **Victory**: the Archivist's Request (A accepts) and every way to earn points (D107). D62 |
| **Research** | X → Research tab | Tech tree you can pan around, the queue, samples waiting in the Core, and "LV N" teasers beyond the level cap. A queues, X un-queues. (`concept/mockup_research.png`) |
| **Pause** | Start | Resume, **Story journal** (scenes and journal pages, D92, D103), Goals panel on/off, Sprig's tips on/off, Settings, Save & quit |
| **Settings** | Start-up screen or pause | Screen rotation (0/90/180/270°, D49), pixel scale, swap A/B and X/Y, build range (3–12 tiles or Screen), music and sound volume, **menu margin** (0–15% of the screen kept clear around menus, D65), reset flight tuning, **Controls** (rebind any action to any button; rows can be tapped, D60), input test |
| **Start-up** | Launch | Continue (shows level and medal), Story Mode, Freeplay, Settings (`concept/mockup_startup.png`) |
| **Level select** | Story Mode | The tutorial and the levels, with best medal and score; difficulty (Relaxed, Standard, Wild); seed (Y to enter one); A to start (`concept/mockup_level_select.png`) |

**All menus pause the game (D33).** In play, menus **slide up from the bottom** and sit inside the menu margin, so the game stays visible around them (D65).

## 7. HUD (240×240 view at 3x)

```
┌──────────────────────────────────────────────┐
│ [icon]248 [icon]96 [icon]37    ⚡86%  WAVE 4 1:24 │  top bar: key Core items, power, threat/clock
│                                          [!] │  off-screen threat arrow
│                     ⌜🛸⌝                      │  drone + cursor at screen centre
│              ┌──────────────┐                │
│              │ CONVEYOR ×12 │                │  held building + how many you have
│  L [▣][▣][▣][▣][▣][▣][▣][▣] R               │  hotbar (8 slots, with counts)
└──────────────────────────────────────────────┘
```

- **Top bar:** key Core items, the research bar, and the time of day ("Night in 4:30"). **Objectives panel** (top left, D88): "Win the level" and the points toward the next medal.
- **Hotbar:** 8 slots with how many of each building you have.
- **UI uses game-pixel fonts** (5×7 text, 3×5 numbers) at the same pixel size on every screen. Larger views just show more world.

## 8. Touch extras (D14)

Tap menu items, tabs and hotbar slots. Drag in the world to pan the camera (the drone glides to follow). Tap a tile and the drone flies there. Long-press a building to inspect it. Building itself is designed for buttons.

## 9. Feedback

- **Toasts** (top-centre, 2 s): "Research complete: Drone Tune-up", "Night falls".
- **Edge arrows:** red = enemies off-screen; yellow = a recently built machine that's blocked, starved or out of fuel.
- **Suction particles** show which machines are working (strong intensity, D35).
- There's no rumble motor on the Rotate, so audio cues carry the feedback.
