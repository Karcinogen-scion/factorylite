# Playtest guide

## Installing on the RG Rotate

1. Open the latest **build** run on the repo's **Actions** tab (on the `claude/wizardly-faraday-45ogn3` branch).
2. Under **Artifacts**, download **factorylite-apk**. GitHub delivers it as a `.zip`; unzip it to get `factorylite-<N>.apk`.
3. Copy the `.apk` to the Rotate (USB or SD card) and open it with the file manager. Allow "install unknown apps" for the file manager if Android asks.
4. Installing a newer build over an older one keeps your saves.

It's a debug build, so Android may warn that it's from an unknown developer. That's expected.

## Controls (Nintendo layout)

| Button | What it does |
|--------|--------------|
| D-pad | Fly |
| A | Place the held building · hold A + fly: paint (belts make corners automatically) |
| B | Tap: empty your hand · hold while flying: boost |
| X | Build menu (A: put in hand · Y: craft a kit · hold Y: craft 5 · L1/R1: tabs) |
| Y | Tap: rotate · hold: copy the building under you |
| L1 / R1 | Hotbar slot |
| L2 (hold) | Precision cursor (drone stops, D-pad moves the cursor) |
| R2 | Tap: remove · hold + fly: erase |
| Start | Pause menu (Resume · Settings · Save & Quit) |
| Select + Start | Flight tuning menu (adjust speeds, glide, snap, camera live) |
| Select + L1 / R1 | Skip time −/+30 s (debug, to see dusk and night quickly) |
| Select + X | Input test screen (Select + X again to go back) |

## What this build can do (stages 1–5 of Level 1)

Fly, build and save. **Items don't move yet**: drills, furnaces and belts are placed but don't run until Stage 6. There's no research, Blight, enemies or Victory yet, so Silver and Gold play the same as Bronze for now.

## What I'd most like to know

1. **Does the picture appear the right way up?** If not: Start → Settings → Screen rotation.
2. **Are A and B the right way round?** If not: Settings → Swap A/B and X/Y. Also tell me, so I can fix the default.
   **If any button does nothing** (L2/R2 especially), open Settings → Input test, press that button, and send me a photo of the screen. The "LAST:" line and the controller name tell me exactly how the Rotate reports it.
3. **Flight feel**: speed, acceleration, the glide when you let go, the snap onto tiles, boost. Use Select + Start to tweak numbers live and tell me which values you liked.
4. **Readability at 3x**: is everything legible? Try Settings → Pixel scale → 2X too.
5. **Smoothness**: any stutter, slow loading, or heat and battery drain?
6. **Building**: does painting belts, rotating and copying feel natural with the D-pad?
7. **Saving**: put the device to sleep or press Home mid-game, then come back. Does Continue drop you where you were?
8. Anything that felt clunky or confusing, or anything you wanted to do but couldn't.

## Known rough edges

- The Goals panel shows placeholder exploration goals until real factory goals exist.
- Sandbox is greyed out ("LATER"), and Levels 2–7 are locked.
- No sound yet.
