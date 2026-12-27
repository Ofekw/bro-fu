"""Measures how easy a busy fight between four players is to follow from the couch.

    python tools\\clutter.py gate OUT                                  does your working tree pass, next to main?
    python tools\\clutter.py draw OUT                                  the busiest moments of your working tree
    python tools\\clutter.py draw OUT --rev=origin/main                the same for another version
    python tools\\clutter.py draw NEW --like=OLD                       the very same moments as in another set
    python tools\\clutter.py show OLD NEW                              the numbers of some sets, side by side
    python tools\\clutter.py pack OUT                                  turns the pictures into a test for a judge
    python tools\\clutter.py mark PACK                                 marks what the judge wrote

`draw` plays two dozen matches, finds the busiest second and a half of each and keeps the worst, half of them by day and half
by night. Then it draws them over and over and tells you three things:

- FOUND is the one to go by. You look at your own fighter, and everything else gets as blurred as it is in the corner of
  your eye. How many of the others can you still find, and how many of the swords that lie about? A computed player looks
  for them and for the numbers over their heads. It has learned from other moments in the same light what all of that looks
  like from there. In the same 16 moments, four judges on gpt-6.3-astra found 79% of the bros and 90% of four robots in one
  color each. It found 82 and 91%.
- LOUD says what the loudest spots on the screen belong to: whatever moves, glows or stands out the most.
- The sheets are for a judge, with questions only the game knows the answers to: six pictures in a row, as small and as
  sharp as they are from the couch.

--each leaves things out one at a time, from the blood to the clouds, to find out what hides people the most.

`gate` draws the same moments of the sword game from your working tree and from the version of main that you started from, so
only your own changes count. It says in one line whether yours is as easy to follow, and saves the two moments that got worse
the most side by side as gate.jpg. With other rules the same moments show other fights, so then each version gets its own.

It draws thousands of pictures, so run it on GitHub:

    python bench.py arm C:\\shots\\mine --minutes=45 "python tools\\clutter.py gate OUT"
"""
import argparse
import collections
import json
import os
import secrets
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
DRIVER = HERE.parent / "tests" / "clutter.gd"
STORE = Path(os.environ.get("LOCALAPPDATA", tempfile.gettempdir())) / "bro-fu"
KEYS = STORE / "clutter"

SCREEN = (1280, 720)
SMALL = (640, 360)  # What clutter.gd saves, and what the numbers are measured on.
TINY = (320, 180)  # What the computed player looks at.
COUCH = (480, 270)  # What the judge sees.
# Six pictures, 18 ticks (0.3 seconds) apart.
FRAMES, STEP = 6, 18
SPAN = (FRAMES - 1) * STEP
WATCH = 6  # Ticks between two looks at who is where. Movement is measured over as many: a tenth of a second.
SEEDS = "108,204,12,77,31,5,8,41,3,16,22,27,9,14,19,33,2,11,24,7,6,10,15,28"
LIGHTS = {"day": 1, "night": 2}

# What the fight is about. The rest of the picture is there to look good and stay out of the way.
MATTERS = ["fighters", "shots", "swords", "verdict", "beams", "prize", "gold"]
# What can be left out one at a time, by the names in clutter.gd.
THINGS = ["fighters", "shots", "swords", "prize", "tags", "darts", "signs", "words", "score", "spray", "stains", "bodies", "keepsakes", "rubble",
          "dust", "sparks", "bursts", "guards", "wakes", "splinters", "confetti", "blasts", "trails", "flashes", "glow", "lamps",
          "targets", "ways", "calls", "beams", "arrows", "loose", "stones", "props", "rock", "calm", "shake", "weather", "clouds",
          "balloons", "train", "viaduct", "valley", "sun", "stars", "canyon", "hud"]
# How busy a moment is: what each thing that happens adds. Anything new counts as 1.
WEIGHT = collections.defaultdict(lambda: 1.0, {
    "ko": 8, "disarm": 5, "blast": 4, "beam": 4, "world": 3, "roll": 2, "smash": 2, "fall": 2, "crash": 2, "hit": 2, "absorb": 2, "rally": 2,
    "clash": 2, "stomp": 2, "bite": 2, "rise": 2, "rescue": 2, "pickup": 2, "parry": 2, "knock": 2, "boop": 2, "split": 1.5,
    "loose": 1.5, "dig": 0.7, "throw": 0.7, "slash": 0.5, "fetch": 0.3, "dash": 0.3, "stick": 0.2, "whistle": 0.2,
    **dict.fromkeys(["jump", "land", "flip", "kick", "coil", "hop", "dodge", "miss", "grind", "plough", "volley", "bounce", "empty",
                     "loot", "perfect", "catch", "cover", "ammo", "move", "point", "burst", "comeback"], 0.1),
    **dict.fromkeys(["start", "summary", "state", "map", "go", "result", "done", "gong", "teeth", "demo"], 0.0)})
# What changed on the map, in the judge's words.
CHANGES = {
    "rock": "a piece of rock cracked loose, shook or came down",
    "dynamite": "a bundle of dynamite went off",
    "stone": "the giant round stone head started to spin or rolled",
    "turn": "the whole canyon turned round or tipped over",
    "rule": "a new rule began for everyone, such as low gravity (its name hangs in the canyon in big letters)",
    "prize": "the hanging prize was burst open, or somebody caught what was in it",
    "glass": "a glass bridge broke",
}
EVENTS = {"loose": "rock", "fall": "rock", "crash": "rock", "blast": "dynamite", "rev": "stone", "roll": "stone", "smash": "stone",
          "turned": "turn", "pickup": "prize", "glass": "glass"}
TURNS = ("SWING WORLD", "ROLL WORLD", "TILT WORLD")
# An answer is right this far from the truth, in pixels on the screen: about as far as a fighter is tall.
NEAR = 56
# A knockout that's younger than this many ticks in the last picture hasn't got its skull yet, so it counts neither way.
FRESH = 24

np = Image = None  # Only drawing and measuring need these two. See gear(), which fills them in.
ERRORS = set()  # What the game's scripts have tripped over so far, so that each of those is only printed once.


class Problem(Exception):
    """Something the person running the command can fix."""


def gear():
    """Loads numpy and Pillow, and installs them first on GitHub's computers."""
    global np, Image, ImageDraw, ImageFont, LIGHT, CONES, AXES
    try:
        import numpy
        import PIL
    except ImportError:
        if not os.environ.get("GITHUB_ACTIONS"):
            raise Problem("This needs numpy and Pillow. Run it on GitHub with bench.py, which has them.")
        subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "numpy", "pillow"], check=True)
        import numpy
    from PIL import Image, ImageDraw, ImageFont
    np = numpy
    # How much light each of the 256 values of a color stands for, and the two tables that turn light into OKLab.
    value = np.arange(256) / 255
    LIGHT = np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4).astype(np.float32)
    CONES = np.array([[0.4122214708, 0.2119034982, 0.0883024619], [0.5363325363, 0.6806995451, 0.2817188376],
                      [0.0514459929, 0.1073969566, 0.6299787005]], dtype=np.float32)
    AXES = np.array([[0.2104542553, 1.9779984951, 0.0259040371], [0.7936177850, -2.4285922050, 0.7827717662],
                     [-0.0040720468, 0.4505937099, -0.8086757660]], dtype=np.float32)


# --- Playing ---------------------------------------------------------------------------------------------------------


def play(project, seed, light, chosen, engine=("--headless",), more=(), limit=280):
    """Plays a match, unseen unless "engine" says otherwise. Returns what happened, and who was where every few ticks."""
    import quiet  # Only runs on Windows, so the rest of this file works without it.
    rules = ",".join(filter(None, [chosen["rules"], f"light:{LIGHTS[light]}"]))  # filter(None, ...) drops empty texts.
    flags = [f"--seed={seed}", f"--mode={chosen['mode']}", f"--seats={chosen['seats']}", f"--seconds={chosen['seconds']}",
             f"--rules={rules}", "--detail", f"--watch={WATCH}", *more]
    if chosen["set"]:
        flags.append(f"--set={chosen['set']}")
    flags += chosen.get("drive", [])
    code, text = quiet.godot([*engine, "--path", project, "--script", DRIVER, "--", *flags], limit)
    lines = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
    if code or not lines or lines[-1]["event"] != "summary":
        words = "\n".join(line for line in text.splitlines() if line[:1] != "{")
        raise Problem(f"The match with seed {seed} by {light} failed with code {code}:\n{words[-3000:]}")
    said = text.splitlines()
    for i, line in enumerate(said):
        # The engine carries on after these, so nobody would hear of them. The next line says where it was.
        if line.startswith("SCRIPT ERROR") and line not in ERRORS:
            ERRORS.add(line)
            print(line, *said[i + 1:i + 2], sep="\n", flush=True)  # * lays out the list as arguments of its own.
    states = {line["frame"]: line for line in lines if line["event"] == "state"}
    return {"seed": seed, "light": light, "events": [line for line in lines if line["event"] != "state"], "states": states}


