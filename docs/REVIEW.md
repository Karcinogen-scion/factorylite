# Review, 1 December 2026

A critical review of Sprout & Sprocket as it stands (Levels 0–2, Freeplay, the new music, Act I of the story),
written with the programmer hat off. It's based on the code, the data, the docs and my own headless runs; **I
haven't played it on the Rotate and I can't hear the music**, so read the music and feel sections as risks to check,
not verdicts. Your playtest outranks all of this.

**The short version:** the game has three genuinely distinctive ideas (the factory is the orchestra, a cozy surface
over a bleak found-document mystery, and a factory game built for a D-pad), and they're good enough to carry it. The
biggest danger isn't any single system; it's **breadth**. Systems have been added much faster than they've been
played, the Victory Point design makes almost all of them optional, and the result risks being wide, shallow and
quiet on tension. The next stretch should be a **feature freeze, playtest and cut**, not Level 3.

---

## 1. Identity

**Elevator pitch, as I'd write it now:** *A cozy factory game for your pocket. Your machines are the orchestra; the
ruins hold the diary of the people who broke the world; and the cheerful little drone you play isn't the first one
they sent.*

That's a real identity, and it's rare. Three things make it:
1. **The factory as ensemble.** Every building group is an instrument; idle machines fall silent; night slows the
   song; the Blight pulls it into minor. Nobody else does this. It's the game's signature.
2. **Cozy surface, bleak underneath.** Journal pages, the cold Archivist, the lost drone, "Sprig Drone". The
   contrast is strong and the writing rules (no names, they don't know the ending, Sprig misreads) are good ones.
3. **Built for a D-pad handheld.** Smooth flight, vacuum machines, the one-down-right cursor. A clear design
   constraint that has produced good decisions.

**What blurs it:** a long checklist of cozy-sim systems (dye and paint, benches and statues, bees, flower colours,
golden butterfly, decoration value) that don't connect to the factory, the music or the mystery. Each is pleasant;
together they make the game read as "Factorio-lite plus Stardew-lite plus a mystery" rather than one thing. Ask of
every system: *does it serve the orchestra, the mystery, or the pocket factory?* Decorations serve the Garden layer,
so they're half-justified. Dye and painting serve none of the three.

## 2. Mechanics

### What's good
- **Vacuum machines with a back and a spout** are elegant and readable, and chain naturally. The back-width rule for
  ingredients (D84) is a nice spatial puzzle.
- **Dirty to clean** is a real arc with real consequences: smog feeds the Blight, power replaces Coal, Clean
  Factory and Clean Power reward it.
- **The Blight's rules** (spreads only from its Heart, dies back when cut off, leaves withered ground as a firebreak)
  are clear and give the map a living shape.
- **Earn your automation** (D64) is the right pillar, and Level 0 teaches it well.

### What worries me
1. **Victory Points make almost everything optional, including the core loop.** In Level 1, the three ruins (3),
   all-ruins bonus (1) and the World Tree (2) give 6 points: Bronze, without any research. The Requests give 5 more.
   "Many ways to win" is a good pillar, but when every route is optional, no route is *pressing*, and the factory
   loop (throughput, ratios, scale) is never really tested. Factory games are fun when the factory is *the* answer
   to a demand. Suggestion: make each level's Bronze need **one point from a factory-scale source** (Research,
   Requests, Clean Factory), or make Landmarks need throughput (a stage that wants 200 of something, not 20).
2. **No pressure on throughput.** Ore never runs out (D69), there are no rate targets, and research is one sample a
   second whatever you build. A bigger factory makes things *sooner*, never *possible*. The Requests and Endless
   Research are the only scale sinks. This is the heart of the genre and it's currently the softest part.
