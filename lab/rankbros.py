"""Which stretch of a match lets all four bros speak: python lab/rankbros.py OUT/scout.json [--least=19] [--most=30] [--top=14]

Works out what sound.gd would have them say if all four were people, in frames, from the events of a free-for-all.
"""
import json
import sys

path = sys.argv[1]
flags = dict((a[2:].split("=") + ["1"])[:2] for a in sys.argv[2:])
LEAST, MOST, TOP = float(flags.get("least", 19)), float(flags.get("most", 30)), int(flags.get("top", 14))
SEATS = ["broblem", "chosen", "brotocol", "bro800"]
LONG = {"chosen": {"ko": .68, "robbed": .84, "win": 2.0}, "brotocol": {"ko": .74, "robbed": .8, "win": 1.66},
        "broblem": {"ko": 1.16, "robbed": 1.23, "win": 2.07}, "bro800": {"ko": .88, "robbed": .46, "win": 1.81}}


def lines_of(events):
    said, waiting, speaker, talked, champion, alive = [], None, -1, 0.0, -1, set(range(4))

    def begin(now):
        nonlocal waiting
        if waiting and waiting[0] <= now:
            if said and said[-1]["to"] > waiting[0]:
                said[-1]["to"] = waiting[0]
            who, about = waiting[1:]
            said.append({"at": waiting[0], "who": who, "about": about, "to": waiting[0] + LONG[SEATS[who]][about] * 60, "full": LONG[SEATS[who]][about] * 60})
            waiting = None

    def say(now, who, about, wait, frozen):
        nonlocal waiting, speaker, talked
        waiting = (now + frozen + wait * 60, who, about)
        speaker, talked = who, max(talked, now + frozen + (wait + 2.5) * 60)

    for e in events:
        now, kind, actor, target = e["frame"], e["kind"], e.get("actor", -1), e.get("target", -1)
        begin(now)
        if kind == "go":
            alive = set(range(4))
        elif kind == "ko":
            alive.discard(target)
            if speaker == target:
                waiting = None
                if said and said[-1]["to"] > now:
                    said[-1]["to"] = now
            if actor in alive:
                champion = actor
                say(now, actor, "ko", 0.45, 6)
        elif kind == "disarm" and now >= talked and target in alive:
            say(now, target, "robbed", 0.5, 3)
            talked = now + 30 * 60
        elif kind == "result" and actor >= 0:
            say(now, champion if champion in alive else min(alive, default=0), "ko", 0.64, 15)
        elif kind == "map":
            waiting = None
        elif kind == "done":
            waiting = None
            if actor >= 0:
                say(now, champion if champion in alive else min(alive, default=0), "win", 1.843, 0)
    begin(10 ** 9)
    return said


found = []
for run in json.load(open(path, encoding="utf-8")):
    events = [e for e in run["events"] if "frame" in e]
    said = lines_of(events)
    goes = [e for e in events if e["kind"] == "go"]
    ends = [e["frame"] + 1.73 * 60 for e in events if e["kind"] == "result"] + [e["frame"] + 4.3 * 60 for e in events if e["kind"] == "done"]
    for end in ends:
        begun = [i for i, g in enumerate(goes) if g["frame"] < end]
        starts = [(i, 0.0, goes[i]["frame"] - 24) for i in begun]
        starts += [(i, 2.0, line["at"] - 33 - 90) for line in said for i in begun[-1:] if line["at"] - 123 > goes[begun[-1]]["frame"] + 60]
        for nth, costs, start in starts:
            long = (end - start) / 60
            if not LEAST <= long <= MOST:
                continue
            heard = [line for line in said if start < line["at"] < end - 20]
            clear = [line for line in heard if min(line["to"], end) - line["at"] >= min(0.4 * 60, line["full"])]
            voices = {line["who"] for line in clear}
            if len(voices) < 4:
                continue
            here = [e for e in events if start <= e["frame"] <= end]
            sudden = [round((e["frame"] - start) / 60, 1) for e in here if e["kind"] == "sudden"]
            falls = [round((e["frame"] - start) / 60, 1) for e in here if e["kind"] == "bang" and e.get("value")]
            ropes = [round((e["frame"] - start) / 60, 1) for e in here if e["kind"] == "boing" and e.get("target") == -1 and e.get("value") == 1]
            cut = [line for line in heard if line["to"] < line["at"] + line["full"] - 6]
            times = [start] + [line["at"] for line in heard] + [end]
            gap = max(b - a for a, b in zip(times, times[1:])) / 60
            win = any(line["about"] == "win" for line in clear)
            robbed = any(line["about"] == "robbed" for line in clear)
            score = 4 * win + 3 * robbed + 3 * bool(sudden) + 2 * bool(falls) + min(len(heard), 8) - 1.5 * len(cut) - max(0, gap - 6) - costs - abs(long - 26) * 0.2
            found.append((score, run["seed"], nth, len(goes), start, long, gap, heard, cut, sudden, falls, ropes, goes[nth]["night"], (start - goes[nth]["frame"]) / 60))
found.sort(key=lambda row: row[0], reverse=True)
print(len(found), "stretches in", len({row[1] for row in found}), "matches")
best = {}
for row in found:
    best.setdefault((row[1], row[2]), row)
for score, seed, nth, count, start, long, gap, heard, cut, sudden, falls, ropes, night, skip in list(best.values())[:TOP]:
    print(f"{score:5.1f}  seed {seed:3d}  nth {nth} of {count} {'night' if night else 'day'}  skip {skip:.2f}  long {long:.1f}  gap {gap:.1f}  sudden {sudden} ropes {ropes} falls {falls}")
    print("       " + "  ".join(f"{(line['at'] - start) / 60:.1f} P{line['who'] + 1} {SEATS[line['who']]} {line['about']}" + ("!" if line in cut else "") for line in heard))