"""Plays a Bro-Fu match and saves pictures of it for people and judges to look at.

    python tools\\capture.py OUT
    python tools\\capture.py OUT --seed=108,204 --light=day,night --camera=follow,still --view=3d --at=go:1+30,ko:1,busy
    python tools\\capture.py AFTER --like=BEFORE

Every match is played twice. A quick headless pass finds out when things happen, then a second pass
draws only the ticks around the chosen moments. The game is deterministic, so both play out the same.
"""
import argparse
import contextlib
import hashlib
import io
import json
import msvcrt
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import jpeg
import quiet

HERE = Path(__file__).resolve().parent
DRIVER = HERE.parent / "tests" / "drive.gd"
STORE = Path(os.environ["LOCALAPPDATA"]) / "bro-fu"
SCREEN = (1280, 720)
CELL = (480, 270)
MOMENTS = "go:1+30,busy,ko:1+4,go:2+30,ko:last+4"
CLIPS = ["ko:1-150..ko:1+90", "busy-150..busy+90", "1..240"]
LONGEST_CLIP = 30 * 60
POLL = 0.5  # Seconds between tries for a turn.
# Either a tick (240), a time (4.5s) or an event (ko, ko:2, ko:last, jump:1@2), then an optional shift in ticks.
MOMENT = re.compile(r"(?:(?P<tick>\d+)|(?P<seconds>\d+(?:\.\d+)?)s"
                    r"|(?P<name>[a-z]+)(?::(?P<nth>\d+|last))?(?:@(?P<seat>[1-4]))?)(?P<shift>[+-]\d+)?")


class Problem(Exception):
    """Something the person running the command can fix."""


def size(text):
    """argparse calls this to convert a value; raising ValueError makes it print a usage error."""
    if text == "screen":
        return SCREEN
    width, height = (int(part) for part in text.split("x"))  # Unpacks two values, like deconstruction.
    if not (16 <= width <= SCREEN[0] and 16 <= height <= SCREEN[1]):
        raise ValueError(text)
    return width, height


def options():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    parser.add_argument("out", type=Path, help="folder for the pictures; an existing set there is replaced")
    match = parser.add_argument_group("the match")
    match.add_argument("--seed", default="108", help="one or more seeds, separated by commas (default 108)")
    match.add_argument("--light", default="", help="day, night or day,night; default leaves it to the map")
    match.add_argument("--camera", default="", help="follow, still or follow,still: Dynamic Camera on or off (default on)")
    match.add_argument("--mode", default="last", help="last, slayer, desk, run or pay")
    match.add_argument("--seats", default="cpu,cpu,cpu,cpu", help="2 to 4 players, as in tests\\drive.gd")
    match.add_argument("--rules", default="", help="house rules, as in tests\\drive.gd")
    match.add_argument("--drive", action="append", default=[], help="any other tests\\drive.gd flag; repeatable")
    game = parser.add_argument_group("the game")
    game.add_argument("--view", choices=["2d", "3d"], help="force the flat or the 3D view")
    game.add_argument("--set", default="", help="variables to set on Main first, such as stage_night:1")
    game.add_argument("--rev", help="capture this commit or branch instead of the working tree")
    game.add_argument("--project", type=Path, default=HERE.parent, help="another checkout of the game")
    pictures = parser.add_argument_group("the pictures")
    pictures.add_argument("--at", help=f"moments to save (default {MOMENTS})")
    pictures.add_argument("--like", type=Path, help="repeat another set's match, moments and layout")
    pictures.add_argument("--cells", type=int, help="pictures on a contact sheet (default 12, or 6 of the whole screen)")
    pictures.add_argument("--every", type=int, help="ticks between them (default 3, or 6 of the whole screen)")
    pictures.add_argument("--lead", type=int, default=9, help="ticks shown before the still (default 9)")
    pictures.add_argument("--crop", type=size, default=CELL, help="part of the screen in each cell, or screen (default 480x270)")
    pictures.add_argument("--zoom", type=int, default=1, help="enlarge each cell this many times")
    pictures.add_argument("--follow", default="", help="keep a seat (1-4) or the event's actor in the middle of each cell")
    pictures.add_argument("--clip", help="FROM..TO in the same terms as --at, or off (default ko:1-150..ko:1+90)")
    chosen = parser.parse_args()
    if 0 in (chosen.cells, chosen.every, chosen.zoom) or min(chosen.cells or 1, chosen.every or 1, chosen.zoom, chosen.lead) < 0:
        parser.error("--cells, --every and --zoom start at 1; --lead can't be negative")
    if chosen.follow not in ["", "1", "2", "3", "4", "actor"]:
        parser.error("--follow takes a seat from 1 to 4, or actor")
    return chosen


