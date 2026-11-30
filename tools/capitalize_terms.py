"""Capitalize things that are in the game, wherever they appear in text (D95):
"conveyor belts" -> "Conveyor Belts", "iron ore" -> "Iron Ore", "mine copper" ->
"mine Copper". General words stay lower case ("a drill", "the furnace").

    python3 tools/capitalize_terms.py [--dry] files...

Only touches double-quoted strings that are text: they contain an upper-case letter
(sentence case) and aren't ids ("iron_ore", "kit:conveyor"). All-lower-case strings
are left alone (icon keys like "iron ore" are ids too).
"""
import re, sys

# The game's things, as they should be written. Longest first wins.
TERMS = """
Conveyor Belt|Fast Belt|Underground Belt|Junction|Chest|Splitter|Burner Drill|Geared Drill|Electric Drill
Stone Furnace|Brick Furnace|Fabricator|Stone Crusher|Lamp|Bramble Hedge|Pebble Thrower|Greenhouse|Water Pump
Underground Pipe|Pipe|Irrigator|Bloom Sprinkler|Harvester|Power Pole|Wind Turbine|Battery|Batteries|Flower Bed|Beehive
Fence|Stone Path|Bench|Statue|Fountain|Seed Vault|Core
Iron Ore|Copper Ore|Salt Rock|Minerals|Salt|Coal|Stone Brick|Stone|Iron Plate|Copper Plate|Gear|Dirt|Iron|Copper
Pip Seed|Sprout Seed|Grass Seed|Grassland Sample|Riverbank Sample|Nature Sample|Remedy|Remedies
Red Flower|Yellow Flower|Blue Flower|Red Dye|Yellow Dye|Blue Dye|Pip plant
Sprig|Archivist|Directive|Blight Heart|Heart|Blight|Smogling|World Tree|World Tree Sapling|Copper Creek
Old Water Wheel|Water Wheel|Old Greenhouse|Old Observatory|Observatory|Old Pump House|Pump House|Old Apothecary
Apothecary|Old Fountain|Victory Points|Victory Point|Victory|Endless Research|Archivist's Request|Hold the Line
Clean Factory|Clean Power|Pollinators|Rare Visitor|Freeplay|Story Mode|Relaxed|Standard|Wild
Cultivation|Irrigation|Logistics II|Copper and Gears|Salting|Regrowth|Long Suction|Electricity|Wind Power
Research Speed|Drill Speed|Furnace Speed|Drone Tune-up
Hotbar|Tool Bar|Build Bar|Building Kit|Plant tool|Paint tool|Salt tool|Remedy tool|Fertilize tool|Water tool|Till tool
Items tab|Craft tab|Hotbar tab|Research tab|Decor tab
Level 0|Level 1|Level 2|Level 3|Level 4|Level 5|Level 6|Level 7
"""
TERMS = sorted({t.strip() for l in TERMS.strip().splitlines() for t in l.split("|") if t.strip()}, key=len, reverse=True)
CANON = {t.lower(): t for t in TERMS}
RE = re.compile(r"(?<![A-Za-z0-9_'\-\[])(" + "|".join(re.escape(t) for t in TERMS) + r")((?:e)?s)?(?![A-Za-z0-9_])", re.I)
STR = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def fix(s):
    def sub(m):
        t = CANON[m.group(1).lower()]
        return t + (m.group(2) or "").lower()
    return RE.sub(sub, s)


def is_text(s):
    if not re.search(r"[A-Z]", s):
        return False                                     # ids, icon keys, sprite names
    if re.fullmatch(r"[A-Za-z0-9_:.%\-]+", s) and ("_" in s or ":" in s):
        return False
    return True


def process(path, dry):
    src = open(path, encoding="utf-8").read()
    out, i, changes = [], 0, []
    L = len(src)
    while i < L:
        if src.startswith("--", i):
            j = src.find("]]", i) + 2 if src.startswith("--[[", i) else src.find("\n", i)
            j = L if j < 0 or j < i else j
            out.append(src[i:j]); i = j; continue
        if src[i] == '"':
            m = STR.match(src, i)
            if m:
                s = m.group(1)
                if is_text(s):
                    n = fix(s)
                    if n != s:
                        changes.append((s, n)); s = n
                out.append('"' + s + '"'); i = m.end(); continue
        out.append(src[i]); i += 1
    if dry:
        for a, b in changes:
            print(f"{path}:\n  - {a}\n  + {b}")
    else:
        open(path, "w", encoding="utf-8").write("".join(out))
    return len(changes)


if __name__ == "__main__":
    dry = "--dry" in sys.argv
    files = [f for f in sys.argv[1:] if f != "--dry"]
    print(sum(process(f, dry) for f in files), "strings", file=sys.stderr)