3. **Breadth is outrunning depth.** Two levels already hold 36 buildings, 24 items, 23 research nodes, 12 Victory
   Point sources, 7 tools, power, water, farming, regrowth, weather, bees, dye, ruins, Landmarks, Requests, Hearts
   and Remedies. On a 3.5" screen with a D-pad, that's a lot of menus. Several systems have one use each (Salt tool,
   Fertilize tool, dye colours). Candidates to merge or cut: **Fertilize into Water** (one "tend" tool), **dye
   colours down to one or cut painting**, **the Bench/Statue/Fountain set down to one or two**, **Brick Furnace and
   Geared Drill tiers** (do they create decisions, or just upgrades?).
4. **Threat is thin.** One enemy (the Smogling), one turret, one wall, and a laser. Night is the only rhythm. On
   Standard the danger is a toll, not a decision. If the game wants tension, the Blight spreading (and *where* you
   pollute) is the better lever than more enemies.
5. **Night now slows crafting and mining** (D101). It's thematic and I built it, but on Standard and Wild, night is
   also when Smoglings attack, so the player is weakest exactly when pressed. Watch for this feeling unfair in your
   playtest.
6. **Every level starts from zero, including research.** It was a deliberate pillar (D21), and it's fine for the
   factory, but now the story is continuous: the same Archivist, the same Sprig, a new valley, no memory of what
   was built. The game should say something about why (see §3).
7. **The tutorial teaches the wrong win.** Level 0 ends with researching **Victory**; Levels 1 and 2 have no Victory
   research and are won with Victory Points. A new player learns a rule that's immediately replaced.

## 3. Story

### Amount
Level 1 has an opening and 4 pages; Level 2 has an opening, 5 pages, the lost drone and two Archivist scenes.
That's about right for Act I, and your decision to keep Level 3 sparse (D106) is wise. **The real issue isn't
amount, it's delivery:**
- **It's almost all text on a 240-pixel screen.** "Show, don't tell" currently means "found text" rather than
  "telling text". Journal pages are better than exposition, but they're still reading. The lost drone is the first
  thing the *world* shows, and it's the strongest beat in the game. More of that: ruins that look like what
  happened (the greenhouse's sealed room, a coal engine bolted onto the water wheel, pump pipes running into the
  Blight), drone shells visible before they're explained, a Heart-shaped scar where you killed one.
- **It's all optional.** Every page needs a restored ruin; the drone needs a detour to the Blight. A player chasing
  Bronze by Requests and research could finish Level 2 having read nothing. That suits a cozy game, but then the
  *must-see* beats (the lost drone, the Archivist's "Sprig Drone") need to be impossible to miss.

### Consistency (holes to fix before Act II)
1. **How does the Vault get to Copper Creek?** Level 2 opens in a new valley with the same Archivist and a new Core.
   Is it a network of Vaults the Archivist can wake in turn? Is the Core carried? Right now the Seed Vault is both
   "this valley's" and portable.
2. **When was this Vault woken?** The World Tree's tag says *"If this tree goes dark, wake the Vault"* and it went dark
   in 2161; the lost drone's log is from 2297. So this Archivist has been running, and pairing with Sprig Drones, for
   a long time. That fits the twist, but then **who were this Archivist's earlier Sprig Drones?** (D106 says the lost
   ones belong to other Archivists.)
3. **"Victory Points are reports"** works, but the word *Victory* is a game word the story never earns. The Archivist
   could call them reports, and the UI keep "Victory Points".
4. **The Remedy recipe** (Salt, Minerals, Riverbank Samples) is the apothecary's, from 2138; Riverbank Samples are a
   Tree of Life research item. A small anachronism, worth smoothing if you notice it.

### Voice
The rules are good and the Level 1–2 text follows them. Two cautions: the Archivist's coldness can tip into a
running joke if every line is a refusal (vary it with plain, useful lines), and Sprig's naive misreads work best
sparingly (one per page at most, already the case).

## 4. Music

**The idea is the best thing in the game.** The execution has risks I can't check from here:
1. **One 21-second song for the entire game.** Every level, every hour, the same 16 bars. Variants, night, minor and
   weather change the colour, but the harmony repeats every 21 seconds. In a game people play for hours, that's the
   single biggest music risk. Fixes that keep "one song": a longer form (a C section or a quiet breakdown every few
   loops), or a per-level key change.
