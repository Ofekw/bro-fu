"""Goes through takes on this computer without drawing them, and says what happens when: python rehearse.py NAME ... [--all] [--sync]
Or goes through the whole cut and writes down its sounds, so that the soundtrack can be made without the pictures: python rehearse.py --sound

Works in a separate copy of the game, one Godot at a time, and only while it holds the lock that keeps everybody else's quiet.
--all prints every event and not only the ones that matter. --sync moves the start until the take's blow is on its beat. --where says where everybody is, every ten pictures.
"""
import hashlib
import json
import os
import shutil
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
WORKTREE = HERE.parents[2]
COPY = Path(r"C:\shots\trailer\local")
LOCK = Path(os.environ["LOCALAPPDATA"]) / "bro-fu" / "timing"
MATTER = {"ko", "clash", "parry", "throw", "recall", "fetch", "stick", "bang", "omen", "world", "disarm", "result", "map", "slash", "knock", "boop", "perk", "absorb"}

sys.path.insert(0, str(WORKTREE / "tools"))
import quiet  # noqa: E402  Starts programs on a desktop of their own, so that nothing pops up.

import render  # noqa: E402
import takes  # noqa: E402


class Lock:
    """The folder that says somebody is using the computer. Use it in a `with` block."""

    def __enter__(self):
        LOCK.parent.mkdir(parents=True, exist_ok=True)
        until = time.time() + 600
        while True:
            try:
                LOCK.mkdir()
                break
            except FileExistsError:
                if time.time() > until:
                    who = LOCK / "who.txt"
                    sys.exit(f"Still busy after 10 minutes: {who.read_text() if who.exists() else 'nobody says who'}")
                time.sleep(1.0)
        (LOCK / "who.txt").write_text("trailer: rehearse.py", encoding="utf-8")

    def __exit__(self, *error):
        shutil.rmtree(LOCK, ignore_errors=True)


def once(take):
    """Plays a take without drawing it. Returns what happened."""
    log, spec = COPY / "dry.jsonl", COPY / "dry.json"
    log.unlink(missing_ok=True)
    spec.write_text(json.dumps({**take, "dry": True, "log": str(log)}), encoding="utf-8")
    code, text = quiet.godot(["--headless", "--path", COPY, "--script", COPY / "brag-output/work/rig/film.gd", "--", *render.flags_of(take), f"--take={spec}"], 120)
    if code or not log.exists():
        print(f"{take['name']}: code {code}\n{text[-1500:]}")
        return []
    if "ERROR" in text:
        print(text[-800:])
    return [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]


def settled(take):
    """Plays a take from where its blow is on its beat. Returns what happened."""
    events = once(take)
    if not take.get("sync"):
        return events
    kind, near, picture = take["sync"]
    lead = sum(render.pace_of(take, i) for i in range(picture + 1))
    for _ in range(4):
        found = [event for event in events if event["kind"] == kind and abs(event["tick"] - near) < 60]
        if not found:
            print(f"{take['name']}: no {kind} near {near}")
            break
        event = min(found, key=lambda event: abs(event["tick"] - near))
        if event["frame"] == picture:
            break
        take["from"] = event["tick"] - lead + 0.5 * render.pace_of(take, picture)
        events = once(take)
    return events


def write_sound():
    """The sounds of the whole cut. What a take did is kept until the take changes."""
    import cues
    import cut as edit

    whole, kept, logs = edit.cut(), COPY.parent / "logs", {}
    kept.mkdir(exist_ok=True)
    for take in whole["takes"]:
        same = {key: value for key, value in take.items() if key not in ("eye", "words", "swords", "shake", "stills", "every", "columns", "rows", "cell", "hide", "lag")}
        path = kept / f"{take['name']}-{hashlib.sha1(json.dumps(same, sort_keys=True).encode()).hexdigest()[:10]}.json"
        if not path.exists():
            path.write_text(json.dumps(settled(dict(take))), encoding="utf-8")
        logs[take["name"]] = [event for event in json.loads(path.read_text(encoding="utf-8")) if event["kind"] != "where"]
    made = cues.gather(whole, logs)
    (HERE / "sound.json").write_text(json.dumps(made, indent=1), encoding="utf-8")
    for cue in made["cues"]:
        print(f"  beat {cue['at'] * takes.TEMPO / 60:6.2f}  {cue['at']:6.2f} s  {cue['clip']:22s} {cue['db']:6.1f} dB")


def main():
    names = [word for word in sys.argv[1:] if not word.startswith("--")]
    rig = COPY / "brag-output/work/rig"
    rig.mkdir(parents=True, exist_ok=True)
    for file in HERE.glob("*.gd"):
        shutil.copy2(file, rig / file.name)
    with Lock():
        if not (COPY / ".godot").exists():
            code, text = quiet.godot(["--headless", "--path", COPY, "--import"], 300)
            print("import:", code)
        if "--sound" in sys.argv:
            write_sound()
        for name in names:
            take = {**takes.TAKES[name], "name": name, "stage": "--where" in sys.argv}
            events = settled(take) if "--sync" in sys.argv else once(take)
            print(f"== {name}, from tick {take['from']:.2f}")
            for event in events:
                if event["kind"] == "where":
                    if "--where" in sys.argv:
                        print(f"    picture {event['frame']:4d}  " + "  ".join(f"P{i}{'' if event[f'P{i}'][2] else ' dead'} {event[f'P{i}'][0]},{event[f'P{i}'][1]}" for i in range(1, 5))
                              + "  halves " + " ".join(f"{x},{y}" for x, y in event.get("W", [])) + f"  game's camera {event.get('view')}" + (f"  prize {event['prize']}" if event.get("prize") else ""))
                    continue
                if "--all" not in sys.argv and (event["kind"] not in MATTER or event["frame"] < -60):
                    continue
                beat = event["frame"] / 60 * takes.TEMPO / 60
                print(f"  tick {event['tick']:7.1f}  picture {event['frame']:4d}  beat {beat:6.2f}  {event['kind']:8s} P{event['actor']}>P{event['target']}  "
                      f"at {event['x']},{event['y']}  {event['how']}  {event['data']}")


if __name__ == "__main__":
    main()
