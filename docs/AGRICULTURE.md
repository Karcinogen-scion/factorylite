# Agriculture (D63)

Agreed with you after playtest #1. Numbers are first guesses for the balance pass.

## Why

The factory loop worked, but Victory's 60 seeds only added waiting. Seeds now **grow**.
**Minerals** (iron, stone, coal) build things. **Seeds and crops** pay for research and defense.

## The Level 1 loop

1. Build a small ore factory (drills, furnaces, belts), as before.
2. A **Greenhouse** (craft it: 6 plates + 4 stone; nothing is given at the start, D64) makes the first Pip Seeds on its own: slowly by day, half speed at night.
3. Spend 5 of them on the research **Cultivation**. It unlocks the tool bar (Till, Water, Pip Seed), the **Water Pump** and **Pipes**.
4. Till grass into farmland, water it, plant Pip Seeds. **Each plant grows in 60 s and gives 3 seeds.**
5. Seeds feed **Seed Libraries** (research) or come back to the Core for **defense kits**:
   - a Bramble Hedge kit costs 2 Pip Seeds;
   - a Pebble Thrower kit costs 8 iron plates and 4 Pip Seeds.
6. **Irrigation** (Irrigator, Underground Pipe) and the **Harvester** automate the farm. Then research **Victory** (180 seeds since playtest #4; it needs Cultivation).

The Fabricator no longer makes Pip Seeds. It makes **kits only**.

## Farming

- **Ground.** Buildings (belts included) go only on **grass or sand**. Farmland, water and Blight are off limits.
- **Till.** Turns grass or sand into farmland. It can't till ore, water, Blight or building tiles.
  - B on farmland (empty hand) turns it back into grass, and any crop on it is lost.
- **Water.** Wets a farmland tile. Plants grow only on wet farmland. Harvesting dries the tile again.
  - **By hand**, the Water tool works only while the Core is connected to a pipe network with water in it. It uses 5 water per tile from that network.
- **Plant.** The Pip Seed tool plants one seed from the Core on a tilled tile.
- **Grow.** A plant goes through 3 visible stages (sprout, young, ripe) over **60 s**. It grows at full speed day and night, and stays ripe until harvested.
- **Harvest.**
  - **By hand:** **A** on a ripe plant sends **3 Pip Seeds** to the Core, and the tile becomes dry and empty. Hold A and fly to pick a row. With a tool in hand, a ripe plant is picked first (the Pip Seed tool then replants). There's no Harvest tool (D65).
  - **Harvester:** described under the farm buildings below.
- **Tools** are painted like belts: hold A and fly. They live on a **second hotbar** that **Select flips** to (D65; R2 until playtest #2), with tabs BUILD | SEL | TOOLS above it (mock-up A). Tools only appear once Cultivation is researched.

## Water

- A **Water Pump** (1×1) goes on land next to water. It adds **20 water per second** to its pipe network.
- **Pipes** are painted like belts and join their neighbours.
  - A connected network works like **one long chest of water**: each pipe tile adds room for 50 water. The water isn't at any particular place in it; there's just an amount.
  - Pumps fill it, and anything connected takes from it.
  - When networks are joined or split, their water is shared out by size.
- **Underground pipes** work like Factorio's. An entrance and an exit face each other in a straight line, up to **5 tiles apart** with anything in between. Only their open back side joins normal pipes. This also teases underground belts in later levels.
- **Pipes and belts never share a tile.**
- Buildings touching a pipe tile are **connected**: Pump, Irrigator, Core.
- **Irrigator** (1×1, connected by a pipe): keeps farmland within **2 tiles** wet (4 until playtest #2), re-watering up to 4 dry tiles a second at 5 water each.

## Farm buildings

| Building | Size | Kit | Does |
|----------|------|-----|------|
| Greenhouse | 2×2 | 6 iron plate + 4 stone | 1 Pip Seed every 15 s by day (30 s at night), out of its spout |
| Water Pump | 1×1 | 4 iron plate | Next to water: +20 water/s into its pipes |
| Pipe | 1×1 | 1 iron plate | Joins a network |
| Underground Pipe | 1×1 | 3 iron plate | Pairs with another up to 5 tiles away |
| Irrigator | 1×1 | 4 iron plate + 2 stone | Waters farmland within 2 tiles |
| Harvester | 2×2 | 8 iron plate | Picks ripe plants within 2 tiles of it (one a second), replants one seed, spits the other 2 out of its spout: onto a belt, into a Seed Library or the Core, like machines |

## Research (Level 1)

| Tech | Seeds | Needs | Unlocks |
|------|-------|-------|---------|
| Cultivation | 5 | — | Tools, Water Pump, Pipe |
| Irrigation | 8 | Cultivation | Irrigator, Underground Pipe |
| Harvester | 10 | Cultivation | Harvester |
| Lamps | 4 | — | Lamp |
| Bramble Hedges | 5 | — | Bramble Hedge |
| Pebble Thrower | 10 | Hedges | Pebble Thrower |
| Drone Tune-up | 8 | — | +20% flight speed |
| **Victory** | 60 | Cultivation | Wins the level |

## Controls (superseded by D65, controls v3)

Playtest #2 found B overloaded. Now **A interacts and B undoes**; **Select** flips BUILD/TOOLS and **R2** toggles fast flight. See [CONTROLS_UX.md](CONTROLS_UX.md) §2.

- **B while the laser is locked on a creature:** fires (tap for one shot, hold to keep firing, even while flying). This replaces R2 firing (D30).
- **B with something in hand:** empties the hand.
- **B with an empty hand:** removes the building under the cursor; hold B and move to erase a path. On farmland, it un-tills.

## The Blight and farms (Silver, Gold)

- Creeping Blight **can spread under buildings**, except Bramble Hedges, which still hold it back. A building standing on Blight **loses health** slowly, so repair it or move it.
- Blight reaching farmland **withers the crop** and blights the tile.
- Smoglings walking over a **ripe plant eat it**.
- Nothing changes in Bronze.

## Chests

A on a chest (empty hand) opens it:
- it lists what's inside;
- A sends the selected stack to the Core, Y sends everything;
- deconstructing a chest also sends its contents to the Core, as before.

## Ambience: bugs

- Kinds:
  - butterflies and beetles wander anywhere;
  - bees stay near flowers and crops;
  - fireflies come out at night and each gives a little light.
- Each one fades in, lives about a minute, then fades out. A new one appears in view every 8 to 30 s, up to 8 at a time (playtest #2: at 15 s–2 min, only about 2 were seen in a game). None near the Blight.

## Sprig

Round-chibi portraits with four expressions (happy, curious, worried, excited), in the dialogue box as mocked up (`concept/mockup_sprig_portraits.png`).

## Bookmarked for later levels

- Renewable energy.
- **Minerals** from the **Stone Crusher** (stone + iron ore; two ingredients, Level 2's lesson).
- **Fertilizer.**
- **Grass seeds** that spread to prepared land within a range.
- **Reviving Blighted land:** water, fertilize, till, then plant.
- More research seeds.
- **Underground belts and splitters.**
