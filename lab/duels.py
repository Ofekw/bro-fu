"""What gets through in recorded sword matches: python duels.py FOLDER [FOLDER ...] [--busy]

FOLDER holds stem-*/ recordings (sound.wav, events.json, stems/GROUP.flac). For every kind of event it takes what the
group really played at that moment and holds it against everything else that sounded then:
  LUFS   its loudest 100 ms
  music  how many dB that is above the music there
  heard  the share of its time in which some part of it stands 6 dB above all the rest (full speakers / laptop)
  hides  which group covers it most when it isn't heard
--busy counts how many groups sound at once in the fights instead."""
import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np
import soundfile as sf

import measure as m
from levels import RATE, STEP, cells, fights

EARS = {"full": lambda x: x, "small": lambda x: m.small(x, RATE)}
# Event: (groups, seconds it's followed, seconds before the event it starts). An event's value can follow after a colon.
KINDS = {
    "slash": (("sword",), 0.35, 0), "slash:free": (("sword",), 0.35, 0), "slash:hits": (("sword",), 0.35, 0), "slash:P1": (("sword",), 0.35, 0),
    "throw:P1": (("sword", "flight"), 0.5, 0), "fetch:P1": (("sword",), 0.5, 0), "dash:P1": (("feet", "move"), 0.25, 0), "knock:P1": (("silly",), 0.6, 0), "throw": (("sword", "flight"), 0.5, 0), "stick": (("sword",), 0.5, 0), "fetch": (("sword",), 0.5, 0),
    "whistle": (("sword",), 0.5, 0), "clash:1": (("duel",), 0.8, 0), "clash:2": (("duel",), 0.6, 0), "parry": (("duel",), 0.6, 0),
    "ko": (("kill", "duel"), 0.6, 0), "knock": (("silly",), 0.6, 0), "boop": (("silly",), 0.6, 0),
    "dash": (("feet", "move"), 0.25, 0), "jump": (("feet", "move"), 0.2, 0), "land": (("feet", "move"), 0.2, 0), "dig": (("rock",), 0.4, 0),
    "shot": (("shot",), 0.35, 0), "volley": (("shot",), 0.35, 0), "pickup": (("prize", "world"), 0.6, 0), "punch": (("arm", "fist"), 0.3, 0),
    "disarm": (("duel",), 0.7, 0), "draw": (("sword",), 0.12, 0), "perk": (("prize",), 0.7, 0), "prize": (("prize",), 0.5, 0),
    "ricochet": (("sword",), 0.4, 0), "recall": (("flight",), 0.4, 0), "boom": (("blast",), 0.6, 0), "hum": (("fuse",), 0.35, 0),
    "dive": (("whistle",), 0.4, 0), "thud": (("fist",), 0.3, 0), "omen": (("world",), 0.9, 0), "bang": (("world",), 0.8, 0),
}


def stems_of(folder):
    _, full = m.load(folder / "sound.wav")
    gain = np.float32(m.quieter(folder))
    full = (full * gain).astype(np.float32)
    stems = {p.stem: sf.read(p, dtype="float32", always_2d=True)[0][:len(full)] * gain for p in (folder / "stems").glob("*.flac")}
    return full, stems, full - sum(stems.values())


# What a slash can turn into. Then that is what counts, and nobody needs to hear the slash.
HITS = {"clash", "disarm", "ko", "parry", "boom"}


def moments(events):
    when = {}
    for k, e in enumerate(events):
        kind = e["kind"]
        when.setdefault(kind, []).append(e["frame"] / 60)
        if kind == "slash":
            hit = any(o["kind"] in HITS and e["actor"] in (o["actor"], o["target"]) for o in events[k + 1:k + 60] if o["frame"] <= e["frame"] + 14)
            when.setdefault("slash:hits" if hit else "slash:free", []).append(e["frame"] / 60)
        if kind in ("slash", "throw", "fetch", "dash", "knock") and e["actor"] == 0:
            when.setdefault(f"{kind}:P1", []).append(e["frame"] / 60)
        if "value" in e:
            when.setdefault(f"{kind}:{int(e['value'])}", []).append(e["frame"] / 60)
    return when


