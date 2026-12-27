"""Finds out how much power-ups are worth, and whether any three of them win too often.

    python tools\\odds.py OUT                             everyone gets three random ones, for 3000 rounds
    python tools\\odds.py OUT --carry=0,0,0,3             one player with three against three with none
    python tools\\odds.py OUT --only=GIANT+TWIN+RETURN    these against random ones
    python tools\\odds.py OUT --rules=perks:0             without any, to compare how long a round takes

Four computer players fight every round (tests/odds.gd), each for himself, so somebody ordinary wins a quarter of them. It
keeps every core busy for minutes, so run it on GitHub:

    python bench.py linux C:\\shots\\odds --minutes=40 "python tools\\odds.py OUT"
"""
import argparse
import collections
import itertools
import json
import math
import os
import statistics
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent
NAMES = ["DOUBLE", "TWIN", "GIANT", "SPLIT", "RETURN", "BOUNCE", "PIERCE", "BLAST"]  # In the order of Perks.Perk.
CHUNK = 100  # Rounds for one Godot. Small ones keep every core busy until the end.


def play(number, given):
    """Plays one chunk of rounds in a Godot of its own and returns what happened in each."""
    command = [os.environ.get("GODOT", "godot"), "--headless", "--path", str(GAME), "--script", "tests/odds.gd", "--",
               f"--rounds={CHUNK}", f"--seed={given.seed + number}", f"--carry={given.carry}"]
    # A generator expression: it yields only the options that were given, and += appends all of them to the list.
    command += (f"--{name}={value}" for name, value in (("only", given.only), ("rules", given.rules)) if value)
    run = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace")
    rounds = [json.loads(line) for line in run.stdout.splitlines() if line.startswith('{"')]
    if run.returncode or not rounds or "SCRIPT ERROR" in run.stderr:
        raise SystemExit(f"Chunk {number} failed:\n{run.stdout[-2000:]}\n{run.stderr[-3000:]}")
    return rounds


class Share:
    """How many of its rounds something has won."""

    def __init__(self):
        self.won = self.played = 0

    def add(self, won):
        self.won += won  # True counts as 1.
        self.played += 1

    def rate(self):
        return self.won / self.played if self.played else 0.0

    def doubt(self):
        """The standard error: about two thirds of the time the truth is no further away than this."""
        # Pretending there was one more win and one more loss keeps it above zero for something that never won.
        near = (self.won + 1) / (self.played + 2)
        return math.sqrt(near * (1 - near) / (self.played + 2))

    def __str__(self):  # Like ToString() in C#.
        return f"{self.rate():4.0%} ±{self.doubt():3.0%} of {self.played}"


def add_up(rounds):
    """Sorts the rounds by whoever had what. Returns one Share for every set, every pair and every single power-up."""
    sets, pairs, singles, sizes = (collections.defaultdict(Share) for _ in range(4))  # Missing keys start as Share().
    for one in rounds:
        if one["winner"] < 0:
            continue  # The last two got each other.
        for player, kit in enumerate(one["kits"]):
            won = one["winner"] == player
            sizes[len(kit)].add(won)
            sets[tuple(sorted(kit))].add(won)
            for perk in kit:
                singles[perk].add(won)
            for pair in itertools.combinations(sorted(kit), 2):
                pairs[pair].add(won)
    return sets, pairs, singles, sizes


def called(kit):
    # A tuple for several power-ups, or a plain number for one.
    return " + ".join(NAMES[perk] for perk in (kit if isinstance(kit, tuple) else (kit,))) or "NOTHING"


def ranking(title, shares, least=1):
    lines = [f"\n{title}"]
    for kit, share in sorted(shares.items(), key=lambda item: -item[1].rate()):
        if share.played >= least:
            lines.append(f"  {called(kit):28} {share}")
    return lines


def habits(rounds):
    """What each power-up makes people do, and what is done to them. Everything per ten seconds that they're alive."""
    sums = collections.defaultdict(collections.Counter)
    for one in rounds:
        for player, kit in enumerate(one["kits"]):
            for name in [NAMES[perk] for perk in kit] or ["NOTHING"]:  # An empty list counts as false.
                mine = sums[name]
                mine["alive"] += one["alive"][player]
                mine["bare"] += one["bare"][player]
                mine["throws"] += one["throws"][player]
                for ko in one["kos"]:
                    lost = "disarm" if ko["how"].startswith("disarm") else "ko"
                    mine[lost + " done"] += ko["by"] == player and ko["on"] != player
                    mine[lost + " taken"] += ko["on"] == player
    lines = ["\nPer ten seconds alive" + "".join(f"{name:>14}" for name in (
        "no sword", "throws", "disarms", "is disarmed", "kills", "is killed"))]
    for name, mine in sorted(sums.items(), key=lambda item: item[1]["bare"] / item[1]["alive"]):
        tens = mine["alive"] / 600
        lines.append(f"  {name:19}{mine['bare'] / mine['alive']:14.0%}" + "".join(f"{mine[what] / tens:14.2f}" for what in (
            "throws", "disarm done", "disarm taken", "ko done", "ko taken")))
    return lines


def tell(rounds, given):
    """The whole result as text."""
    sets, pairs, singles, sizes = add_up(rounds)
    long = sorted(one["seconds"] for one in rounds)
    lines = [f"{len(rounds)} rounds, {sum(one['winner'] < 0 for one in rounds)} without a winner. "
             f"Each gets {given.carry}{', the first of them ' + given.only if given.only else ''}. {given.rules}".rstrip(),
             f"A round takes {statistics.median(long):.1f} s (middle), {long[len(long) // 10]:.1f} to {long[len(long) * 9 // 10]:.1f} s "
             f"for eight out of ten, and {sum(time < 5 for time in long) / len(long):.0%} are over within 5 s."]
    how = collections.Counter(ko["how"] for one in rounds for ko in one["kos"])  # Counts how often each comes up.
    lines.append("What did it: " + ", ".join(f"{name} {count / len(rounds):.2f}" for name, count in how.most_common()) + " a round")
    own = sum(ko["by"] == ko["on"] for one in rounds for ko in one["kos"])
    if own:
        lines.append(f"{own} of those were their own fault.")
    if len(sizes) > 1:
        lines += ["\nBy how many they carry"] + [f"  {size:28} {share}" for size, share in sorted(sizes.items())]
    lines += ranking("One by one", singles)
    lines += habits(rounds)
    lines += ranking("Two together", pairs, 20)
    lines += ranking("The whole set", {kit: share for kit, share in sets.items() if len(kit) > 2}, 20)
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out", type=Path, help="folder for odds.txt and odds.jsonl")
    parser.add_argument("--rounds", type=int, default=3000)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--carry", default="3", help="how many power-ups each gets, one number for all or four (default 3)")
    parser.add_argument("--only", default="", help="what the first of them gets, such as GIANT+TWIN")
    parser.add_argument("--rules", default="", help="house rules, as in tests\\drive.gd")
    given = parser.parse_args()
    given.out.mkdir(parents=True, exist_ok=True)
    chunks = range(math.ceil(given.rounds / CHUNK))
    with ThreadPoolExecutor(os.cpu_count()) as pool:  # Each thread only waits for its Godot.
        rounds = [one for chunk in pool.map(lambda number: play(number, given), chunks) for one in chunk]
    (given.out / "odds.jsonl").write_text("".join(json.dumps(one) + "\n" for one in rounds), encoding="utf-8")
    text = tell(rounds, given)
    (given.out / "odds.txt").write_text(text + "\n", encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