2. **The parts are generated from chord tones.** That guarantees nothing clashes, but it also tends towards
   pleasant-and-generic. The written melodies (the arpeggio flute, the clarinet) are the most characterful parts;
   more hand-written lines, fewer generated ones, would help.
3. **Untested on the device:** timing on the Rotate, whether the reverb effect exists there, and **a new audio source
   is cloned for every note** (about 10 a second), which on Android could cause garbage-collection hitches. Pooling
   sources per sample is a cheap fix to do before it bites.
4. **The minor-key mapping is mechanical** (move a semitone down unless the chord keeps it). Some voicings will sound
   odd; your ear will tell.
5. **Balance by measurement.** I levelled everything by RMS; the real mix needs your ears.

## 5. Code

**Strengths:** the simulation is pure Lua and deterministic, levels and dialogue are data, 240 headless tests run
in seconds, and every decision is written down. That's a healthy base for a long project.

**Weaknesses:**
1. **`src/app/states/play.lua` is 2,675 lines** with 92 functions and about 80 fields of shared state. Story
   triggers, music mixing, Victory Points, dev switches, corpses, weather hooks and UI all live there. It's where
   bugs will hide and where changes get slow. Split out at least: the story (pages, logs, corpses), the music mix,
   and the dev switches (there are 36 `FL_*` switches across the code).
2. **The newest logic is the least tested.** Tests cover the simulation and data well, but the story triggers, the
   corpse scenes, stingers and the music mix live in the play state and are only checked by headless runs and
   screenshots.
3. **Saves have no migration path.** Renamed story ids (the old ruin memories) are silently orphaned. Fine now; it
   will matter once you have real saves you care about.
4. **Hard-coded rules in odd places**, such as which buildings count as "working" for the music, written as a list
   of type checks in the play state rather than data on the buildings.
5. **My own process:** I've made a lot of edits by scripted text replacement, which is fast but brittle (one failed
   this session and needed a redo). Splitting `play.lua` would make careful edits easier too.

## 6. Direction

**Mostly right, with one strong warning.** The overhaul gave the game goals, the music and story gave it a soul,
and both are going somewhere good. But:
- **104 decisions, six playtests.** The ratio is backwards. Several whole systems (power, weather, decorations, the
  music rebuild, the story) have never been played on the device.
- **Level 3 shouldn't be designed until this playtest has been digested.** If Level 2 already feels busy (you said so
  yourself, D106), the answer is cutting, not pacing.

## 7. Questions worth asking yourself in this playtest
1. In the first ten minutes of Level 1, what do you *want* to do next, without the tips?
2. Did you ever need a bigger factory, or just a factory?
3. Which Victory Point sources did you go for, and which did you ignore? (The ignored ones are candidates to cut.)
4. Did the night feel cozy or punishing?
5. Did you read the pages, or skip them? Did the lost drone land?
6. After 30 minutes, are you tired of the song?
7. What did you open the menus for, and how often?
8. Would you describe the game to a friend as cozy, or as mysterious? (If "cozy", the mystery isn't landing yet.)

## 8. What I'd do next, in order
1. **Feature freeze** until this playtest is digested.
2. **Cut or merge** the systems your playtest shows nobody needs (my candidates: painting and dye colours, the
   Fertilize and Salt tools as separate tools, some decorations, the building tiers if they don't create decisions).
3. **Give the factory a reason to grow:** one factory-scale requirement for Bronze, or Landmarks that need volume.
4. **Make the must-see story beats unmissable,** and add more *shown* story (ruins that look like their page).
5. **Make the song longer** (a C section or breakdown), and **pool audio sources** before the device stutters.
6. **Fix the tutorial's win** (end on a Victory Point, not Victory research).
7. **Split `play.lua`**, starting with the story and the music mix.
8. Answer the two story holes (how the Vault moves; who this Archivist's earlier Sprig Drones were) before Act II.
