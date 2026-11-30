"""One-off: turn the game's ALL-CAPS text into normal capitalization (playtest).

    python3 tools/recase.py [--dry] files...

Every double-quoted Lua string that is all caps (2+ capital letters, no lower-case
letters outside format codes like %d) is rewritten:
  * after `name =` / `title =` (names of buildings, items, research, ruins...):
    Title Case ("OLD WATER WHEEL" -> "Old Water Wheel");
  * anything else: sentence case, keeping proper nouns and game terms capitalized
    (Sprig, the Core, Pip Seed, Stone Furnace...) and button names (A, B, X, Y, L1,
    R1, D-pad, Start, Select) as buttons.
A dialogue tag at the start ("[directive] ") is kept. --dry prints old -> new.
"""
import re, sys

SMALL = {"of", "and", "the", "a", "an", "to", "in", "on", "for", "or", "at", "by"}
KEEP_UPPER = {"II", "III", "IV", "FPS", "KB", "MB", "AI", "HP", "VP", "OK", "UI", "LUA", "APK", "WIP"}

# game terms capitalized inside sentences (matched case-insensitively, longest first;
# a plural "s"/"es" may follow)
TERMS = """
Sprig|Core|Archivist|Directive|Seed Vault|Vault|Blight Heart|Heart|Smogling|Blight|World Tree|Copper Creek
First Light|Wake Up|Freeplay|Story Mode|Victory Points|Victory Point|Bronze|Silver|Gold|Relaxed|Standard|Wild
Endless Research|Archivist's Request|Hold the Line|Clean Power|Clean Factory|Pollinators|Rare Visitor|Landmark
Burner Drill|Geared Drill|Electric Drill|Stone Furnace|Brick Furnace|Stone Crusher|Fabricator|Greenhouse
Water Pump|Underground Pipe|Underground Belt|Irrigator|Bloom Sprinkler|Harvester|Pebble Thrower|Bramble Hedge
Power Pole|Wind Turbine|Battery|Flower Bed|Beehive|Stone Path|Fast Belt
Pip Seed|Sprout Seed|Grass Seed|Stone Brick|Grassland Sample|Riverbank Sample|Nature Sample|Remedy|Minerals|Salt
Old Water Wheel|Water Wheel|Old Greenhouse|Old Observatory|Observatory|Old Pump House|Pump House|Old Apothecary|Apothecary
World Tree Sapling|Old Fountain
Cultivation|Logistics II|Copper and Gears|Salting|Regrowth|Long Suction|Wind Power|Research Speed|Drill Speed|Furnace Speed
Drone Tune-up|Plant tool|Paint tool|Salt tool|Remedy tool|Craft tab|Research tab|Hotbar tab|Items tab|Decor tab
Level 0|Level 1|Level 2|Level 3|Level 4|Level 5|Level 6|Level 7
"""
TERMS = sorted({t.strip() for line in TERMS.strip().splitlines() for t in line.split("|") if t.strip()},
               key=len, reverse=True)
TERM_RE = re.compile(r"(?<![A-Za-z'])(" + "|".join(re.escape(t) for t in TERMS) + r")(e?s)?(?![A-Za-z])", re.I)
CANON = {t.lower(): t for t in TERMS}

A_PREV = {"press", "hold", "tap", "then", "release"}
A_NEXT = {"on", "to", "and", "again", "button", "or"}


def title(s):
    words = s.split(" ")
    out = []
    for i, w in enumerate(words):
        lw = w.lower()
        if w.upper() in KEEP_UPPER and w.isalpha():
            out.append(w.upper())
        elif i > 0 and lw in SMALL:
            out.append(lw)
        else:
            out.append(cap_word(lw))
    return " ".join(out)


def cap_word(w):
    # capitalize the first letter (after leading punctuation), keep the rest
    for i, ch in enumerate(w):
        if ch.isalpha():
            return w[:i] + ch.upper() + w[i + 1:]
    return w


