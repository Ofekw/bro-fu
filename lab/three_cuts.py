"""Cuts every staged moment out of a recording as a wav of its own, from the tick on which it happens.

three_cuts.py TAKE OUT PREFIX [--seconds=1.4] [--without=says,menu]
"""
import json, os, sys
import numpy as np
import soundfile as sf

args = [a for a in sys.argv[1:] if not a.startswith("--")]
flags = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
take, out, prefix = args
seconds, skip = float(flags.get("seconds", 1.4)), flags.get("without", "says,menu").split(",")
FIRST = {"disarm": "disarm", "punch": "knock", "boop": "boop", "kill": "ko", "clash": "clash", "throw": "throw", "fetch": "fetch", "slash": "slash", "dig": "dig"}

stems = {}
for name in sorted(os.listdir(os.path.join(take, "stems"))):
    if name.endswith(".flac") and name[:-5] not in skip:
        stems[name[:-5]], rate = sf.read(os.path.join(take, "stems", name), always_2d=True)
length = min(len(x) for x in stems.values())
mix = sum(x[:length] for x in stems.values())
os.makedirs(out, exist_ok=True)
events = json.load(open(os.path.join(take, "events.json"), encoding="utf-8"))
scenes = [(e["name"], e["frame"]) for e in events if e.get("kind") == "scene"]
seen, notes = {}, []
for (name, start), (_, end) in zip(scenes, scenes[1:]):
    want = FIRST.get(name.split("_")[0])
    # The first event of the kind this scene is about; everything before it is somebody getting ready.
    frame = next((e["frame"] for e in events if e.get("kind") == want and start + 55 <= e.get("frame", -1) < end), None)
    if frame is None:
        print(name, start, "never happened")
        continue
    seen[name] = seen.get(name, 0) + 1
    a = int(round((frame - 1) / 60 * rate))
    part = mix[a:a + int(seconds * rate)]
    file = "%s-%s-%d" % (prefix, name, seen[name])
    sf.write(os.path.join(out, file + ".wav"), part.astype(np.float32), rate, subtype="PCM_16")
    groups = {g: round(20 * np.log10(np.abs(x[a:a + int(seconds * rate)]).max() + 1e-6), 1) for g, x in stems.items() if len(x) > a}
    notes.append({"file": file, "frame": frame, "tick": frame - start, "groups": {g: v for g, v in groups.items() if v > -70},
        "events": [[e["kind"], e["frame"] - frame, e.get("value")] for e in events if frame - 12 <= e.get("frame", -1) < frame + seconds * 60 and e.get("kind") != "scene"]})
    print(file, frame - start, notes[-1]["groups"])
json.dump(notes, open(os.path.join(out, prefix + ".json"), "w", encoding="utf-8"), indent=1)