def heard(folders):
    found = {}
    for folder in folders:
        full, stems, music = stems_of(folder)
        when = moments(json.loads((folder / "events.json").read_text()))
        song = {ear: m.curve(hear(music), RATE, 0.1, 0.01)[1] for ear, hear in EARS.items()}
        whole = {g: cells(x) for g, x in stems.items()}
        whole["music"] = cells(music)
        rest = {}
        for kind, (groups, seconds, before) in KINDS.items():
            own = tuple(g for g in groups if g in stems)
            if not own or kind not in when:
                continue
            mine_all = sum(stems[g] for g in own)
            if own not in rest:
                rest[own] = {ear: (cells(hear(mine_all)), cells(hear(full - mine_all))) for ear, hear in EARS.items()}
            for t in when[kind]:
                a = max(0, int((t - before) / STEP))
                b = a + int(seconds / STEP)
                piece = mine_all[int((t - before) * RATE):int((t - before + seconds) * RATE)]
                if len(piece) < 0.2 * RATE or np.abs(piece).max() < 1e-4:
                    continue
                row = found.setdefault(kind, {"loud": [], "music": [], "full": [], "small": [], "hides": Counter()})
                loud = m.loud(piece, RATE)
                row["loud"].append(loud)
                i = int(t * 100)
                row["music"].append(loud - song["full"][i + 2:i + 40].mean())
                for ear in EARS:
                    mine, noise = (x[:, a:b] for x in rest[own][ear])
                    on = mine.max(axis=0) > mine.max() - 25
                    clear = (mine > np.maximum(noise, mine.max() - 40) + 6).any(axis=0)
                    row[ear].append(clear[on].mean())
                    if ear == "full":
                        for k in np.nonzero(on & ~clear)[0]:
                            band = mine[:, k].argmax()
                            others = {g: c[band, a + k] for g, c in whole.items() if g not in own and a + k < c.shape[1]}
                            row["hides"][max(others, key=others.get)] += 1
    print(f"{'':10}{'times':>6}{'LUFS':>7}{'music':>7}{'heard':>8}{'laptop':>8}{'barely':>8}   hidden most by")
    for kind, r in sorted(found.items(), key=lambda kv: -np.mean(kv[1]["loud"])):
        total = sum(r["hides"].values()) or 1
        print(f"{kind:10}{len(r['loud']):6}{np.mean(r['loud']):7.1f}{np.mean(r['music']):+7.1f}{np.mean(r['full']):8.0%}{np.mean(r['small']):8.0%}"
              f"{np.mean(np.array(r['full']) < 0.34):8.0%}   " + ", ".join(f"{g} {n / total:.0%}" for g, n in r["hides"].most_common(3)))


def busy(folders):
    for folder in folders:
        full, stems, music = stems_of(folder)
        spans = fights(folder, len(full) / RATE)
        pick = np.concatenate([np.arange(int(a * 50), int(b * 50)) for a, b in spans])
        loud = {g: m.curve(x, RATE, 0.1, STEP)[1] for g, x in stems.items()}
        song = m.curve(music, RATE, 0.1, STEP)[1]
        pick = pick[pick < min(len(v) for v in [*loud.values(), song])]
        grid = np.stack([v[pick] for v in loud.values()])
        # A group counts while it's no more than 12 dB below the loudest thing going on.
        top = np.maximum(grid.max(axis=0), song[pick])
        count = (grid > np.maximum(top - 12, -50)).sum(axis=0)
        print(f"{folder.name}: {len(pick) / 50:.0f} s of fighting, music {m.integrated(music, RATE):.1f} LUFS, effects {m.integrated(full - music, RATE):.1f}, "
              f"groups at once {count.mean():.2f}, two or more {np.mean(count >= 2):.0%}, three or more {np.mean(count >= 3):.0%}, four or more {np.mean(count >= 4):.0%}")
        share = {g: np.mean(grid[i] > np.maximum(top - 12, -50)) for i, g in enumerate(loud)}
        print("   on: " + ", ".join(f"{g} {v:.0%}" for g, v in sorted(share.items(), key=lambda kv: -kv[1]) if v > 0.01))
        events = json.loads((folder / "events.json").read_text())
        inside = Counter(e["kind"] for e in events if any(a <= e["frame"] / 60 <= b for a, b in spans))
        seconds = len(pick) / 50
        print("   a second: " + ", ".join(f"{k} {n / seconds:.1f}" for k, n in inside.most_common(14)))


if __name__ == "__main__":
    where = [p for a in sys.argv[1:] if not a.startswith("--") for p in sorted(Path(a).glob("stem-*"))]
    (busy if "--busy" in sys.argv else heard)(where)