def sentence(s):
    tag = ""
    m = re.match(r"^(\[[a-z]+\]\s*)", s)
    if m:
        tag, s = m.group(1), s[m.end():]
    low = s.lower()
    # format codes back as they were (%S -> %s is fine; keep %d etc. lower-case)
    # sentence starts
    chars = list(low)
    # a fragment joined onto other text (" IS READY", ": FABRICATE ...") starts lower-case
    start = not (low[:1] in " :,·-" and not tag)
    for i, ch in enumerate(chars):
        if ch.isdigit() or ch in "+%":
            start = False                                 # "1 point", "+%d points": no capital after a number
        elif ch.isalpha():
            if start:
                chars[i] = ch.upper()
                start = False
        elif ch in ".!?":
            # "...": not an end if followed by a letter directly
            nxt = low[i + 1] if i + 1 < len(low) else " "
            ellipsis = ch == "." and i >= 2 and low[i - 2:i + 1] == "..."
            if nxt in " \n" and not ellipsis:            # (after "..." the sentence goes on)
                start = True
        elif ch == "%" and i + 1 < len(low):
            pass
    out = "".join(chars)
    # don't capitalize a format code's letter (e.g. "%d" at a sentence start)
    out = re.sub(r"%([0-9.\-]*)([A-Za-z])", lambda m: "%" + m.group(1) + m.group(2).lower(), out)
    # terms
    def term(m):
        t = CANON[m.group(1).lower()]
        return t + (m.group(2) or "").lower()
    out = TERM_RE.sub(term, out)
    out = re.sub(r"(?<![A-Za-z])remedies(?![A-Za-z])", "Remedies", out)
    # keep a sentence-start term's first letter up (already up) / small fixes
    out = re.sub(r"(?<![A-Za-z])i(?![A-Za-z])", "I", out)                 # "i" -> "I" ("i'm", "i'll")
    out = re.sub(r"(?<![A-Za-z])i'(m|ll|ve|d)", lambda m: "I'" + m.group(1), out)
    out = re.sub(r"(?<![A-Za-z0-9])([lr])([123])(?![A-Za-z0-9])", lambda m: m.group(1).upper() + m.group(2), out)
    out = re.sub(r"(?i)\bd-pad\b", "D-pad", out)
    out = re.sub(r"(?i)(?<![A-Za-z])a/b(?![A-Za-z])", "A/B", out)
    out = re.sub(r"(?i)(?<![A-Za-z])l/r(?![A-Za-z])", "L/R", out)
    for w in sorted(KEEP_UPPER, key=len, reverse=True):
        out = re.sub(r"(?i)(?<![A-Za-z])" + w + r"(?![A-Za-z])", w, out)
    # buttons: X, Y, B are never words; A only where it's clearly the button
    out = re.sub(r"(?<![A-Za-z'])([xyb])(?![A-Za-z'])", lambda m: m.group(1).upper(), out)
    tokens = re.split(r"(\s+)", out)
    words = [t for t in tokens]
    for i, t in enumerate(words):
        core = t.strip("(),.:;!?")
        if core.lower() != "a" or t.strip() == "":
            continue
        prev = next_ = ""
        j = i - 1
        while j >= 0 and words[j].strip() == "": j -= 1
        if j >= 0: prev = words[j].strip("(),.:;!?").lower()
        j = i + 1
        while j < len(words) and words[j].strip() == "": j += 1
        if j < len(words): next_ = words[j].strip("(),.:;!?").lower()
        button = (prev in A_PREV or next_ in A_NEXT or t.endswith((",", ")", ":", ".")) or t.startswith("(")
                  or j >= len(words))
        if button:
            words[i] = t.replace("a", "A", 1) if "a" in t else t
    out = "".join(words)
    # Start / Select as buttons: in parentheses, or after press/hold
    out = re.sub(r"\((start|select)\)", lambda m: "(" + m.group(1).capitalize() + ")", out, flags=re.I)
    out = re.sub(r"(?i)\b(press|hold) (start|select)\b", lambda m: m.group(1) + " " + m.group(2).capitalize(), out)
    # a sentence that starts with a lower-case term/button stays capitalized
    out = cap_word(out) if out[:1].isalpha() and out[:1].islower() and not tag else out   # (only when it starts with a letter)
    if tag and out[:1].islower():
        out = cap_word(out)
    return tag + out


def needs(s):
    if re.fullmatch(r"[A-Z0-9_]+", s) and "_" in s:     # an identifier (FL_SEED...), not text
        return False
    letters = re.sub(r"%[0-9.\-]*[A-Za-z]", "", s)
    letters = re.sub(r"^\[[a-z]+\]", "", letters)
    if re.search(r"[a-z]", letters):
        return False
    return len(re.findall(r"[A-Z]", letters)) >= 2 and re.search(r"[A-Z]{2}", letters) is not None


STR = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def process(path, dry):
    src = open(path, encoding="utf-8").read()
    out, i, n = [], 0, 0
    changes = []
    L = len(src)
    while i < L:
        if src.startswith("--", i):                       # comment: copy as is
            if src.startswith("--[[", i):
                j = src.find("]]", i)
                j = L if j < 0 else j + 2
            else:
                j = src.find("\n", i)
                j = L if j < 0 else j
            out.append(src[i:j]); i = j; continue
        if src[i] == "'":                                 # single-quoted string: copy
            j = i + 1
            while j < L and src[j] != "'" and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            out.append(src[i:j + 1]); i = j + 1; continue
        if src[i] == '"':
            m = STR.match(src, i)
            if m:
                s = m.group(1)
                if needs(s):
                    before = src[max(0, i - 12):i]
                    new = title(s) if re.search(r"\bname\s*=\s*$", before) else sentence(s)
                    if new != s:
                        changes.append((s, new)); n += 1
                    s = new
                out.append('"' + s + '"'); i = m.end(); continue
        out.append(src[i]); i += 1
    if dry:
        for a, b in changes:
            print(f"{path}: {a!r}\n    -> {b!r}")
    else:
        open(path, "w", encoding="utf-8").write("".join(out))
    return n


if __name__ == "__main__":
    dry = "--dry" in sys.argv
    files = [f for f in sys.argv[1:] if f != "--dry"]
    total = sum(process(f, dry) for f in files)
    print(f"{total} strings", file=sys.stderr)
