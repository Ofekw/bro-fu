"""Can somebody tell who has taken a prize, and what it was? taken.py pack BASE NEW | mark TOKEN TOKEN. Two judges, each sees every moment only once: half of them today, half of them new."""
import collections, json, random, secrets, sys
from pathlib import Path
F = Path(__file__).resolve().parent; sys.path.insert(0, str(F / "deep/tools"))
import clutter
clutter.gear()
import numpy as np
from PIL import Image, ImageDraw, ImageFont
STORE = Path.home() / "AppData/Local/bro-fu"; NAMES = {"1": "green", "2": "red", "3": "blue", "4": "yellow"}; PERKS = ["DOUBLE", "TWIN", "GIANT", "SPLIT", "HOOK", "BOUNCE", "PIERCE", "BLAST"]
def folder(name): return next((F / "runs" / name).glob("*/clutter.json")).parent
def shot(strip, i, eye): return Image.fromarray(clutter.on_screen(clutter.glimpse(clutter.LIGHT[strip[360 * i:360 * (i + 1)]], eye))).resize(clutter.COUCH, Image.LANCZOS)
def load(name):
    at = folder(name); taken = json.loads((at / "taken.json").read_text(encoding="utf-8")); return {(m["seed"], m["tick"]): (name, at, m, taken[f"{m['seed']}:{m['light']}:{m['tick']}"]) for m in json.loads((at / "clutter.json").read_text(encoding="utf-8"))["moments"]}
def pack(names):
    sets = [load(n) for n in names]; keys = [k for k in sets[0] if k in sets[1]]; random.Random(31).shuffle(keys); print(len(keys), "moments in both")
    for judge in (0, 1): make([(k, *sets[(i + judge) % 2][k]) for i, k in enumerate(keys)])
def make(all_):
    token = secrets.token_hex(4); out = STORE / "packs" / f"taken-{token}"; out.mkdir(parents=True); key = {"pack": str(out), "sheets": {}}; lines = []
    for n, (k, name, at, m, t) in enumerate(all_, 1):
        strip = np.asarray(Image.open(at / f"{m['name']}-frames.png").convert("RGB")); top, gap = 22, 14; w, h = clutter.COUCH[0] + gap, clutter.COUCH[1] + top + gap; page = Image.new("RGB", (3 * w, h), "#20242c"); pen = ImageDraw.Draw(page); you = f"P{random.Random(k[0]).choice(t['eyes'])}"
        for c, i in enumerate((3, 4, 5)):
            spot = m["there"][i][you][0]; page.paste(shot(strip, i, (spot[0] * 2, spot[1] * 2)), (c * w, top)); pen.text((c * w + 5, 1), str(c + 1), "white", ImageFont.load_default(17))
        page.save(out / f"{n:02}.jpg", quality=92); key["sheets"][f"{n:02}"] = {"set": name, "seed": k[0], "tick": k[1], "you": you, "who": f"P{t['who']}", "near": [f"P{o}" for o in t["near"]], "what": t["what"]}; lines.append(f"- `{n:02}.jpg`: you're {you}, the {NAMES[you[1]]} one.")
    (out / "brief.md").write_text(f"""# Who took it?

Bro-Fu is a couch brawler for four players, everybody on their own. You're one of them, sitting on the couch a few steps from the screen. Each
sheet in this folder shows three looks in a row, a third of a second apart. They look the way they do to you: small, and only sharp where your
eyes are, on your own fighter. All the rest is a blur, as it is in the corner of your eye. That's the point of this test.

- Open each sheet once, in order. Never open it again, and don't enlarge, crop, sharpen or measure anything, by hand or with a program.
- Answer from what you've seen, before you open the next sheet. Don't puzzle over it: a player has no time for that.
- If you can't tell, say "lost". A wrong guess is no better than that.
- Use nothing but the files in this folder. Don't look for the game, its code or anything else on this computer.

P1 is green, P2 red, P3 blue and P4 yellow. Everyone has one sword of light in that color, and their number in that color floats over their
head. Now and then a power-up for the sword hangs on the map: a white sign on a dark, round plate. Whoever touches it first has it. Between
the first and the last look of every sheet somebody has taken one.

## What to answer for each sheet

- **who**: who has taken it: "P1", "P2", "P3", "P4" or "lost".
- **what**: which one it was: {", ".join(f'"{p}"' for p in PERKS)} or "lost".

Write all of it to `{out / "answers.json"}` as JSON, in this form. These answers are made up:

```json
{{"01": {{"who": "P3", "what": "HOOK"}}, "02": {{"who": "lost", "what": "GIANT"}}, "why": "..."}}
```

"why" is for the end: what did you go by, and what made it hard to tell? The worst first.

Then reply with one line that says you're done. Don't explain anything there.

## The sheets

""" + "\n".join(lines) + "\n", encoding="utf-8")
    (STORE / "clutter" / f"taken-{token}.txt").write_text(json.dumps(key), encoding="utf-8"); print(token, len(all_), "sheets", collections.Counter(s["set"] for s in key["sheets"].values())); print(f"Read {out}\\brief.md and do what it says.")
def mark(tokens):
    rows = {}; whys = []
    for token in tokens:
        key = json.loads((STORE / "clutter" / f"taken-{token}.txt").read_text(encoding="utf-8")); said = json.loads((Path(key["pack"]) / "answers.json").read_text(encoding="utf-8")); whys.append(said.get("why"))
        for n, s in key["sheets"].items():
            a = said.get(n, {}); rows[(s["set"], s["seed"], s["tick"])] = ("right" if a.get("who") == s["who"] else "lost" if a.get("who", "lost") == "lost" else "the one beside" if a["who"] in s["near"] else "somebody else", "right" if a.get("what") == s["what"] else "lost" if a.get("what", "lost") == "lost" else f"{s['what']} taken for {a['what']}")
    names = sorted({k[0] for k in rows})
    for s in names: print(s, "who:", dict(collections.Counter(v[0] for k, v in rows.items() if k[0] == s)), " what:", dict(collections.Counter(v[1] for k, v in rows.items() if k[0] == s)))
    both = collections.Counter((rows[k][0] == "right", rows[(names[1], *k[1:])][0] == "right") for k in rows if k[0] == names[0]); print(f"who: only in {names[0]} {both[(True, False)]}, only in {names[1]} {both[(False, True)]}, both {both[(True, True)]}, neither {both[(False, False)]}"); print(*("why: " + str(w) for w in whys), sep="\n")
if sys.argv[1] == "pack": pack(sys.argv[2:])
else: mark(sys.argv[2:])