def git(*arguments, at=HERE.parent):
    run = subprocess.run(["git", "-C", at, *arguments], capture_output=True)
    if run.returncode:
        raise Problem(run.stderr.decode(errors="replace").strip())
    return run.stdout


def version(project):
    """The commit a checkout is on, and whether it has uncommitted changes."""
    try:
        return git("describe", "--always", "--dirty=+changes", at=project).decode().strip()
    except Problem:  # Not a git checkout.
        return str(project)


def revision(name):
    """Unpacks a commit into a reusable folder. It never touches a checkout or its Git state."""
    commit = git("rev-parse", "--verify", name + "^{commit}").decode().strip()
    folder = STORE / "revisions" / commit[:12]
    if not (folder / ".ready").exists():
        shutil.rmtree(folder, ignore_errors=True)
        with tarfile.open(fileobj=io.BytesIO(git("archive", commit))) as archive:
            archive.extractall(folder, filter="data")
        import_assets(folder)
    (folder / ".ready").touch()
    used = {path: path.stat().st_mtime for path in folder.parent.glob("*/.ready")}
    for old in sorted(used, key=used.get)[:-4]:  # Everything except the last four used.
        shutil.rmtree(old.parent, ignore_errors=True)
    return folder


def import_assets(project):
    code, text = quiet.godot(["--headless", "--path", project, "--import"])
    if code:
        raise Problem(f"Godot could not import {project}:\n{text[-2000:]}")


@contextlib.contextmanager  # Turns a function with one `yield` into something `with` can use.
def turn():
    """Captures queue up, even between sessions: the laptop only has memory to spare for one."""
    STORE.mkdir(parents=True, exist_ok=True)
    with open(STORE / "capture.lock", "a+b") as file:
        waiting = False
        while True:
            try:
                file.seek(0)
                msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                if not waiting:
                    print("Another capture is running. Waiting for it to finish...", flush=True)
                    waiting = True
                time.sleep(POLL)
        yield  # The body of the `with` block runs here; closing the file then lets the next one in.


def drive(project, flags, drawn=False, detail=True):
    """Runs tests\\drive.gd and returns its JSON lines."""
    engine = ["--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync"] if drawn else ["--headless"]
    code, text = quiet.godot([*engine, "--path", project, "--script", DRIVER, "--", *["--detail"] * detail, *flags])
    events = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
    if code or not events or events[-1]["event"] != "summary":
        reason = "ran for five minutes" if code is None else f"failed with code {code}"
        raise Problem(f"The match {reason}:\n" + "\n".join(line for line in text.splitlines() if line[:1] != "{"))
    return events


def find(text, events):
    """Turns a moment such as ko:2+4 into (tick, event). The event is None for a plain tick or time."""
    match = MOMENT.fullmatch(text)
    if not match:
        raise Problem(f"Can't read the moment {text!r}. Try 240, 4.5s, ko, ko:2, ko:last-30 or jump:1@2.")
    shift = int(match["shift"] or 0)
    if match["tick"]:
        return max(1, int(match["tick"]) + shift), None
    if match["seconds"]:
        return max(1, round(float(match["seconds"]) * 60) + shift), None
    summary = events[-1]
    if match["name"] == "busy":
        found = [{"event": "busy", **summary["busy"]}] if summary["busy"] else []  # ** copies a dict's entries in.
    else:
        found = [event for event in events[1:-1] if event["event"] == match["name"]
                 and (not match["seat"] or event.get("player") == int(match["seat"]))]
    nth = match["nth"] or "1"
    if not found or (nth != "last" and int(nth) > len(found)):
        counts = ", ".join(f"{name} {count}" for name, count in sorted(summary["counts"].items()))
        raise Problem(f"This match has no {text}. It has: {counts}.")
    event = found[-1 if nth == "last" else int(nth) - 1]  # Index -1 is the last item.
    return max(1, event["frame"] + shift), event


def describe(tick, event, events):
    """One sentence for a judge. It never says which version of the game this is."""
    opened = [entry for entry in events if entry["event"] == "go" and entry["frame"] <= tick]
    when = f"map {opened[-1]['map'] if opened else 1}, {tick / 60:.1f} s in"
    if not event:
        return when
    who = f"P{event['player']}" if "player" in event else "the arena"
    whom = f"P{event.get('target')}"
    match event["event"]:  # Like a C# switch; `case name` with no quotes catches the rest.
        case "go": what = "the map opens"
        case "busy": what = "the most shots in the air at once"
        case "ko": what = f"{who} knocks out {whom}"
        case "hit": what = f"{who} breaks {whom}'s shield"
        case "result": what = "the map ends"
        case "done": what = "the match ends"
        case "warning": what = "the closing grid warns"
        case name: what = f"{who}: {name}"
    return f"{when}: {what}"


