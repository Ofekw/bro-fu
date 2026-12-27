"""How loud every cue is in a fight, and how much of it gets through.

    python levels.py MATCH_FOLDER MUSIC.wav --clips=FOLDER,FOLDER [--only=word,word] [--set=cue:-9,...]

MATCH_FOLDER is a recording (or mixdown.mjs) with sound.wav and events.json. For each cue it drops the clip into the
fight at many moments and prints:
  LUFS     its loudest 100 ms as the game plays it
  music    how many dB that is above the music (full speakers / laptop speakers)
  heard    how much of it stays at least 3 dB above everything else going on, over time and pitch (Cooke's "glimpse
           proportion", which predicts how well speech gets through noise)
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).parent))
import measure as m  # noqa: E402

RATE, STEP = 48000, 0.02
SOUND = Path(r"C:\Users\ofekw\.copilot\repos\copilot-worktrees\bro-fu\ofekw-fictional-invention\game\sound.gd")
EDGES = 100 * 2 ** (np.arange(22) / 3)  # Third octaves from 100 Hz to 12.8 kHz.


def cells(x):
    """Energy in every third octave, every 20 ms, in dB."""
    n = int(RATE * STEP)
    hz, _, power = signal.spectrogram(np.pad(x.mean(axis=1), (n // 2, n * 2)), RATE, "hann", n * 2, n, nfft=n * 4, scaling="spectrum")
    return np.stack([10 * np.log10(power[(hz >= a) & (hz < b)].sum(axis=0) + 1e-13) for a, b in zip(EDGES, EDGES[1:])])


def takes(folders):
    found = {}
    for folder in folders:
        for path in sorted(Path(folder).glob("*.wav")):
            cue, _, take = path.stem.rpartition("_")
            if take.isdigit():
                found.setdefault(cue, {})[int(take)] = path
    return {cue: list(by.values()) for cue, by in found.items()}


def mix_table():
    return {name: (group, float(db)) for name, group, db in
            re.findall(r'^\t&"(\w+)": \[&"(\w+)", (-?[\d.]+), [\d.]+\]', SOUND.read_text(encoding="utf8"), re.M)}


def fights(folder, seconds):
    """The stretches between GO and the end of a round."""
    events, spans, start = json.loads((Path(folder) / "events.json").read_text()), [], None
    for e in events:
        if e["kind"] == "go":
            start = e["frame"] / 60
        if e["kind"] in ("result", "done") and start is not None:
            spans.append((start, e["frame"] / 60))
            start = None
    return spans + ([(start, seconds)] if start is not None else [])


if __name__ == "__main__":
    flags = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    folder, tune = [a for a in sys.argv[1:] if not a.startswith("--")]
    _, full = m.load(Path(folder) / "sound.wav")
    _, music = m.load(tune)
    music = music * 10 ** (float(flags.get("music-gain", 0)) / 20)
    n = min(len(full), len(music))
    spans = fights(folder, n / RATE)
    moments = np.concatenate([np.arange(a + 0.5, b - 1.6, 0.7) for a, b in spans if b - a > 2.5])
    # Without the bass a laptop leaves out, everything is measured again.
    ears = {"full": lambda x: x, "small": lambda x: m.small(x, RATE)}
    bed = {ear: m.curve(hear(music[:n]), RATE, 0.1, 0.01)[1] for ear, hear in ears.items()}
    noise = {ear: cells(hear(full[:n])) for ear, hear in ears.items()}
    table = mix_table()
    for change in filter(None, flags.get("set", "").split(",")):
        cue, db = change.split(":")
        table[cue] = (table.get(cue, table.get(cue.split("_")[0]))[0], float(db))
    only = [w for w in flags.get("only", "").split(",") if w]
    rows = []
    for cue, paths in takes(flags["clips"].split(",")).items():
        group, db = table.get(cue) or table[cue.split("_")[0]]
        if only and not any(cue.startswith(w) for w in only):
            continue
        out = []
        for path in paths:
            rate, x = m.load(path)
            if rate != RATE:
                x = signal.resample_poly(x, RATE // rate, 1)
            x = np.repeat(x, 2, axis=1) if x.shape[1] == 1 else x
            x = x * 10 ** (db / 20)
            row = []
            for ear, hear in ears.items():
                y = hear(np.pad(x, ((0, RATE // 10), (0, 0))))
                loud = m.loud(y, RATE)
                above = np.mean([loud - bed[ear][int(t * 100) + 5:int(t * 100) + 40].mean() for t in moments])
                mine = cells(y)
                live = mine > mine.max() - 30
                got = [(live & (mine > noise[ear][:, k:k + mine.shape[1]] + 3)).sum() / live.sum()
                       for k in (np.round(moments / STEP).astype(int)) if k + mine.shape[1] <= noise[ear].shape[1]]
                row += [loud, above, np.mean(got), np.percentile(got, 10)]
            out.append(row)
        rows.append((group, cue, len(paths), db, *np.mean(out, axis=0)))
    print(f"{len(moments)} moments of fighting, music {np.mean([bed['full'][int(t * 100)] for t in moments]):.1f} LUFS on average")
    print(f"{'group':8}{'cue':16}{'takes':>5}{'dB':>6} | {'LUFS':>6} {'music':>6} {'heard':>6} {'worst':>6} | laptop {'music':>5} {'heard':>6} {'worst':>6}")
    order = {name: i for i, name in enumerate(dict.fromkeys(g for g, _ in table.values()))}
    for group, cue, count, db, lufs, above, got, worst, _, thin, few, least in sorted(rows, key=lambda r: (order[r[0]], -r[5])):
        print(f"{group:8}{cue:16}{count:5}{db:6.1f} | {lufs:6.1f} {above:6.1f} {got:6.0%} {worst:6.0%} |        {thin:5.1f} {few:6.0%} {least:6.0%}")