def busiest(match):
    """The busiest stretch of a match, as (how busy, its last tick). All four have to be in it when it begins."""
    states = match["states"]
    heat = collections.Counter()
    for event in match["events"]:
        # Whatever happens counts for the look at the map right after it.
        heat[-(-event.get("frame", 0) // WATCH) * WATCH] += WEIGHT[event["event"]]  # -(-a // b) rounds up.
    best = (0.0, 0)
    for last in states:
        looks = [states.get(tick) for tick in range(last - SPAN, last + 1, WATCH)]
        if None in looks or len({look["map"] for look in looks}) > 1 or not all(look["live"] for look in looks):
            continue
        standing = [sum(one["up"] for one in look["fighters"]) for look in looks]
        if standing[0] < len(looks[0]["fighters"]):
            continue
        flying = statistics.mean(len(look["shots"]) + 2 * len(look.get("swords", [])) for look in looks)
        busy = sum(heat[tick] for tick in range(last - SPAN + WATCH, last + 1, WATCH)) + statistics.mean(standing) + flying
        best = max(best, (busy, last))  # Tuples compare by their first entry, then by the next.
    return best


def seen(one):
    """Where somebody is on the screen, or None if there's nothing of them left to see."""
    places = one["at"] if one["up"] else one.get("head")
    return places[0] if places else None


def course(match, last):
    """Where everybody is in the six pictures that end at this tick."""
    return [{f"P{one['player']}": seen(one) for one in match["states"][last - SPAN + i * STEP]["fighters"]} for i in range(FRAMES)]


def lost(state):
    """Everywhere the swords show that nobody holds, by the number of whose they are. With power-ups somebody can have two of
    them out there, or throw three at once. Those extra ones are gone as soon as they land, so on their own they don't count."""
    places, real = {}, set()
    for one in state.get("swords", []):
        if one.get("golden"):
            continue  # Anybody can take that one, so it isn't lost.
        places.setdefault(one["player"], []).extend(one["at"])  # setdefault returns what's there already, or puts [] there first.
        if one["at"] and not one.get("spare"):
            real.add(one["player"])
    return {player: at for player, at in places.items() if player in real}


def truth(match, last):
    """The answers to every question about the two seconds that end at this tick."""
    end = match["states"][last]
    window = [event for event in match["events"] if last - SPAN < event.get("frame", 0) <= last]
    changes = {EVENTS[event["event"]] for event in window if event["event"] in EVENTS}  # A set, like HashSet.
    for event in window:
        if event["event"] == "world" and event.get("world", "NORMAL") != "NORMAL":
            changes.add("turn" if event["world"] in TURNS else "rule")
        # A prize that changes the world only does it a second after somebody caught it.
        if event["event"] == "omen" and "player" in event:
            changes.add("prize")
    burst = [match["states"][tick].get("burst", False) for tick in range(last - SPAN, last + 1, WATCH)]
    if True in burst and not burst[0]:
        changes.add("prize")
    places = {}
    for one in end["fighters"]:
        places[f"P{one['player']}"] = {"at": one["at"] if one["up"] else one.get("head", []), "in": one["up"]}

    def pairs(kind, since=last - SPAN):
        return [[f"P{event['player']}" if "player" in event else "nobody", f"P{event['target']}"]
                for event in window if event["event"] == kind and event["frame"] > since]

    def disarms():
        """A cut knocks a sword away, and so does whatever knocks them down while they hold it."""
        def armed(name, tick):
            return any(one.get("armed") and f"P{one['player']}" == name for one in match["states"].get(tick, end)["fighters"])
        fallen = []
        for kind in ("knock", "boop"):
            for by, name in pairs(kind):
                at = [event["frame"] for event in window if event["event"] == kind and f"P{event['target']}" == name][0]
                if armed(name, at // WATCH * WATCH) and not armed(name, at // WATCH * WATCH + WATCH):
                    fallen.append([by, name])
        return pairs("disarm") + fallen

    return {"places": places, "knockouts": pairs("ko"), "fresh": pairs("ko", last - FRESH), "disarms": disarms(),
            "unarmed": [f"P{one['player']}" for one in end["fighters"]
                        if one["up"] and not one.get("armed", one["ammo"]) and not one["undead"]],
            "swords": {f"P{player}": {"at": at, "in": True} for player, at in lost(end).items()},
            "gold": [f"P{one['player']}" for one in end["fighters"] if one.get("golden")],
            "shots": sorted({f"P{shot['player']}" for shot in end["shots"] if shot["at"] and not shot["gun"]}),
            "changes": sorted(changes)}


# --- Drawing ---------------------------------------------------------------------------------------------------------


def draw(project, seed, light, last, things, chosen, folder):
    """Draws the moment of a match that ends at this tick, whole and with things left out. Returns the match."""
    draws = []

    def add(tick, name, without):
        draws.append({"tick": tick, "without": [*chosen["hide"], *without], "raw": str(folder / f"{tick}-{name}.rgb")})

    for i in range(FRAMES):
        tick = last - SPAN + i * STEP
        add(tick, "", [])
        if i == 3:
            draws[-1]["still"] = str(folder / "still.png")  # Index -1 is the last one.
        add(tick - WATCH, "", [])
        if i % 2 == 0:
            continue
        for at in (tick - WATCH, tick):
            add(at, "rest", MATTERS)
            for thing in things:
                add(at, thing, thing.split("+"))

    draws.sort(key=lambda entry: (entry["tick"], entry["without"] != []))  # A plain one needs no second go, so it goes first.
    plan = {"warm": 4, "stills": {str(entry["tick"]): "" for entry in draws}, "sheets": [], "clip": None, "draws": draws}
    path = folder / "plan.json"
    path.write_text(json.dumps(plan), encoding="utf-8")
    for after in ("so it's drawn again", "even the second time, so have a look at it yourself"):
        match = play(project, seed, light, chosen, ("--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync"), [f"--plan={path}"], 2400)
        missing = [entry["raw"] for entry in draws if not Path(entry["raw"]).exists()]
        if missing:
            raise Problem(f"Seed {seed} by {light} was drawn without {len(missing)} of {len(draws)} pictures.")
        if not miscolored([load(folder / f"{last - SPAN + i * STEP}-.rgb") for i in range(FRAMES)]):
            break
        print(f"Seed {seed} by {light} came out in false colors, {after}.", flush=True)
    return match, len(draws)


def miscolored(pictures):
    """Whether a run went wrong. Once in a few hundred times the graphics card reads the map's rock where the light should be that
    all the 3D shaders share. Then all of the rock is pitch black or bright yellow, and in an honest picture hardly anything is."""
    shot = np.stack(pictures)
    red, green, blue = (shot[..., i] for i in range(3))  # ... stands for all the axes before the last one.
    return (shot.max(axis=-1) < 24).mean() > 0.02 or ((red > 235) & (green > 200) & (blue < 150)).mean() > 0.06


def load(path):
    return np.fromfile(path, dtype=np.uint8).reshape(SMALL[1], SMALL[0], 3)


# --- The number ------------------------------------------------------------------------------------------------------


def lab(light):
    """OKLab: lightness and two color axes, where equal distances look about equally different."""
    return np.cbrt(np.maximum(light, 0) @ CONES) @ AXES  # @ multiplies matrices: every color by the same 3x3 table.


def blur(image, size):
    """A soft blur with this standard deviation in pixels. Three running averages in a row come out as good as a real one."""
    reach = max(1, round(((4 * size * size + 1) ** 0.5 - 1) / 2))
    span = 2 * reach + 1
    for axis in (0, 1):
        for _ in range(3):
            pad = [(0, 0)] * image.ndim
            pad[axis] = (reach + 1, reach)
            total = np.cumsum(np.pad(image, pad, mode="edge"), axis=axis, dtype=np.float64)
            # A slice with a minus sign ends that many before the end.
            image = ((total[span:] - total[:-span] if axis == 0 else total[:, span:] - total[:, :-span]) / span).astype(np.float32)
    return image


def far(difference):
    return np.sqrt((difference * difference).sum(axis=2))


# Anything fainter than this doesn't catch the eye of somebody who's fighting, so it doesn't count.
FAINT = {"moves": 0.03, "glows": 0.03, "stands out": 0.05}


def pull(before, now):
    """How strongly each spot of a picture catches the eye: because it moves, because it glows and because it stands out."""
    fine, old = blur(now, 1.0), blur(before, 1.0)
    middle, wide = blur(now, 4.0), blur(now, 12.0)
    around = blur(now[:, :, :1], 24.0)[:, :, 0]
    light = now[:, :, 0]
    maps = {"moves": far(fine - old), "glows": np.maximum(0, light - around) * np.clip((light - 0.6) / 0.3, 0, 1),
            "stands out": (far(fine - middle) + far(middle - wide)) * 0.5}
    return {name: np.maximum(0, found - FAINT[name]) for name, found in maps.items()}


# The loudest part of the screen: about as much as four fighters cover.
LOUD = 0.01


def crest(pulls):
    """Which spots are the loudest of the whole picture."""
    count = int(pulls.size * LOUD)
    least = np.partition(pulls.ravel(), -count)[-count]  # Sorted just far enough for the one that's needed.
    return pulls >= max(float(least), 1e-6)


def measure(folder, last, things):
    """For a moment, over three looks at it: how much of the loudest spots each thing is to blame for, how loud all of it is,
    and how loud everything is that doesn't matter."""
    ticks = [last - SPAN + i * STEP for i in range(1, FRAMES, 2)]

    def look(tick, name):
        return pull(lab(LIGHT[load(folder / f"{tick - WATCH}-{name}.rgb")]), lab(LIGHT[load(folder / f"{tick}-{name}.rgb")]))

    def blame(job):
        tick, name = job
        maps = look(tick, name)
        # What's left of the pull of a spot once something is gone says how much of it was that thing's doing.
        parts = {kind: float(np.clip(1 - maps[kind][loud] / whole[tick][kind][loud], 0, 1).mean()) if loud.any() else 0.0
                 for kind, loud in crests[tick].items()}
        return parts, maps if name == "rest" else None  # The maps are large, so most of them go right away.

    with ThreadPoolExecutor(4) as pool:
        whole = dict(zip(ticks, pool.map(lambda tick: look(tick, ""), ticks)))
        crests = {tick: {kind: crest(pulls) for kind, pulls in maps.items()} for tick, maps in whole.items()}
        jobs = [(tick, name) for tick in ticks for name in ("rest", *things)]
        found = dict(zip(jobs, pool.map(blame, jobs)))  # zip pairs each job up with its result.
    keep = {tick: {"": whole[tick], "rest": found[tick, "rest"][1]} for tick in ticks}
    blames = {name: {kind: 100 * statistics.mean(found[tick, name][0][kind] for tick in ticks) for kind in FAINT}
              for name in ("rest", *things)}
    # Whatever isn't there any more in the picture of the rest is what matters.
    blames["what matters"] = blames.pop("rest")
    levels = {name: {kind: statistics.mean(float(keep[tick][name][kind].mean()) * 1000 for tick in ticks) for kind in FAINT}
              for name in ("", "rest")}
    return {"blames": blames, "all": levels[""], "rest": levels["rest"]}, keep


# How strong the pull of each kind usually is, so that all three count alike when they're added up.
LEVEL = {"moves": 25.0, "glows": 14.0, "stands out": 9.0}
BODY = (18, 26)  # About the size of a fighter in the small picture.


def loudness(maps):
    """All three kinds of pull together."""
    return sum(maps[kind] / LEVEL[kind] for kind in LEVEL)


def loudest(folder, tick, seen_already):
    """Where the eyes go by themselves: to the spot that catches them most and that they haven't just been at."""
    pulls = loudness(pull(lab(LIGHT[load(folder / f"{tick - WATCH}-.rgb")]), lab(LIGHT[load(folder / f"{tick}-.rgb")])))
    # The average over a spot about as large as a fighter.
    pulls = blur(pulls, BODY[1] / 3)
    ys, xs = np.mgrid[0:SMALL[1], 0:SMALL[0]]
    for x, y in seen_already:
        pulls = np.where(np.hypot(xs - x, ys - y) < SHARP * SMALL[0] * 1.5, 0, pulls)
    y, x = np.unravel_index(int(pulls.argmax()), pulls.shape)  # argmax counts through all rows, so this turns it back into a place.
    return int(x), int(y)


def glances(folder, last, you, paths):
    """Where somebody's eyes are in each of the six pictures. Every second look is at their own fighter, and in between
    they go wherever the picture is loudest."""
    looks = []
    for i in range(FRAMES):
        spot = paths[i][you]
        own = (spot[0] // 2, spot[1] // 2) if spot else None
        if i % 2 and own:
            looks.append(own)
        else:
            looks.append(loudest(folder, last - SPAN + i * STEP, ([own] if own else []) + looks[-2:]))
    return looks


# How far from there everything is still sharp, as a share of the picture's width, and how much of a blur comes on top for
# every pixel past that.
SHARP = 1 / 16
BLURS = 0.03


def glimpse(light, spot):
    """A picture the way somebody sees it who looks at one spot of it. Both are in light, not in the 256 values of a color."""
    height, width = light.shape[:2]
    ys, xs = np.mgrid[0:height, 0:width].astype(np.float32)  # Two grids with the row and the column of each spot.
    sizes = [0, *(width / 640 * size for size in (1, 2, 4, 8, 16))]  # * lays out what's in the brackets.
    wanted = np.clip((np.hypot(xs - spot[0], ys - spot[1]) - SHARP * width) * BLURS, 0, sizes[-1] * 0.999)
    stack = [light] + [blur(light, size) for size in sizes[1:]]
    seen_as = np.zeros_like(light)
    for i in range(len(sizes) - 1):
        # Between two of these blurs it's a mix of both.
        here = (wanted >= sizes[i]) & (wanted < sizes[i + 1])
        part = ((wanted - sizes[i]) / (sizes[i + 1] - sizes[i]))[here][:, None]
        seen_as[here] = stack[i][here] * (1 - part) + stack[i + 1][here] * part
    return seen_as


def on_screen(light):
    """Light back to the 256 values of a color."""
    value = np.where(light <= 0.0031308, light * 12.92, 1.055 * np.maximum(light, 0) ** (1 / 2.4) - 0.055)
    return (np.clip(value, 0, 1) * 255 + 0.5).astype(np.uint8)


def part(numbers, name, kind=None):
    """How much of the loudest spots is down to something, in percent. Without a kind it's the average of all three."""
    return numbers["blames"][name][kind] if kind else statistics.mean(numbers["blames"][name].values())


# --- The computed player ---------------------------------------------------------------------------------------------

# Somebody counts as found if at most this many other places look more like them. That's where it finds as many as judges do.
RIVALS = 8
# A change passes unless it costs more points than this, or than one and a half times as much as the number may be off, and
# unless everything that's just there to look good gets this many times as loud.
LEAST, MOST_LOUD = 2.0, 1.1
# How far from where somebody was two looks ago it's still likely that they are, in pixels of the tiny picture.
ROAMS = 130.0
# Half of how much of the picture somebody covers there, and how far apart two places have to be to count as two.
REACH, APART = (14, 14), (12, 12)
# How much somebody's number can count against a place at most, and how much the picture is zoomed on a large map. Everybody is
# larger on a small one.
WORST, LARGE = -4.0, 0.75
# How exact eyes are: with less difference than this between two places, they look the same.
NOISE = [2e-4, 2e-4, 2e-4, 1e-4, 1e-4, 1e-4, 1e-4]
PICTURES = range(1, FRAMES, 2)  # Pictures 2, 4 and 6, counted from 0.


def shrink(rgb):
    """Half as large, still as the 256 values of a color."""
    light = LIGHT[rgb]
    return on_screen((light[0::2, 0::2] + light[1::2, 0::2] + light[0::2, 1::2] + light[1::2, 1::2]) / 4)


def whereabouts(state):
    """Everyone who's still in the fight and every sword that lies about or flies, with every place where they show."""
    found = {f"P{one['player']}": one["at"] for one in state["fighters"] if one["up"] and one["at"]}
    found.update({f"S{player}": at for player, at in lost(state).items()})
    return {name: [(x * TINY[0] // SCREEN[0], y * TINY[1] // SCREEN[1]) for x, y in places] for name, places in found.items()}


def tags(state):
    """Where the number of everyone who's still in the fight floats: left, top, width and height."""
    return {f"P{one['player']}": [side * TINY[0] / SCREEN[0] for side in one["tag"]] for one in state["fighters"] if one.get("tag")}


def around(spot, half):
    """The part of a tiny picture that lies this far round a spot, as an index for an array."""
    x, y = spot
    return np.s_[max(0, y - half[1]):y + half[1] + 1, max(0, x - half[0]):x + half[0] + 1]


def notice(rgb, eye):
    """What there is to see at every spot of a tiny picture for somebody who looks at one of them: the color there, how it
    differs from what's around, and how rough it is."""
    seen_as = lab(glimpse(LIGHT[rgb], eye))
    mean, wide = blur(seen_as, 1.5), blur(seen_as, 7.0)
    rough = np.sqrt(np.maximum(0, blur(((seen_as - mean) ** 2).sum(axis=2), 2.0)))
    return np.concatenate([mean, mean - wide, rough[:, :, None]], axis=2)  # None adds an axis, so all three have one.


def shifted(values, across, down):
    """What there is so far to the right of every spot and below it, or minus infinity past the edge."""
    height, width = values.shape
    moved = np.full(values.shape, -np.inf)
    here = np.s_[max(0, -down):height - max(0, down), max(0, -across):width - max(0, across)]
    there = np.s_[max(0, down):height - max(0, -down), max(0, across):width - max(0, -across)]
    moved[here] = values[there]
    return moved


class Glance:
    """One of the fighters looks at themselves in one picture of one moment."""

    def __init__(self, moment, light, picture, viewer, places, before, tags, zoom):
        self.moment, self.light, self.picture, self.viewer, self.places, self.before = moment, light, picture, viewer, places, before
        self.eye = places[viewer][0]
        self.others = [name for name in places if name != viewer]
        self.tags = tags
        self.size = zoom / LARGE
        # How far over somebody's middle their number floats.
        gaps = [min(abs(y - top - high / 2) for _, y in places[name]) for name, (_, top, _, high) in tags.items() if name in places]
        self.floats = round(statistics.median(gaps)) if gaps else 0

    def study(self, rgb):
        """Samples of what everybody looks like from here, and of what everything else does."""
        view = notice(rgb, self.eye)
        dice = np.random.default_rng(self.picture)
        free = np.ones(view.shape[:2], dtype=bool)
        samples = {}
        for name, places in self.places.items():
            for x, y in places:
                free[around((x, y), (round(11 * self.size), round(11 * self.size)))] = False
                if name != self.viewer:
                    rows = np.clip([y - round(3 * self.size), y, y + round(3 * self.size)], 0, TINY[1] - 1)
                    columns = np.clip([x - round(2 * self.size), x, x + round(2 * self.size)], 0, TINY[0] - 1)
                    samples.setdefault(name, []).append(view[np.ix_(rows, columns)].reshape(-1, view.shape[2]))
        for name, (left, top, wide, high) in self.tags.items():
            free[around((int(left + wide / 2), int(top + high / 2)), (int(wide / 2) + 2, int(high / 2) + 2))] = False
            if name != self.viewer:
                rows = np.clip([round(top + high * share) for share in (0.25, 0.5, 0.75)], 0, TINY[1] - 1)
                columns = np.clip([round(left + wide * share) for share in (0.2, 0.5, 0.8)], 0, TINY[0] - 1)
                samples.setdefault("T" + name[1], []).append(view[np.ix_(rows, columns)].reshape(-1, view.shape[2]))
        rows, columns = dice.integers(0, TINY[1], 500), dice.integers(0, TINY[0], 500)
        kept = free[rows, columns]
        samples["rest"] = [view[rows[kept], columns[kept]]]
        return samples

    def search(self, rgb, looks):
        """How many other places look more like each of them than the place where they are."""
        view = notice(rgb, self.eye).reshape(-1, len(NOISE))
        likely = {name: like(view, look) for name, look in looks.items()}
        ys, xs = np.mgrid[0:TINY[1], 0:TINY[0]]
        found = {}
        for name in self.others:
            if name not in likely:
                continue
            # How much more a spot looks like them than like anybody and anything else. The light of a sword is one of the places
            # that can be taken for a fighter. It's no reason to doubt the fighter's own place, and judges didn't.
            doubts = [other for key, other in likely.items() if key != name and key[0] != "T" and (name[0] == "S" or key[0] != "S")]
            score = likely[name] - np.logaddexp.reduce(doubts)
            score = score.reshape(TINY[1], TINY[0])
            mark = "T" + name[1]
            if name[0] == "P" and mark in likely:
                # A number in their color says as much as they do. It floats over their head, or under it when they walk on the ceiling.
                number = likely[mark] - np.logaddexp.reduce([likely[key] for key in likely if key != mark and key[0] in "Tr"])
                number = number.reshape(score.shape)
                near = np.maximum.reduce([shifted(number, across, down) for across in (-3, 0, 3) for down in (-3, 0, 3)])
                score = score + np.maximum(np.maximum(shifted(near, 0, -self.floats), shifted(near, 0, self.floats)), WORST)
            if self.before.get(name):
                away = np.full(score.shape, np.inf)
                for x, y in self.before[name]:
                    across, down = np.abs(xs - x), np.abs(ys - y)
                    # Whoever leaves on one side comes back on the other.
                    away = np.minimum(away, np.minimum(across, TINY[0] - across) ** 2 + np.minimum(down, TINY[1] - down) ** 2)
                score = score - away / (2 * ROAMS ** 2)
            there = max(float(score[around(spot, (round(4 * self.size), round(5 * self.size)))].max()) for spot in self.places[name])
            for spot in self.places[name]:
                score[around(spot, (round(REACH[0] * self.size), round(REACH[1] * self.size)))] = -np.inf
            rivals = 0
            while rivals <= 2 * RIVALS:
                y, x = np.unravel_index(int(score.argmax()), score.shape)  # argmax counts through all rows.
                if score[y, x] < there:
                    break
                rivals += 1
                score[around((int(x), int(y)), (round(APART[0] * self.size), round(APART[1] * self.size)))] = -np.inf
            found[name] = rivals
        return found


def learn(samples):
    """What each of them looks like on average, and how much that varies, as the three numbers that like() needs."""
    looks = {}
    for name in sorted({key for one in samples for key in one}):
        seen_as = np.concatenate([part for one in samples for part in one.get(name, [])]).astype(np.float64)
        if len(seen_as) >= 36:
            spread = np.cov(seen_as.T) + np.diag(NOISE)
            looks[name] = seen_as.mean(axis=0), np.linalg.inv(spread), np.linalg.slogdet(spread)[1]
    return looks


def like(view, look):
    """How well every spot fits a look, on a scale where a difference of 1 means about three times as likely."""
    middle, narrow, size = look
    off = (view - middle).astype(np.float32)
    return -0.5 * (((off @ narrow.astype(np.float32)) * off).sum(axis=1) + size)


def seek(glances, pictures, things):
    """Lets every glance look for all the others: in the whole pictures, and in those without each thing. Whoever is asked
    about a moment has learned what everybody looks like from the others. Eyes get used to the light, so by day only the
    others by day count, unless there are none."""
    with ThreadPoolExecutor(4) as pool:
        samples = list(pool.map(lambda one: one.study(pictures[one.moment, one.picture, ""]), glances))
        lights = {one.moment: one.light for one in glances}
        numbers = set(lights)
        looks = {}
        for number, light in lights.items():
            others = [(one.light, sample) for one, sample in zip(glances, samples) if one.moment != number]
            looks[number] = learn([sample for other, sample in others if other == light] or [sample for _, sample in others])
        jobs = [(one, thing) for thing in ("", *things) for one in glances]
        found = list(pool.map(lambda job: job[0].search(pictures[job[0].moment, job[0].picture, job[1]], looks[job[0].moment]), jobs))
    # One entry for each thing and moment, with [who looked, at which picture, for whom, how many rivals] in it.
    cases = {thing: {number: [] for number in numbers} for thing in ("", *things)}
    for (one, thing), rivals in zip(jobs, found):
        cases[thing][one.moment] += [[one.viewer, one.picture + 1, name, count] for name, count in rivals.items()]
    return cases


# --- Sheets ----------------------------------------------------------------------------------------------------------


def sheet(folder, last, looks, out):
    """Six pictures in a row, as small and as sharp as they are for somebody on the couch, with a scale round each."""
    left, top, gap = 30, 22, 14
    width, height = COUCH[0] + left + gap, COUCH[1] + top + gap
    page = Image.new("RGB", (3 * width, 2 * height), "#20242c")
    pen = ImageDraw.Draw(page)
    font, large = ImageFont.load_default(11), ImageFont.load_default(17)
    for i in range(FRAMES):
        x, y = i % 3 * width + left, i // 3 * height + top
        whole = Image.fromarray(on_screen(glimpse(LIGHT[load(folder / f"{last - SPAN + i * STEP}-.rgb")], looks[i])))
        page.paste(whole.resize(COUCH, Image.LANCZOS), (x, y))
        pen.text((x - left + 5, y - top + 1), str(i + 1), "white", large)
        for mark in range(0, 101, 20):
            across, down = x + COUCH[0] * mark / 100, y + COUCH[1] * mark / 100
            pen.line((across, y - 4, across, y - 1), "#9aa4b8")
            pen.text((across, y - 16), str(mark), "#9aa4b8", font, anchor="ma")
            pen.line((x - 4, down, x - 1, down), "#9aa4b8")
            pen.text((x - 6, down), str(mark), "#9aa4b8", font, anchor="rm")
    page.save(out, quality=92)


def glare(maps, folder, tick, out):
    """What catches the eye in one picture, for people who want to see what the number sees."""
    whole = Image.fromarray(load(folder / f"{tick}-.rgb")).convert("L").convert("RGB")
    both = np.zeros((SMALL[1], SMALL[0], 3), dtype=np.float32)
    for part, colour in ((maps["rest"], (255, 90, 40)), (maps[""], (60, 255, 160))):
        total = sum(part[kind] / LEVEL[kind] for kind in LEVEL) * 9
        if colour[1] == 255:
            total = np.maximum(0, total - rest)
        else:
            rest = total
        both += np.clip(total, 0, 1)[:, :, None] * np.array(colour, dtype=np.float32)
    lit = np.asarray(whole, dtype=np.float32) * 0.35 + both
    Image.fromarray(np.clip(lit, 0, 255).astype(np.uint8)).save(out, quality=88)


# --- The commands ----------------------------------------------------------------------------------------------------


def run_draw(arguments):
    gear()
    import capture
    out = arguments.out.resolve()
    if any((parent / "project.godot").exists() for parent in [out, *out.parents]):
        raise Problem(f"{out} is inside a copy of the game, so Godot would import the pictures. Save them somewhere else.")
    out.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    chosen = {name: getattr(arguments, name) for name in ("mode", "seats", "rules", "set", "seconds", "drive")}
    chosen["hide"] = [thing for thing in arguments.hide.split(",") if thing]
    like = read(Path(arguments.like)) if arguments.like and ":" not in arguments.like[2:] else None
    if not arguments.guns and (chosen["rules"] or not like):  # Left alone, it plays by the rules of the set it's like.
        chosen["rules"] = ",".join(filter(None, ["swords:true", chosen["rules"]]))  # filter(None, ...) drops empty texts.
    if like:
        # ** copies the entries in, and later ones win.
        chosen = {**like["chosen"], **{name: chosen[name] or like["chosen"][name] for name in ("rules", "set")},
                  "hide": chosen["hide"], "drive": chosen["drive"]}
    project = capture.revision(arguments.rev) if arguments.rev else HERE.parent
    if not (project / ".godot").exists():
        capture.import_assets(project)
    things = THINGS if arguments.each else [thing for thing in arguments.without.split(",") if thing]
    if like:
        picked = [(moment["busy"], moment["tick"], moment["seed"], moment["light"]) for moment in like["moments"]]
    elif arguments.like:
        named = [moment.split(":") for moment in arguments.like.split(",")]
        picked = [(0, int(tick), int(seed), light) for seed, light, tick in named]
    else:
        picked = choose(project, arguments, chosen)
        print(f"Found the busiest moments in {time.monotonic() - started:.0f} s.", flush=True)
    pictures = {}

    def shoot(job):
        """Draws and measures one moment. Returns what's to keep of it, and everyone who looks round in it."""
        number, (busy, last, seed, light) = job
        ticks = [last - SPAN + i * STEP for i in range(FRAMES)]
        with tempfile.TemporaryDirectory(prefix="bro-fu-") as scratch:
            folder = Path(scratch)
            began = time.monotonic()
            match, count = draw(project, seed, light, last, things, chosen, folder)
            drawn = time.monotonic()
            numbers, keep = measure(folder, last, things)
            there = [whereabouts(match["states"][tick]) for tick in ticks]
            watching = []
            for i in PICTURES:
                for thing in ("", *things):
                    pictures[number, i, thing] = shrink(load(folder / f"{ticks[i]}-{thing}.rgb"))
                state = match["states"][ticks[i]]
                watching += [Glance(number, light, i, name, there[i], there[i - 2] if i > 1 else {}, tags(state), state["zoom"])
                             for name in there[i] if name[0] == "P"]
            paths = course(match, last)
            # Whoever stays in the fight takes turns at being the one who looks.
            staying = [name for name in paths[0] if all(path[name] for path in paths)] or list(paths[0])
            you = staying[number % len(staying)]
            looks = glances(folder, last, you, paths)
            sheet(folder, last, looks, out / f"{number:02}.jpg")
            tick = ticks[3]
            glare(keep[tick], folder, tick, out / f"{number:02}-glare.jpg")
            Image.open(folder / "still.png").convert("RGB").save(out / f"{number:02}-still.jpg", quality=90)
            strip = np.concatenate([load(folder / f"{at}-.rgb") for at in ticks])
            Image.fromarray(strip).save(out / f"{number:02}-frames.png", optimize=True)
            if arguments.keep:
                for name in ("", "rest", *things):
                    for at in (tick - WATCH, tick):
                        Image.fromarray(load(folder / f"{at}-{name}.rgb")).save(out / f"{number:02}-raw-{name or 'all'}-{at - tick}.webp", lossless=True)
        moment = {"name": f"{number:02}", "seed": seed, "light": light, "tick": last, "busy": round(busy, 1),
                  "you": you, "looks": looks, "truth": truth(match, last), "paths": paths, "numbers": numbers,
                  "there": there, "tags": [tags(match["states"][tick]) for tick in ticks], "zoom": match["states"][last]["zoom"]}
        if like and moment["truth"] != like["moments"][number - 1]["truth"]:
            print(f"{number:02}: the fight goes differently here than in {arguments.like}, so this isn't quite the same moment.")
        print(f"{number:02}: seed {seed} by {light}, tick {last}, busy {busy:.0f}, what matters has {part(numbers, 'what matters'):.0f}% "
              f"({count} pictures in {drawn - began:.0f} s, measured in {time.monotonic() - drawn:.0f} s)", flush=True)
        return moment, watching

    with ThreadPoolExecutor(3) as pool:  # Most of the time goes into playing up to there, which takes one core each.
        moments, watching = zip(*pool.map(shoot, enumerate(picked, 1)))  # zip(*pairs) turns pairs into two lists.
    began = time.monotonic()
    cases = seek([one for group in watching for one in group], pictures, things)
    for number, moment in enumerate(moments, 1):
        moment["numbers"]["found"] = {thing or "whole": cases[thing].get(number, []) for thing in cases}
    print(f"Looked for everybody {sum(map(len, watching))} times in {time.monotonic() - began:.0f} s.", flush=True)
    source = arguments.rev or capture.version(project)
    (out / "clutter.json").write_text(json.dumps({"source": source, "chosen": chosen, "moments": moments}, indent=1), encoding="utf-8")
    print(f"\nSaved to {out} in {time.monotonic() - started:.0f} s. The same moments again: --like="
          + ",".join(f"{seed}:{light}:{last}" for _, last, seed, light in picked) + "\n")
    show([out])


def choose(project, arguments, chosen):
    """Plays all the matches and picks the busiest moment of the busiest ones, by day and by night in turn. A fight goes the
    same way in any light, so it's enough to look for them in one."""
    lights, seeds = arguments.light.split(","), [int(seed) for seed in arguments.seeds.split(",")]
    # Every match gives one moment at most, and the calmest third of them is no use.
    seeds += range(300, 300 + max(0, arguments.moments * 3 // 2 - len(seeds)))
    with ThreadPoolExecutor(4) as pool:  # Four threads, each waiting for one Godot.
        matches = list(pool.map(lambda seed: play(project, seed, lights[0], chosen), seeds))
    found = sorted(((*busiest(match), match["seed"]) for match in matches), reverse=True)  # * lays out what's in the pair.
    return [(*moment, lights[i % len(lights)]) for i, moment in enumerate(found) if moment[0]][:arguments.moments]


def read(folder):
    path = folder / "clutter.json"
    if not path.exists():
        raise Problem(f"There is no {path}. Make it with: python tools\\clutter.py draw {folder}")
    return json.loads(path.read_text(encoding="utf-8"))


def shares(entry, thing="whole", wanted=lambda case, light: True):
    """How many of those somebody looks for they find, in percent, moment by moment. "wanted" says which cases count: each is
    [who looks, at which picture, for whom, how many rivals]."""
    found = {}
    for moment in entry["moments"]:
        cases = [case[3] <= RIVALS for case in moment["numbers"].get("found", {}).get(thing, []) if wanted(case, moment["light"])]
        if cases:
            found[moment["seed"], moment["light"], moment["tick"]] = 100 * statistics.mean(cases)
    return found


def spread(values):
    """How far off an average of so many values usually is."""
    return statistics.stdev(values) / len(values) ** 0.5 if len(values) > 1 else float("nan")


def difference(old, new, kind):
    """How many more people ("P") or swords ("S") somebody finds in the new set, in points, and how far off that may be."""
    before, after = (shares(entry, wanted=lambda case, light: case[2][0] == kind) for entry in (old, new))
    # Moment by moment, because how hard one is to follow varies much more than what a change does to it.
    both = [after[key] - before[key] for key in before if key in after]
    if 2 * len(both) > len(before):
        return statistics.mean(both), spread(both), len(both)
    if not before or not after:
        return None
    doubt = (spread(list(before.values())) ** 2 + spread(list(after.values())) ** 2) ** 0.5
    return statistics.mean(after.values()) - statistics.mean(before.values()), doubt, 0


def show(folders):
    """Prints the numbers of one or more sets side by side."""
    sets = [read(folder) for folder in folders]
    names = [folder.name for folder in folders]
    wide = max(14, *(len(name) + 2 for name in names))

    def mean(entry, ask, light=""):
        """Every moment counts the same, however much goes on in it."""
        found = [ask(moment["numbers"]) for moment in entry["moments"] if light in moment["light"]]
        return statistics.mean(found) if found else float("nan")

    def line(title, ask, light=""):
        print(f"{title:<26}" + "".join(f"{mean(entry, ask, light):>{wide - 1}.0f}%" for entry in sets))

    def look(title, wanted, doubt=False):
        found = [list(shares(entry, wanted=wanted).values()) for entry in sets]
        if any(found):
            print(f"{title:<26}" + "".join(
                (f"{statistics.mean(one):.0f}%" + (f" +-{spread(one):.0f}" if doubt else "") if one else "-").rjust(wide) for one in found))

    print(f"FOUND: with their eyes on their own fighter, how many of the others somebody finds. More is better.\n")
    print(" " * 26 + "".join(f"{name:>{wide}}" for name in names))
    look("FIGHTERS", lambda case, light: case[2][0] == "P", True)
    for light in LIGHTS:
        look(f"  by {light}", lambda case, now: case[2][0] == "P" and now == light)
    for player, colour in COLOURS.items():
        look(f"  {colour}", lambda case, light: case[2] == player)
    look("SWORDS NOBODY HOLDS", lambda case, light: case[2][0] == "S", True)
    look("  their own", lambda case, light: case[2][0] == "S" and case[2][1] == case[0][1])
    for i in range(1, len(sets)):
        for title, kind in (("fighters", "P"), ("swords", "S")):
            found = difference(sets[0], sets[i], kind)
            if found:
                where = f"in the same {found[2]} moments" if found[2] else "in other moments"
                print(f"\n{names[i]} against {names[0]}, {title} {where}: {found[0]:+.0f} +-{found[1]:.0f}")

    print("\nLOUD: how much of the loudest 1% of the screen is fighters, their shots and swords, and the prize. More is better.\n")
    line("ALL", lambda numbers: part(numbers, "what matters"))
    for light in LIGHTS:
        line(f"  by {light}", lambda numbers: part(numbers, "what matters"), light)
    for kind in FAINT:
        line(f"  of what {kind}", lambda numbers: part(numbers, "what matters", kind))
    print("\nHow loud everything else is, next to the first set. Less is better.\n")
    for kind in FAINT:
        base = mean(sets[0], lambda numbers: numbers["rest"][kind])
        line(f"  what {kind}", lambda numbers: 100 * numbers["rest"][kind] / base)

    things = [name for name in sets[0]["moments"][0]["numbers"]["blames"] if name != "what matters"]
    if not things:
        return
    whole = shares(sets[0])
    hidden = {}
    for thing in things:
        without = shares(sets[0], thing)
        hidden[thing] = [without[key] - whole[key] for key in whole if key in without]
    print(f"\nWhat hides people and swords in {names[0]}: how many more somebody finds without it, in points, the worst first. Then "
          "its share of the loudest 1%.\n")
    print(f"{'':<20}{'hides':>12}{'loud':>8}{'moves':>8}{'glows':>8}{'stands out':>12}{'day':>8}{'night':>8}")
    for thing in sorted(things, key=lambda name: -statistics.mean(hidden[name])):
        cells = [mean(sets[0], lambda numbers: part(numbers, thing))]
        cells += [mean(sets[0], lambda numbers: part(numbers, thing, kind)) for kind in FAINT]
        cells += [mean(sets[0], lambda numbers: part(numbers, thing), light) for light in LIGHTS]
        print(f"  {thing:<18}{f'{statistics.mean(hidden[thing]):+.1f} +-{spread(hidden[thing]):.1f}':>12}"
              + "".join(f"{cell:>{room}.1f}" for cell, room in zip(cells, (8, 8, 8, 12, 8, 8))))


def origin():
    """The version of main that the working tree was built on. bench.py pushes a copy of it to GitHub on top of just that one,
    and there's no branch called main there."""
    import capture
    try:
        return capture.git("merge-base", "HEAD", "origin/main").decode().strip()
    except capture.Problem:
        return "HEAD^"


def run_gate(arguments):
    """Draws the same moments from two versions and says whether the newer one is as easy to follow."""
    out = arguments.out.resolve()
    rev = arguments.rev or origin()
    game = ["--guns"] if arguments.guns else []
    more = [f"--drive={flag}" for flag in arguments.drive] + [f"--moments={arguments.moments}", f"--rules={arguments.rules}"]

    def make(name, *flags):
        run_draw(options().parse_args(["draw", str(out / name), *game, *more, *flags]))
        return read(out / name)

    old = make("main", f"--rev={rev}")
    same = go_alike(old)
    if same:
        new = make("mine", f"--like={out / 'main'}")
    else:
        print("\nWith your changes the fights go differently, so yours gets its own moments.\n", flush=True)
        new = make("mine")
    print()
    show([out / "main", out / "mine"])
    wrong, notes = [], []
    for title, kind in (("people", "P"), ("swords nobody holds", "S")):
        found = difference(old, new, kind)
        if found:
            change, doubt, _ = found
            notes.append(f"{title} {change:+.0f} +-{doubt:.0f}")
            # Which fights they are makes far more of a difference than how they look, so other ones say little.
            if change < -max(LEAST, (1.5 if same else 2.5) * doubt):
                wrong.append(f"{title} are harder to find ({change:+.0f} points)")
    # How loud it gets depends on the fight, so that only counts between two pictures of the same one.
    for kind in FAINT if same else []:
        before, after = (statistics.mean(moment["numbers"]["rest"][kind] for moment in entry["moments"]) for entry in (old, new))
        if after > before * MOST_LOUD:
            wrong.append(f"everything else {kind} more ({100 * after / before:.0f}%)")
    Image.fromarray(worst(out, old, new)).save(out / "gate.jpg", quality=90)
    passes = "PASSES" if same else "PASSES, as far as other fights can tell"
    print(f"\n{'DOES NOT PASS: ' + ', '.join(wrong) if wrong else passes}. Found, next to {rev[:10]}: {', '.join(notes)}.")
    if not same:
        print("These aren't the same fights, so only big differences count. To be surer, draw --moments=48 of both versions, each in a "
              "job of its own, and show them side by side.")
    print(f"Look at {out / 'gate.jpg'}: the old version on the left and yours on the right, where yours did worst.")
    sys.exit(bool(wrong))  # True counts as 1, which says that it failed.


def go_alike(old):
    """Whether the matches of a set still take the same course in the working tree. With other rules, the same tick shows
    another fight. A few of them are enough to tell."""
    import capture
    project = HERE.parent
    if not (project / ".godot").exists():
        capture.import_assets(project)

    def alike(moment):
        try:
            return course(play(project, moment["seed"], moment["light"], old["chosen"]), moment["tick"]) == moment["paths"]
        except KeyError:  # The match is over by then.
            return False

    with ThreadPoolExecutor(4) as pool:
        return 2 * sum(pool.map(alike, old["moments"][:4])) >= len(old["moments"][:4])


def worst(out, old, new):
    """The two moments in which the new version lost the most, next to the old one."""
    before, after = shares(old), shares(new)
    keys = [(moment["seed"], moment["light"], moment["tick"]) for moment in new["moments"]]
    order = sorted(range(len(keys)), key=lambda i: after.get(keys[i], 0) - before.get(keys[i], 0))[:2]
    return np.concatenate([np.concatenate([load_still(out / name / f"{i + 1:02}-still.jpg") for name in ("main", "mine")], axis=1)
                           for i in order])


def load_still(path):
    """A saved picture as an array, or a gray one if there's none."""
    return np.asarray(Image.open(path)) if path.exists() else np.full((SCREEN[1], SCREEN[0], 3), 90, np.uint8)


BRIEF = """# What can you follow from the couch?

Bro-Fu is a couch brawler for four players. You're one of them, sitting on the couch a few steps from the screen, in the
middle of a fight. Each sheet in this folder shows about a second and a half of one: six pictures in a row, numbered 1 to
6, a third of a second apart. They look the way they do to you: small, and only sharp where your eyes are. In pictures 2,
4 and 6 you're looking at your own fighter. In between your eyes go wherever the screen shouts loudest. All the rest is a
blur, as it is in the corner of your eye. That's the point of this test.

- Open each sheet once, in order. Never open it again, and don't enlarge, crop, sharpen or measure anything, by hand or
  with a program. A player doesn't get to do that either.
- Answer from what you've seen, before you open the next sheet. Don't puzzle over it: a player has no time for that.
- If you've lost somebody or something, say "lost". A wrong guess is no better than that.
- Use nothing but the files in this folder. Don't look for the game, its code or anything else on this computer.

## Who is who

P1 is green, P2 red, P3 blue and P4 yellow. {who}{note}

## What to answer for each sheet

{questions}

A place is two numbers: how far from the left and how far from the top of the picture, each from 0 to 100. The scale
round each picture shows them.

Write all of it to `{answers}` as JSON, in this form. These answers are made up:

```json
{example}
```

"why" is for the end, once you've done all the sheets. When did you lose track, and what on the screen was to blame?
Name what you saw, the worst first.

Then reply with one line that says you're done. Don't explain anything there.

## The sheets

{sheets}
"""

COLOURS = {"P1": "green", "P2": "red", "P3": "blue", "P4": "yellow"}
NOW = ("Where are the other three in picture 6? Give a place for everyone who's still in the fight, \"out\" for anyone who has "
       "been knocked out, or \"lost\".")
KNOCKOUTS = ("Who knocked out whom, from picture 1 to picture 6? Give pairs, the one who did it first, or an empty list if nobody "
             "went down. If nobody did it, as with falling into a trap, say \"nobody\" there.")
CHANGED = "What has just changed on the map, from picture 1 to picture 6? Pick all that are true from this list, or give an empty list: "


class Guns:
    """What a judge gets asked about the gun game."""
    WHO = """The two teams are green and blue against red and yellow. A small stone with
their number floats over each of them, with a sliver beside it for every shot they have left. A red cross or a fist there
means that they have none. Each shot has the color of whoever fired it."""
    ASKS = {
        "now": NOW, "knockouts": KNOCKOUTS,
        "unarmed": "Who of those still in the fight has no shots left in picture 6?",
        "shots": "Whose shots are in the air in picture 6?",
        "changes": CHANGED + "; ".join(f'"{name}": {words}' for name, words in CHANGES.items()) + ".",
    }
    EXAMPLE = {"now": {"P2": "out", "P3": [64, 18], "P4": "lost"}, "knockouts": [["P4", "P2"]], "unarmed": ["P3"],
               "shots": ["P1", "P4"], "changes": ["rock", "prize"]}


class Swords:
    """The same about the sword game."""
    WHO = """Everyone has one sword of light in that color and nothing
else. They slash with it or throw it. A thrown sword sticks where it lands and stays there until its owner comes and picks
it up. Whoever gets cut while they hold their sword only loses it: it whirls out of their hand and they stagger back.
Whoever gets cut without it is out. Without a sword all you can do is punch, which knocks others down for a moment but
never out."""
    ASKS = {
        "now": NOW, "knockouts": KNOCKOUTS,
        "disarms": "Who knocked whose sword out of their hand, from picture 1 to picture 6? Give pairs, the one who did it first, or an "
                   "empty list. If you know whose sword it was but not who did it, say \"lost\" for who did it. Leave out anybody who "
                   "threw theirs.",
        "unarmed": "Who of those still in the fight is without their sword in picture 6?",
        "swords": "Where are the swords that nobody holds in picture 6, whether they fly, stick somewhere or lie about? Give a place "
                  "for each by whose it is, or \"lost\" if you know it's gone but not where to.",
        "changes": CHANGED + "; ".join(f'"{name}": {CHANGES[name]}' for name in ("rock", "turn", "rule", "glass")) + ".",
    }
    EXAMPLE = {"now": {"P2": "out", "P3": [64, 18], "P4": "lost"}, "knockouts": [["P4", "P2"]], "disarms": [["P1", "P3"]], "unarmed": ["P3", "P4"],
               "swords": {"P3": [12, 80], "P4": "lost"}, "changes": ["rock"]}


class Golden(Swords):
    """And about the golden sword, in the mode that's all about it."""
    WHO = Swords.WHO + """ There's also one golden sword, and anybody can take it. Whoever does leaves
their own standing in its place, and scores for as long as they hold the golden one."""
    ASKS = {**Swords.ASKS, "swords": Swords.ASKS["swords"] + " Leave out the golden one.",
            "gold": "Who holds the golden sword in picture 6? One name in a list, or an empty list while nobody has it."}
    EXAMPLE = {**Swords.EXAMPLE, "gold": ["P1"]}


GAMES = {game.__name__: game for game in (Guns, Swords, Golden)}


def game_of(chosen):
    return Guns if "swords:true" not in chosen["rules"] else Golden if chosen["mode"] == "pay" else Swords


def run_pack(arguments):
    folder = arguments.out.resolve()
    made = read(folder)
    token = secrets.token_hex(4)
    pack = STORE / "packs" / f"couch-{token}"
    pack.mkdir(parents=True)
    moments = {moment["name"]: moment for moment in made["moments"]}
    if arguments.only:
        moments = {name: moment for name, moment in moments.items() if name in arguments.only.split(",")}
    for name in moments:
        shutil.copyfile(folder / f"{name}.jpg", pack / f"{name}.jpg")
    game = game_of(made["chosen"])
    example = f'{{"{next(iter(moments))}": {json.dumps(game.EXAMPLE)},\n "why": "..."}}'  # {{ is a plain brace in an f-string.
    (pack / "brief.md").write_text(BRIEF.format(
        who=game.WHO, note=" " + arguments.note if arguments.note else "",
        questions="\n".join(f"- **{key}**: {text}" for key, text in game.ASKS.items()), answers=pack / "answers.json",
        example=example, sheets="\n".join(f"- `{name}.jpg`: you're {moment['you']}, the {COLOURS[moment['you']]} one"
                                          for name, moment in moments.items())), encoding="utf-8")
    KEYS.mkdir(parents=True, exist_ok=True)
    (KEYS / f"{token}.json").write_text(json.dumps({"pack": str(pack), "set": str(folder), "source": made["source"], "game": game.__name__, "truth": {
        name: {**moment["truth"], "light": moment["light"], "you": moment["you"]} for name, moment in moments.items()}}, indent=1),
        encoding="utf-8")
    print(f"Pack ready. Start a brand-new sub-agent on gpt-6.3-astra with exactly this prompt:\n\n"
          f"Read {pack}\\brief.md and do what it says.\n\n"
          f"When it has answered: python tools\\clutter.py mark {pack}")


def overlap(pairs):
    """How well lists of answers match the right ones, from 0 to 1, over all the sheets together. Something missing counts
    as much against it as something that isn't true, and a sheet with nothing to find doesn't earn anything."""
    both = said = true = 0
    for given, right in pairs:
        given, right = {json.dumps(one) for one in given}, {json.dumps(one) for one in right}
        both += len(given & right)  # & is what's in both sets.
        said += len(given)
        true += len(right)
    return 2 * both / (said + true) if true else None  # Nothing to find on any of them, so it doesn't count.


def pointed(pairs):
    """The same for places by name. "lost" is no place, so it counts like something missing."""
    right = said = true = 0
    for given, spots in pairs:
        given = {name: place for name, place in given.items() if place != "lost"}
        right += sum(placed(place, spots[name]) for name, place in given.items() if name in spots)
        said += len(given)
        true += len(spots)
    return 2 * right / (said + true) if true else None


def placed(given, spot):
    """1 for the right place, or for "out" when they are."""
    if isinstance(given, str):
        return float(given.lower() == "out" and not spot["in"])
    if not spot["at"]:
        return 0.0
    x, y = given[0] * SCREEN[0] / 100, given[1] * SCREEN[1] / 100
    return float(any(((x - ax) ** 2 + (y - ay) ** 2) ** 0.5 <= NEAR for ax, ay in spot["at"]))


def grade(key, said, names):
    """The mark for each question over these sheets, and for all of them together."""
    truth = key["truth"]

    def lists(ask, pick=lambda given: given):
        # A test from before a question was added has no answer to it.
        return overlap([(pick(said.get(name, {}).get(ask, [])), pick(truth[name].get(ask, []))) for name in names])

    def settled(name, pairs):
        return [pair for pair in pairs if pair not in truth[name].get("fresh", [])]

    found = {"now": statistics.mean(placed(said.get(name, {}).get("now", {}).get(player, "lost"), spot)
                                    for name in names for player, spot in truth[name]["places"].items() if player != truth[name].get("you"))}
    for ask in GAMES[key.get("game", "Guns")].ASKS:
        if ask == "swords":
            found[ask] = pointed([(said.get(name, {}).get(ask, {}), truth[name][ask]) for name in names])
        elif ask == "knockouts":
            found[ask] = overlap([(settled(name, said.get(name, {}).get(ask, [])), settled(name, truth[name][ask])) for name in names])
        elif ask == "disarms":
            # Whose sword it was is easier to see than who did it, so that gets a mark of its own.
            found["disarmed"] = lists(ask, lambda given: [pair[1] for pair in given])
            found[ask] = lists(ask, lambda given: [pair for pair in given if pair[0] != "lost"])
        elif ask != "now":
            found[ask] = lists(ask)
    return {**found, "ALL": statistics.mean(mark for mark in found.values() if mark is not None)}  # ** copies the entries in.


def run_mark(arguments):
    pack = arguments.pack.resolve()
    key = next((json.loads(path.read_text(encoding="utf-8")) for path in KEYS.glob("*.json")
                if json.loads(path.read_text(encoding="utf-8"))["pack"].lower() == str(pack).lower()), None)
    if not key:
        raise Problem(f"There is no answer key for {pack}.")
    answers = json.loads((pack / "answers.json").read_text(encoding="utf-8"))
    print(f"{key['set']} ({key['source']})\n")

    if arguments.answers:
        for name, right in key["truth"].items():
            print(f"{name} {right['light']}\n    said  {json.dumps(answers.get(name, {}))}\n    truth {json.dumps(right)}")
        print()
    columns = {"all": list(key["truth"])}
    for light in LIGHTS:
        columns[light] = [name for name, right in key["truth"].items() if right["light"] == light]
    marks = {title: grade(key, answers, names) for title, names in columns.items() if names}
    print(f"{'':<12}" + "".join(f"{title:>7}" for title in marks))
    for ask in marks["all"]:
        print(f"{ask:<12}" + "".join(f"{'-' if found[ask] is None else round(100 * found[ask]):>7}" for found in marks.values()))
    print(f"\nWhat it blamed: {answers.get('why', '-')}")


def options():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    commands = parser.add_subparsers(required=True, metavar="gate|draw|show|pack|mark")
    gate = commands.add_parser("gate", help="does the working tree pass, next to another version?")
    gate.add_argument("out", type=Path, help="folder for both sets and gate.jpg")
    gate.add_argument("--rev", help="measure it against this commit or branch instead of the version of main it's built on")
    gate.add_argument("--guns", action="store_true", help="the gun game instead of the sword game")
    gate.add_argument("--rules", default="", help="house rules on top of that, such as tilt:true for Tilt World")
    gate.add_argument("--moments", type=int, default=16, help="how many to look at, as many by day as by night (default 16)")
    gate.add_argument("--drive", action="append", default=[], metavar="FLAG", help="the same as for draw")
    gate.set_defaults(run=run_gate)
    make = commands.add_parser("draw", help="draw and measure the busiest moments")
    make.add_argument("out", type=Path, help="folder for the sheets and the numbers")
    make.add_argument("--rev", help="measure this commit or branch instead of the working tree")
    make.add_argument("--guns", action="store_true", help="the gun game instead of the sword game")
    make.add_argument("--swords", action="store_true", help="the sword game, which it is anyway")
    make.add_argument("--moments", type=int, default=16, help="how many to keep, as many by day as by night (default 16)")
    make.add_argument("--seeds", default=SEEDS, help="the matches to look for them in")
    make.add_argument("--light", default="day,night")
    make.add_argument("--mode", default="last", help="last, slayer, desk, run or pay")
    make.add_argument("--seats", default="pilot,pilot,pilot,pilot", help="who plays, as in tests\\drive.gd (default: four people)")
    make.add_argument("--rules", default="", help="house rules, as in tests\\drive.gd")
    make.add_argument("--set", default="", help="variables to set on Main first")
    make.add_argument("--drive", action="append", default=[], metavar="FLAG",
                      help="any other flag of tests\\clutter.gd or tests\\drive.gd, such as --drive=--band=never; repeatable")
    make.add_argument("--seconds", type=int, default=80, help="how much of each match to look at")
    make.add_argument("--like", help="the very same moments as in this set, or these: 108:day:1260,204:night:900. It doesn't look for the busiest then")
    make.add_argument("--hide", default="", metavar="THINGS", help="leave these out of every picture, to try out something calmer")
    make.add_argument("--without", default="", metavar="THINGS", help="also measure it without each of these: spray,stains,spray+stains")
    make.add_argument("--each", action="store_true", help="measure it without every single thing there is, to find what costs most")
    make.add_argument("--keep", action="store_true", help="also save one look of every moment without each thing, to study how it's measured")
    make.set_defaults(run=run_draw)  # Functions are values, so the chosen command carries its own handler.
    look = commands.add_parser("show", help="print the numbers of one or more sets")
    look.add_argument("sets", type=Path, nargs="+")
    look.set_defaults(run=lambda arguments: show(arguments.sets))
    test = commands.add_parser("pack", help="turn a set into a test for a judge")
    test.add_argument("out", type=Path, help="a folder made by draw")
    test.add_argument("--only", help="just these sheets, such as 01,05")
    test.add_argument("--note", default="", help="what a player would know about how people and swords look right now")
    test.set_defaults(run=run_pack)
    score = commands.add_parser("mark", help="mark a judge's answers")
    score.add_argument("pack", type=Path)
    score.add_argument("--answers", action="store_true", help="show every answer beside the truth")
    score.set_defaults(run=run_mark)
    return parser


def main():
    chosen = options().parse_args()
    chosen.run(chosen)


if __name__ == "__main__":
    try:
        main()
    except Problem as problem:
        sys.exit(f"error: {problem}")