def layout(moment, chosen):
    """Where each contact-sheet cell comes from and how big it is."""
    event = moment["event"] or {}
    follow = event.get("player", 0) if chosen["follow"] == "actor" else int(chosen["follow"] or 0)
    placed = follow or event.get("event") == "busy" or "player" in event or "target" in event
    crop = tuple(chosen["crop"]) if placed else SCREEN
    whole = crop == SCREEN
    # `or` falls through on None, like C#'s `??`. Whole-screen cells are bigger, fewer and further apart.
    cells, every = chosen["cells"] or (6 if whole else 12), chosen["every"] or (6 if whole else 3)
    cell = (640, 360) if whole else tuple(side * chosen["zoom"] for side in crop)
    zero = event.get("frame", moment["tick"])
    first = moment["tick"] - chosen["lead"]
    first -= (first - zero) % every  # So a cell lands exactly on the event.
    while first < 1:
        first += every
    return {"ticks": [first + i * every for i in range(cells)], "zero": zero, "crop": crop, "cell": cell,
            "follow": follow, "at": event.get("screen", [SCREEN[0] / 2, SCREEN[1] / 2]),
            "columns": min(cells, max(1, 1940 // (cell[0] + 4)))}


def choose(chosen, events, strict, notes):
    """Finds the moments and the clip in this fight."""
    moments = []
    for text in (chosen["at"] or MOMENTS).split(","):
        try:
            tick, event = find(text, events)
        except Problem as problem:
            if strict and chosen["at"]:
                raise
            notes.append(str(problem).split(". ")[0] + ".")  # A default moment may not exist in every match.
            continue
        moment = {"spec": text, "tick": tick, "event": event, "shows": describe(tick, event, events)}
        moments.append({**moment, "sheet": layout(moment, chosen)})
    if chosen["clip"] == "off":
        return moments, None
    for text in [chosen["clip"]] if chosen["clip"] else CLIPS:
        try:
            first, last = (find(end, events)[0] for end in text.split(".."))
        except (Problem, ValueError):
            if strict and chosen["clip"]:
                raise Problem(f"Can't use --clip={text}. Try ko:1-150..ko:1+90, 1..240 or off.")
            continue
        if not first < last <= first + LONGEST_CLIP:
            raise Problem(f"--clip={text} covers ticks {first} to {last}. It must run forward for up to 30 s.")
        return moments, {"first": first, "last": last}
    return moments, None


def trim(moments, clip, final):
    """Shortens anything that runs past the final whistle."""
    for moment in moments:
        moment["tick"] = min(moment["tick"], final)
        moment["sheet"]["ticks"] = [tick for tick in moment["sheet"]["ticks"] if tick <= final] or [final]
    if clip:
        clip["first"], clip["last"] = min(clip["first"], final), min(clip["last"], final)


def reach(moments, clip):
    """The last tick any picture needs."""
    ticks = [tick for moment in moments for tick in (moment["tick"], *moment["sheet"]["ticks"])]
    return max([*ticks, clip["last"] if clip else 1])


def fingerprint(events, last):
    """Changes only if the fight itself does, so a new look or a renamed power keeps the same value."""
    story = [[event.get(key) for key in ("event", "frame", "player", "target")]
             for event in events[1:-1] if event["frame"] <= last]
    return hashlib.sha256(json.dumps(story).encode()).hexdigest()[:16]


@contextlib.contextmanager
def scratch_folder():
    """A temporary folder that is really gone afterwards, or says so."""
    folder = tempfile.mkdtemp(prefix="bro-fu-")
    try:
        yield folder
    finally:
        for _ in range(50):  # A virus scanner can hold a file open for a moment.
            shutil.rmtree(folder, ignore_errors=True)
            if not os.path.exists(folder):
                break
            time.sleep(0.1)
        else:  # On a loop, `else` runs only if nothing hit `break`.
            print(f"warning: couldn't delete {folder}. Please delete it yourself.", file=sys.stderr)


class Frames(BaseHTTPRequestHandler):
    """Hands clip.html its frames and takes the finished clip back. One instance per request."""

    def do_GET(self):
        name = self.path.split("?")[0].strip("/")
        path = HERE / "clip.html" if not name else self.server.folder / f"{Path(name).name}.jpg"
        found = path.exists()
        body = path.read_bytes() if found else b""
        self.send_response(200 if found else 404)
        self.send_header("Content-Type", "image/jpeg" if name else "text/html")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"]))
        self.server.answer = (self.path.strip("/"), body)
        self.send_response(204)
        self.end_headers()
        self.server.answered.set()

    def log_message(self, *arguments):  # The default prints every request.
        pass


def encode(folder, count, out):
    """Turns numbered frames into a WebM with the encoder inside Edge."""
    roots = [os.environ.get("ProgramFiles(x86)", ""), os.environ.get("ProgramFiles", "")]
    edges = [Path(root) / "Microsoft/Edge/Application/msedge.exe" for root in roots]
    edge = next((path for path in edges if path.exists()), None)  # FirstOrDefault
    if not edge:
        return "Edge isn't installed, so there is no clip."
    server = ThreadingHTTPServer(("127.0.0.1", 0), Frames)  # Port 0 asks Windows for any free one.
    server.folder, server.answer, server.answered = folder, None, threading.Event()
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with scratch_folder() as profile, tempfile.TemporaryFile() as log:
        # Edge signs a new profile in to the Windows user's Microsoft account unless those features are off.
        command = [edge, "--headless=new", "--disable-gpu", "--no-first-run", "--no-default-browser-check",
                   "--disable-extensions", "--disable-sync",
                   "--disable-features=msImplicitSignin,msEdgeImplicitSignin", f"--user-data-dir={profile}",
                   f"http://127.0.0.1:{server.server_port}/?count={count}&fps=60"]
        with quiet.Hidden(command, log):
            server.answered.wait(60 + count / 5)
    server.shutdown()
    server.server_close()
    kind, body = server.answer or ("failed", b"Edge did not answer in time")
    if kind != "clip":
        return "No clip: " + body.decode(errors="replace")
    out.write_bytes(body)
    return None


def capture(take, chosen, project, out, number):
    """Plays one match, saves its pictures and returns its entry for set.json."""
    # get returns a default instead of throwing when the key is missing, like GetValueOrDefault.
    camera = {"follow": "dynamic_camera:true", "still": "dynamic_camera:false"}.get(take.get("camera"))
    label = ", ".join(filter(None, [f"seed {take['seed']}", take["light"],  # filter(None, ...) drops empty entries.
                                    take.get("camera") and f"{take['camera']} camera"]))
    notes = []
    light = {"day": "light:1", "night": "light:2"}.get(take["light"])
    if light and '&"light"' not in (project / "game" / "rules.gd").read_text(encoding="utf-8"):
        notes.append("This version has no day or night, so both lights look the same.")
        light = None
    rules = ",".join(filter(None, [chosen["rules"], light, camera]))
    flags = [f"--seed={take['seed']}", f"--mode={chosen['mode']}", f"--seats={chosen['seats']}", *chosen["drive"]]
    if rules:
        flags.append(f"--rules={rules}")
    switches = chosen["set"]
    if "stage_3d" in switches and "var stage_3d" not in (project / "game" / "main.gd").read_text(encoding="utf-8"):
        notes.append("This version can't switch views, so --view changes nothing.")
        switches = ",".join(entry for entry in switches.split(",") if not entry.startswith("stage_3d:"))
    if switches:
        flags.append(f"--set={switches}")
    events = drive(project, flags)

    before = take.get("story")  # Only a set copied with --like has one.
    if before and before == fingerprint(events, reach(take["moments"], take["clip"])):
        moments, clip = take["moments"], take["clip"]
    else:
        if before:
            notes.append("The fight plays out differently here, so these are this version's own moments.")
        moments, clip = choose(chosen, events, not before, notes)
    trim(moments, clip, events[-1]["frame"])
    last = reach(moments, clip)

    with scratch_folder() as scratch:
        plan = {"warm": 60, "stills": {}, "sheets": [], "clip": clip and {**clip, "folder": scratch}}
        files = []
        for i, moment in enumerate(moments, number):  # Counts up from `number` alongside the items.
            name = f"{i:02}-" + re.split(r"[:@+-]", moment["spec"])[0]
            # Two moments can share a tick, so later ones copy the still instead of asking for it twice.
            still = str(out / f"{name}.png")
            first = plan["stills"].setdefault(str(moment["tick"]), still)
            plan["sheets"].append({**moment["sheet"], "file": str(Path(scratch) / f"{name}-sheet.png")})
            files.append((still, first))
            moment["still"], moment["contact"] = f"{name}.png", f"{name}-sheet.jpg"
        path = Path(scratch) / "plan.json"
        path.write_text(json.dumps(plan), encoding="utf-8")
        ticks = ",".join(sorted({str(moment["tick"]) for moment in moments}, key=int))
        drawn = drive(project, [*flags, f"--plan={path}", f"--where={ticks}"], drawn=True)
        # Where everyone stood in each still. standout.py reads these.
        spots = {event["frame"]: {"fighters": event["fighters"], "shots": event["shots"]}
                 for event in drawn if event["event"] == "where"}
        drawn = [event for event in drawn if event["event"] != "where"]
        for moment in moments:
            moment["where"] = spots[moment["tick"]]
        if fingerprint(drawn, last) != fingerprint(events, last):
            raise Problem("The drawn match played out differently from the headless one, so its moments would be "
                          "wrong. Something in the game depends on the display, the clock or an unseeded random number.")
        for still, first in files:
            if still != first:
                shutil.copyfile(first, still)
        for moment in moments:
            jpeg.save([((Path(scratch) / moment["contact"]).with_suffix(".png"), out / moment["contact"])])
        film = None
        if clip:
            film = "-".join(filter(None, ["clip", str(take["seed"]), take["light"], take.get("camera")])) + ".webm"
            failed = encode(Path(scratch), clip["last"] - clip["first"] + 1, out / film)
            if failed:
                notes.append(failed)
                film = None
    print(f"\n{label}")
    for moment in moments:
        print(f"  {moment['still']:<16} {moment['contact']:<22} tick {moment['tick']}, {moment['shows']}")
    if film:
        print(f"  {film:<39} {(clip['last'] - clip['first'] + 1) / 60:.1f} s from tick {clip['first']}")
    for note in notes:
        print("  Note:", note)
    return {**take, "label": label, "moments": moments, "clip": clip, "film": film, "story": fingerprint(events, last)}


def main():
    arguments = options()
    out = arguments.out.resolve()
    started = time.time()
    chosen = {name: getattr(arguments, name) for name in  # A dict comprehension, like ToDictionary.
              ("mode", "seats", "rules", "drive", "set", "at", "cells", "every", "lead", "crop", "zoom", "follow", "clip")}
    if any((parent / "project.godot").exists() for parent in [out, *out.parents]):
        raise Problem(f"{out} is inside a copy of the game, so Godot would import the pictures. Save them somewhere else.")
    lights, cameras = arguments.light.split(","), arguments.camera.split(",")
    if not {"", "day", "night"}.issuperset(lights) or not {"", "follow", "still"}.issuperset(cameras):
        raise Problem("--light takes day, night or day,night. --camera takes follow, still or follow,still.")
    takes = [{"seed": int(seed), "light": light, "camera": camera}
             for seed in arguments.seed.split(",") for light in lights for camera in cameras]
    if arguments.like:
        before = json.loads((arguments.like / "set.json").read_text(encoding="utf-8"))
        takes = before["takes"]
        given = {argument.split("=")[0] for argument in sys.argv[1:] if argument.startswith("--")}  # A set.
        ignored = given - {"--like", "--view", "--set", "--rules", "--rev", "--project"}
        if ignored:
            raise Problem(f"--like copies {', '.join(sorted(ignored))} from the other set, so leave that out.")
        chosen = {**before["chosen"], "set": chosen["set"] or before["chosen"]["set"],
                  "rules": chosen["rules"] or before["chosen"]["rules"]}
    if arguments.view:
        kept = [entry for entry in chosen["set"].split(",") if entry and not entry.startswith("stage_3d:")]
        chosen["set"] = ",".join([*kept, f"stage_3d:{'true' if arguments.view == '3d' else 'false'}"])

    with turn():
        project = revision(arguments.rev) if arguments.rev else arguments.project.resolve()
        if not (project / ".godot").exists():
            import_assets(project)
        if (out / "set.json").exists():
            shutil.rmtree(out)
        out.mkdir(parents=True, exist_ok=True)
        done = []
        for take in takes:
            done.append(capture(take, chosen, project, out, 1 + sum(len(entry["moments"]) for entry in done)))
    source = arguments.rev or version(project)
    (out / "set.json").write_text(json.dumps({"source": source, "chosen": chosen, "takes": done}, indent=1), encoding="utf-8")
    print(f"\nSaved to {out} in {time.time() - started:.0f} s.")


if __name__ == "__main__":
    try:
        main()
    except Problem as problem:
        sys.exit(f"error: {problem}")
