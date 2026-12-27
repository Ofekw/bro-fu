"""Plays a batch of Bro-Fu matches without drawing them, and works out how they went.

    python tools\\measure.py run C:\\shots\\before.json --rev=origin/main
    python tools\\measure.py run C:\\shots\\after.json
    python tools\\measure.py show C:\\shots\\before.json C:\\shots\\after.json

`run` plays 30 matches of four CPU players unless told otherwise, and saves them. `show` puts any number of
those files side by side. The figures in brackets are where a repeat with other seeds would land nine times
out of ten. A star marks a figure that is clearly different from the first column.

CPU players aren't people. Trust the differences between two versions more than the figures themselves.
"""
import argparse
import json
import random
import re
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from statistics import median

import capture

MODES = ["last", "slayer", "desk", "run", "pay"]
QUICK = 15  # Ticks. A quarter of a second, about as fast as people react to something they expect.
RESAMPLES = 200
HOLD = 6  # Seconds of matches before giving another session's capture a turn.


def share(part, whole):
    return 100 * part / whole if whole else None


def middle(values):
    return median(values) if values else None


def total(matches, group, name):
    """Adds up one running total, such as time.play, over every match."""
    return sum(match[group][name] for match in matches)


def kos(matches, how=None):
    return [ko for match in matches for ko in match["kos"] if how in (None, ko["how"])]


def by_rivals(matches):
    return [ko for ko in kos(matches) if ko["by"] >= 0]


def warning(how=None):
    """Builds a measure: how long a typical victim could see it coming, in seconds."""
    return lambda matches: middle([ko["warning"] / 60 for ko in kos(matches, how) if "warning" in ko])


def rounds(matches):
    # Skips a round cut short by the time limit, which has no length.
    return [entry for match in matches for entry in match["rounds"] if "seconds" in entry]


def first_kos(matches):
    first = {}
    for index, match in enumerate(matches):
        for ko in match["kos"]:
            first.setdefault((index, ko["map"]), ko)  # Only stores the first one, since KOs are in order.
    return first


def strays(matches, end=None):
    """Every time someone was without their sword, or only the ones that ended this way."""
    return [stray for match in matches for stray in match.get("strays", []) if end in (None, stray["end"])]


def caught(stance):
    """Builds a measure: how many of those cut down by a sword were in this state, such as "unarmed"."""
    def measure(matches):
        cuts = [ko for ko in kos(matches) if "stance" in ko]
        return share(sum(ko["stance"] == stance for ko in cuts), len(cuts))
    return measure


def spent(name):
    """Builds a measure: the share of the time somebody's alive that they spend like this, such as "unarmed"."""
    # Files from before one of these was recorded don't have it, so get() gives them 0.
    return lambda matches: share(sum(match["time"].get(name, 0) for match in matches), total(matches, "time", "alive"))


def waits(matches):
    # Files saved before this was recorded don't have it, so get() supplies an empty list.
    return [wait["seconds"] for match in matches for wait in match.get("waits", [])]


def idles(matches):
    """The longest each of them had to wait, every time they were knocked out, before their buttons did something."""
    return [wait["idle"] for match in matches for wait in match.get("waits", []) if "idle" in wait]


def longest_wait(match):
    """The time the unluckiest player of a match spent knocked out, over all its rounds."""
    each = Counter()  # A Counter is a dictionary whose missing keys are 0.
    for wait in match["waits"]:
        each[wait["on"]] += wait["seconds"]
    return max(each.values(), default=0)


def spills(matches, *ends):
    """How many prizes burst out of a piñata and ended one of these ways. *ends collects them like params in C#."""
    return sum(match.get("spills", {}).get(end, 0) for match in matches for end in ends)


def reached(matches, stage):
    """Which pairs got how far with The Bro-Fu, in which rounds. "offer" and "beam" are events, and "ko" is a hit."""
    found = set()  # Keeps one of each, so trying twice in a round counts once.
    for index, match in enumerate(matches):
        steps = match.get("arms", []) + [{**ko, "kind": "ko"} for ko in match["kos"] if ko["how"] == "beam"]
        found |= {(index, step["map"], match["sides"][step["by"]]) for step in steps if step["kind"] == stage}
    return found


def returns(matches, count):
    """How many shots were sent back at least this many times in a row."""
    return sum(back["count"] == count for match in matches for back in match.get("rallies", []))


def ways(matches, *which):
    """How many dashes went these ways, or how many there were if none is given."""
    return sum(count for match in matches for way, count in match.get("dashes", {}).items() if not which or way in which)


def taken(what, step=1):
    """Builds a measure: how much of something was taken in a dash, or in one that wasn't level with step=2."""
    def measure(matches):
        counts = [match["takes"][what] for match in matches if "takes" in match]
        return share(sum(count[step] for count in counts), sum(count[0] for count in counts))
    return measure


def gold(matches, what):
    """How often something happened to the gold."""
    return sum(match.get("gold", {}).get(what, 0) for match in matches)


def gold_a_map(what):
    """Builds a measure: the same for each map, in matches that had any gold to pick up."""
    def measure(matches):
        rush = [match for match in matches if gold([match], "found")]
        return gold(rush, what) / len(rounds(rush)) if rush else None
    return measure


def nights(matches):
    return [entry for entry in rounds(matches) if entry.get("night")]


def bitten(matches):
    """The rounds at night whose winners bit someone, so a zombie had a hand in them."""
    found = []
    for match in matches:
        bites = {(step["map"], match["sides"][step["by"]]) for step in match.get("zombies", []) if step["kind"] == "bite"}
        found += [entry for entry in nights([match]) if (entry["map"], entry["winner"]) in bites]
    return found


def lost(matches, kind="pop"):
    """The heads nobody could bring home any more, or the rivals that were bowled over by one with kind="butt"."""
    return [step for match in matches for step in match.get("zombies", []) if step["kind"] == kind]


def finished_off(match, butt):
    """Whether whoever was bowled over was knocked out within a second."""
    # any() stops at the first one that fits, like Any() in LINQ.
    return any(ko["on"] == butt["on"] and ko["map"] == butt["map"] and 0 <= ko["t"] - butt["t"] <= 1
               for ko in match["kos"])


def comebacks(matches):
    """The rounds won by a side that got someone back who'd been knocked out: their head came home, or they bit a rival."""
    found = []
    for match in matches:
        bites = [step for step in match.get("zombies", []) if step["kind"] == "bite"]
        # Braces without colons make a set, like a HashSet in C#.
        back = {(step["map"], match["sides"][step["by"]]) for step in match.get("rescues", []) + bites}
        found += [entry for entry in rounds([match]) if (entry["map"], entry["winner"]) in back]
    return found


def standing(match, number, moment):
    """How many of each side were up on one map, just before a moment."""
    steps = [(ko["t"], ko["on"], False) for ko in match["kos"] if ko["map"] == number]
    steps += [(step["t"], step["on"], True) for step in match.get("rescues", []) if step["map"] == number]
    steps += [(step["t"], step["by"], True) for step in match.get("zombies", [])
              if step["map"] == number and step["kind"] == "bite"]
    up = set(range(len(match["sides"])))
    for when, who, back in sorted(steps):  # Lists of tuples sort by their first part, then the second and so on.
        if when < moment:
            up = up | {who} if back else up - {who}
    return Counter(match["sides"][who] for who in up)


def turned(matches):
    """The rounds won by a side that was behind until somebody who'd been knocked out did something about it: they
    came home, bit a rival, or bowled one over who was out within a second."""
    found = []
    for match in matches:
        deeds = match.get("rescues", []) + [step for step in match.get("zombies", []) if step["kind"] == "bite"]
        deeds += [butt for butt in match.get("butts", []) if finished_off(match, butt)]
        for entry in rounds([match]):
            for deed in deeds:
                if deed["map"] != entry["map"] or match["sides"][deed["by"]] != entry["winner"]:
                    continue
                up = standing(match, deed["map"], deed["t"])
                if up.pop(entry["winner"], 0) < max(up.values(), default=0):
                    found.append(entry)
                    break
    return found


def picks(matches):
    """Every choice of the next map's gun, with whether the side that had it went on to win that map."""
    found = []
    for match in matches:
        winners = {entry["map"]: entry["winner"] for entry in rounds([match])}  # A dictionary, made in one go.
        for pick in match.get("picks", []):
            winner = winners.get(pick["map"] + 1, -1)
            found.append({**pick, "won": winner == match["sides"][pick["by"]] if winner >= 0 else None})
    return found


def bets(matches):
    """Everyone who was out and could back one of the others: for how long, whom they backed last and who won the round."""
    return [bet for match in matches for bet in match.get("bets", [])]


def first_bets(matches):
    """The same for whoever could do it longest in each round."""
    longest = {}
    for number, match in enumerate(matches):  # enumerate() counts along, like Select((match, number) => ...).
        for bet in match.get("bets", []):
            place = (number, bet["map"])
            if place not in longest or bet["had"] > longest[place]["had"]:
                longest[place] = bet
    return list(longest.values())


def tally(matches, kind):
    return sum(match.get("counts", {}).get(kind, 0) for match in matches)


def rate(kind):
    """Builds a measure: how often one kind of event happens in a minute of play."""
    def measure(matches):  # A function made inside another one remembers its arguments, like a C# closure.
        counted = [match for match in matches if "counts" in match]
        return per_minute(sum(match["counts"].get(kind, 0) for match in counted), counted)
    return measure


def per_minute(count, matches):
    return count / total(matches, "time", "play") * 3600 if matches else None


def dashed_through(matches):
    counted = [match for match in matches if "counts" in match]
    absorbed, broken = (sum(match["counts"].get(kind, 0) for match in counted) for kind in ("absorb", "hit"))
    return share(absorbed, absorbed + broken + len(by_rivals(counted)))


def cpu_wins(matches):
    """How often a side of `cpu` players beats a side of `late` or `person` ones, who stand in for people."""
    won = []
    for match in matches:
        people = {side for side, style in zip(match["sides"], match["seats"].split(",")) if style in ("late", "person")}
        if people and people != set(match["sides"]):
            won += [entry["winner"] not in people for entry in rounds([match]) if entry["winner"] >= 0]
    return share(sum(won), len(won))  # True counts as 1.


def untimed(matches):
    return [match for match in matches if match["mode"] in ("last", "slayer")]


def margin(match):
    first, second = sorted(match["score"].values(), reverse=True)[:2]
    return first - second


def came_back(match):
    """Was the winner behind at the end of any round?"""
    scores = [entry["scores"] for entry in match["rounds"] if "scores" in entry]
    if not scores:
        return False
    winner = scores[-1].index(max(scores[-1]))
    return any(score[winner] < max(score) for score in scores)


def reigns(matches):
    """Every time somebody had the golden sword."""
    return [time for match in matches for time in match.get("reigns", [])]


def swaps(matches):
    """Every time it went to somebody who wasn't the last one to have it, on the same map."""
    # zip(times, times[1:]) pairs each one with the next.
    return [after for match in matches for before, after in zip(reigns([match]), reigns([match])[1:])
            if before["map"] == after["map"] and before["by"] != after["by"]]


def nobody(matches):
    """Ticks of play in which nobody had it."""
    return total(matches, "time", "play") - sum(time["ticks"] for time in reigns(matches))


def per_map(matches, count):
    return count / len(rounds(matches)) if reigns(matches) else None


def leader(points):
    """The side that's ahead, or -1 while nobody is."""
    best = max(points)
    return points.index(best) if points.count(best) == 1 else -1


def job_maps(matches):
    """Maps of the three jobs, from files that say who was ahead when."""
    return [entry for entry in rounds(matches) if "late" in entry and "points" in entry]


def held(matches, moment):
    """How often whoever was ahead at a moment of a map also won it."""
    ahead = [entry for entry in job_maps(matches) if leader(entry[moment]) >= 0]
    return share(sum(entry["winner"] == leader(entry[moment]) for entry in ahead), len(ahead))


def snatched(matches):
    """Maps won by a side that wasn't ahead with five seconds to go."""
    won = [entry for entry in job_maps(matches) if entry["winner"] >= 0]
    return share(sum(entry["winner"] != leader(entry["late"]) for entry in won), len(won))


def settled_early(matches):
    """Matches that were as good as over before their last map: only one map in ten is won by more than the leader had."""
    margins = []
    for entry in job_maps(matches):
        first, second = sorted(entry["points"], reverse=True)[:2]  # The two highest. Python lists sort as they are.
        margins.append(first - second)
    if not margins:
        return None
    most = sorted(margins)[int(len(margins) * 0.9)]
    over = 0
    played = [rounds([match]) for match in matches]
    for maps in played:
        if len(maps) > 1 and maps[-1]["scores"] != maps[-2]["scores"] and max(maps[-1]["scores"]) > len(maps):
            first, second = sorted(maps[-2]["scores"], reverse=True)[:2]
            over += first - second > most
    return share(over, len(played))


def second_lives(matches):
    """How long everyone who came back lasted."""
    return [ko["life"] for ko in kos(matches) if "life" in ko and ko["life"] < ko["t"] - 0.05]


def rival_kos(test, among=lambda ko: "warning" in ko):
    """Builds a measure: the share of KOs that could be seen coming that pass a test."""
    def measure(matches):
        chosen = [ko for ko in kos(matches) if among(ko)]
        return share(sum(test(ko) for ko in chosen), len(chosen))
    return measure


def per(group, part, whole, scale=1):
    """Builds a measure: one running total divided by another."""
    def measure(matches):
        amount = total(matches, group, whole)
        return scale * total(matches, group, part) / amount if amount else None
    return measure


def prize_wins(matches, even=False):
    """Counts every first prize, or only those taken while no side was a fighter ahead."""
    taken = [entry for entry in rounds(matches) if entry["prize"] >= 0 and entry["winner"] >= 0
             and (not even or entry.get("lead") == 0)]
    return share(sum(entry["prize"] == entry["winner"] for entry in taken), len(taken))


def first_blood_wins(matches):
    """How often the side that gets a round's first KO goes on to win it."""
    first, won = first_kos(matches), []
    for index, match in enumerate(matches):
        for entry in rounds([match]):
            ko = first.get((index, entry["map"]))
            if ko and ko["by"] >= 0 and entry["winner"] >= 0:
                won.append(match["sides"][ko["by"]] == entry["winner"])
    return share(sum(won), len(won))


def shielded_hits(matches):
    counted = [match for match in matches if "counts" in match]
    broken = sum(match["counts"].get("hit", 0) for match in counted)
    return share(broken, broken + len(by_rivals(counted)))


MEASURES = {
    "PACE": [
        ("Seconds to the first KO", "{:.1f}", lambda m: middle(
            [ko["t"] for ko in first_kos(m).values()])),
        ("KOs a minute", "{:.1f}", lambda m: per_minute(len(kos(m)), m)),
        ("Round length in seconds", "{:.1f}", lambda m: middle([entry["seconds"] for entry in rounds(m)])),
        ("Rounds the closing grid has to finish", "{:.0f}%", lambda m: share(
            sum(entry["seconds"] >= 22 for entry in rounds(untimed(m))), len(rounds(untimed(m))))),
        ("Time with nothing fired for 2 seconds", "{:.0f}%", per("time", "lull", "play", 100)),
        ("Player time out of ammo", "{:.0f}%", per("time", "dry", "alive", 100)),
    ],
    "SITTING OUT": [
        ("Player time spent knocked out", "{:.0f}%", lambda m: share(
            total(m, "time", "out"), total(m, "time", "out") + total(m, "time", "alive"))),
        ("Player time spent only watching", "{:.0f}%", lambda m: share(
            # get() again: files saved before heads could hop or a gun could be chosen don't have these.
            total(m, "time", "out") - sum(match["time"].get(what, 0) for match in m for what in ("head", "picking")),
            total(m, "time", "out") + total(m, "time", "alive"))),
        ("Seconds before playing again", "{:.1f}", lambda m: middle(waits(m))),
        ("Waits of 5 seconds or more", "{:.0f}%", lambda m: share(sum(wait >= 5 for wait in waits(m)), len(waits(m)))),
        ("Knockouts that leave someone with nothing to do for 2 seconds", "{:.0f}%", lambda m: share(
            sum(idle >= 2 for idle in idles(m)), len(idles(m)))),
        ("Unluckiest player's wait in a match, in seconds", "{:.0f}", lambda m: middle(
            [longest_wait(match) for match in m if "waits" in match])),
        ("Lives that end within 3 seconds", "{:.0f}%", lambda m: share(
            sum(ko["life"] < 3 for ko in kos(m) if "life" in ko), sum("life" in ko for ko in kos(m)))),
        ("Time knocked out that's spent hopping about", "{:.0f}%", lambda m: share(
            sum(match["time"].get("head", 0) for match in m if "time" in match), total(m, "time", "out"))),
        ("Loose heads that make it home", "{:.0f}%", lambda m: share(tally(m, "rescue"), tally(m, "pop") - len(lost(m)))),
        ("Rounds won by a side that got someone back", "{:.0f}%", lambda m: share(len(comebacks(m)), len(rounds(m)))),
        ("Rounds turned by someone who'd been knocked out", "{:.0f}%", lambda m: share(len(turned(m)), len(rounds(m)))),
        ("Heads booted away a minute", "{:.1f}", rate("punt")),
        ("Headbutts a minute", "{:.1f}", rate("butt")),
    ],
    "KNOCKOUTS": [
        ("Victim had under 0.25 s to react", "{:.0f}%", rival_kos(lambda ko: ko["warning"] < QUICK)),
        ("Warning in seconds", "{:.2f}", warning()),
        ("... from the start of a slash to its hit", "{:.2f}", warning("slash")),
        ("... from a sword being thrown or sent back to its hit", "{:.2f}", warning("sword")),
        ("... from the arm going back to a punch", "{:.2f}", warning("punch")),
        ("... from the start of a dive to a stomp", "{:.2f}", warning("stomp")),
        ("Punches that turned 30 degrees or more in the last 0.2 s", "{:.0f}%", lambda m: share(
            sum(turn >= 30 for match in m for turn in match.get("turns", [])), sum(len(match.get("turns", [])) for match in m))),
        ("... from the second arm going up to a Bro-Fu", "{:.2f}", warning("beam")),
        ("... from a shot being sent back to its hit", "{:.2f}", warning("rally")),
        ("... from a hand coming up or a zombie rearing up to its bite", "{:.2f}", warning("bite")),
        ("... from rock coming loose to its landing on someone", "{:.2f}", warning("rock")),
        ("... from a round stone being sent rolling to it running someone over", "{:.2f}", warning("roll")),
        ("... from the fuse being lit to a blast", "{:.2f}", warning("blast")),
        ("Fired from, in pixels", "{:.0f}", lambda m: middle([ko["range"] for ko in kos(m, "shot") if "range" in ko])),
        ("Killer wasn't the nearest rival", "{:.0f}%", rival_kos(
            lambda ko: not ko["nearest"], lambda ko: ko.get("rivals", 0) > 1)),
        ("Victim had a dash ready", "{:.0f}%", rival_kos(lambda ko: ko["dash"])),
        ("Attacks on target that a dash beat", "{:.0f}%", dashed_through),
        ("Clean hits that only broke a shield", "{:.0f}%", shielded_hits),
        ("By a plain shot", "{:.0f}%", lambda m: share(sum(ko.get("form") == "TEMP" for ko in kos(m)), len(kos(m)))),
        ("By a suit", "{:.0f}%", lambda m: share(sum(ko.get("form", "TEMP") != "TEMP" for ko in kos(m)), len(kos(m)))),
        ("By a slash", "{:.0f}%", lambda m: share(len(kos(m, "slash")), len(kos(m)))),
        ("By a thrown sword", "{:.0f}%", lambda m: share(len(kos(m, "sword")), len(kos(m)))),
        ("By a punch", "{:.0f}%", lambda m: share(len(kos(m, "punch")), len(kos(m)))),
        ("By a stomp", "{:.0f}%", lambda m: share(len(kos(m, "stomp")), len(kos(m)))),
        ("By a Bro-Fu", "{:.0f}%", lambda m: share(len(kos(m, "beam")), len(kos(m)))),
        ("By a shot that was sent back", "{:.0f}%", lambda m: share(len(kos(m, "rally")), len(kos(m)))),
        ("By a bite", "{:.0f}%", lambda m: share(len(kos(m, "bite")), len(kos(m)))),
        ("By falling rock", "{:.0f}%", lambda m: share(len(kos(m, "rock")), len(kos(m)))),
        ("By a round stone", "{:.0f}%", lambda m: share(len(kos(m, "roll")), len(kos(m)))),
        ("By dynamite", "{:.0f}%", lambda m: share(len(kos(m, "blast")), len(kos(m)))),
        ("By thrown gold", "{:.0f}%", lambda m: share(len(kos(m, "gold")), len(kos(m)))),
        ("By the closing grid", "{:.0f}%", lambda m: share(len(kos(m, "grid")), len(kos(m)))),
        ("By spikes", "{:.0f}%", lambda m: share(len(kos(m, "spikes")), len(kos(m)))),
    ],
    "SWORDS": [
        ("Slashes a minute", "{:.1f}", rate("slash")),
        ("Throws a minute", "{:.1f}", rate("throw")),
        ("Swords fetched a minute", "{:.1f}", rate("fetch")),
        ("Blades that clash a minute", "{:.1f}", rate("clash")),
        ("Swords sent back a minute", "{:.1f}", rate("parry")),
        ("Knocked down by a fist a minute", "{:.1f}", rate("knock")),
        ("Jumped on the head a minute", "{:.1f}", rate("boop")),
        ("Player time without their sword", "{:.0f}%", spent("unarmed")),
        ("Swords knocked out of a hand by another a minute", "{:.1f}", rate("disarm")),
        ("Cut down with their sword at the ready", "{:.0f}%", caught("ready")),
        ("... in the middle of a slash of their own", "{:.0f}%", caught("slashing")),
        ("... right after one", "{:.0f}%", caught("spent")),
        ("... without their sword", "{:.0f}%", caught("unarmed")),
        ("... while they were dazed", "{:.0f}%", caught("dazed")),
        ("Cut down from behind", "{:.0f}%", rival_kos(lambda ko: ko["behind"], lambda ko: "behind" in ko)),
        ("... with two rivals or more around them", "{:.0f}%", rival_kos(lambda ko: ko["near"] > 1, lambda ko: "near" in ko)),
        ("Thrown from, in pixels", "{:.0f}", lambda m: middle([ko["range"] for ko in kos(m, "sword") if "range" in ko])),
        ("Swords that were sent back first", "{:.0f}%", rival_kos(lambda ko: ko["returns"] > 0, lambda ko: "returns" in ko)),
        ("Seconds without it before it costs their life", "{:.1f}", lambda m: middle(
            [stray["seconds"] for stray in strays(m, "ko")])),
        ("Rounds with a clash", "{:.0f}%", lambda m: share(sum(entry.get("clash", 0) > 0 for entry in rounds(m)), len(rounds(m)))),
        ("Rounds with a clash, or a sword that's lost and fetched", "{:.0f}%", lambda m: share(
            sum(any(entry.get(kind) for kind in ("clash", "parry", "fetch")) for entry in rounds(m)), len(rounds(m)))),
        ("Times somebody loses their sword in a round", "{:.1f}", lambda m: len(strays(m)) / len(rounds(m))),
        ("... until they have it back", "{:.0f}%", lambda m: share(len(strays(m, "fetch")), len(strays(m)))),
        ("... and it costs them their life", "{:.0f}%", lambda m: share(len(strays(m, "ko")), len(strays(m)))),
        ("Seconds it takes to fetch it", "{:.1f}", lambda m: middle([stray["seconds"] for stray in strays(m, "fetch")])),
        ("Player time spent in one place, for 2 seconds or more", "{:.1f}%", spent("still")),
        ("Player time spent running into a wall", "{:.1f}%", spent("stuck")),
        ("Rounds whose first KO comes within 3 seconds", "{:.0f}%", lambda m: share(
            sum(ko["t"] < 3 for ko in first_kos(m).values()), len(rounds(m)))),
        ("Rounds that last 8 to 22 seconds", "{:.0f}%", lambda m: share(
            sum(8 <= entry.get("seconds", 0) <= 22 for entry in rounds(m)), len(rounds(m)))),
    ],
    "THE BRO-FU": [  # Two pairs, so two chances a round.
        ("Chances a pair puts an arm up for", "{:.0f}%", lambda m: share(len(reached(m, "offer")), 2 * len(rounds(m)))),
        ("Chances that end in a beam", "{:.0f}%", lambda m: share(len(reached(m, "beam")), 2 * len(rounds(m)))),
        ("Beams that knock someone out", "{:.0f}%", lambda m: share(len(reached(m, "ko")), len(reached(m, "beam")))),
    ],
    "RETURN TO SENDER": [
        ("Shots sent back in a match", "{:.1f}", lambda m: returns(m, 1) / len(m)),
        ("... that are sent back again", "{:.0f}%", lambda m: share(returns(m, 2), returns(m, 1))),
        ("Longest rally in a match", "{:.0f}", lambda m: middle(
            [max((back["count"] for back in match["rallies"]), default=0) for match in m if "rallies" in match])),
    ],
    "LIVING BROS": [
        ("Zombies in a round at night", "{:.1f}", lambda m: tally(m, "rise") / len(nights(m)) if nights(m) else None),
        ("... that bite someone", "{:.0f}%", lambda m: share(tally(m, "bite"), tally(m, "rise"))),
        ("... that get put down", "{:.0f}%", lambda m: share(sum("undead" in ko for ko in kos(m)), tally(m, "rise"))),
        ("Rounds at night won by a side that bit someone", "{:.0f}%", lambda m: share(len(bitten(m)), len(nights(m)))),
        ("Heads lost for good in a round at night", "{:.2f}", lambda m: len(lost(m)) / len(nights(m)) if nights(m) else None),
        ("Rivals each of those bowls over", "{:.2f}", lambda m: len(lost(m, "butt")) / len(lost(m)) if lost(m) else None),
        ("... who are knocked out within a second", "{:.0f}%", lambda m: share(
            sum(finished_off(match, butt) for match in m for butt in lost([match], "butt")), len(lost(m, "butt")))),
        ("Length of a round at night in seconds", "{:.1f}", lambda m: middle([entry["seconds"] for entry in nights(m)])),
    ],
    "PICKING THE NEXT GUN": [
        ("Maps whose gun someone could choose", "{:.0f}%", lambda m: share(
            len(picks(m)), sum(entry["map"] > 1 for entry in rounds(m)))),
        ("... and did", "{:.0f}%", lambda m: share(sum(pick["chosen"] for pick in picks(m)), len(picks(m)))),
        ("Seconds they had for it", "{:.1f}", lambda m: middle([pick["had"] for pick in picks(m)])),
        ("Map won by the side that chose", "{:.0f}%", lambda m: share(
            sum(pick["won"] is True for pick in picks(m)), sum(pick["won"] is not None for pick in picks(m)))),
    ],
    "BACKING SOMEONE WHILE YOU'RE OUT": [
        ("Seconds the first one out has for it", "{:.1f}", lambda m: middle([bet["had"] for bet in first_bets(m)])),
        ("Rounds by day where that's 1.5 seconds or more", "{:.0f}%", lambda m: share(
            sum(bet["had"] >= 1.5 for bet in first_bets(m)), len(rounds(m)) - len(nights(m)))),
        ("Rounds by day where the first one out backed someone", "{:.0f}%", lambda m: share(  # At night they're a zombie.
            sum(bet["on"] >= 0 for bet in first_bets(m)), len(rounds(m)) - len(nights(m)))),
        ("Bets that were right", "{:.0f}%", lambda m: share(
            sum(bet["on"] == bet["won"] for bet in bets(m)), sum(bet["on"] >= 0 for bet in bets(m)))),
    ],
    "DYNAMITE": [
        ("Bundles lit in a match", "{:.1f}", lambda m: tally(m, "fuse") / len(m)),
        ("KOs for every ten of them", "{:.1f}", lambda m: 10 * len(kos(m, "blast")) / tally(m, "fuse") if tally(m, "fuse") else None),
        ("... that were the lighter's own side", "{:.0f}%", lambda m: share(
            sum(ko["by"] < 0 for ko in kos(m, "blast")), len(kos(m, "blast")))),
    ],
    "BRO-ULDERS": [
        ("Round stones sent rolling or back in a match", "{:.1f}", lambda m: tally(m, "roll") / len(m)),
        ("KOs for every ten times", "{:.1f}", lambda m: 10 * len(kos(m, "roll")) / tally(m, "roll") if tally(m, "roll") else None),
        ("... that were the sender's own side", "{:.0f}%", lambda m: share(
            sum(ko["by"] < 0 for ko in kos(m, "roll")), len(kos(m, "roll")))),
    ],
    "DASHES": [
        ("Dashes a minute", "{:.0f}", rate("dash")),
        ("... straight up", "{:.0f}%", lambda m: share(ways(m, "up"), ways(m))),
        ("... straight down", "{:.0f}%", lambda m: share(ways(m, "down"), ways(m))),
        ("... diagonally", "{:.0f}%", lambda m: share(ways(m, "rising", "falling"), ways(m))),
        ("Crates of shots taken in a dash", "{:.0f}%", taken("ammo")),
        ("Prizes taken in a dash", "{:.0f}%", taken("prize")),
        ("Teammates' heads picked up in a dash", "{:.0f}%", taken("head")),
        ("Gold taken in a dash", "{:.0f}%", taken("gold")),
        ("Shots sent back by a dash that wasn't level", "{:.0f}%", taken("shot", 2)),
        ("Player time in the top third of the map", "{:.0f}%", lambda m: share(
            sum(match["time"].get("high", 0) for match in m), sum(match["time"]["alive"] for match in m if "high" in match["time"]))),
    ],
    "A JOB'S LAST SECONDS": [
        ("Maps won by whoever was ahead at half-time", "{:.0f}%", lambda m: held(m, "half")),
        ("Maps won by whoever was ahead with 5 seconds to go", "{:.0f}%", lambda m: held(m, "late")),
        ("Maps whose winner wasn't ahead with 5 seconds to go", "{:.0f}%", snatched),
        ("Points that are earned in those 5 seconds", "{:.0f}%", lambda m: share(
            sum(sum(entry["points"]) - sum(entry["late"]) for entry in job_maps(m)), sum(sum(entry["points"]) for entry in job_maps(m)))),
        ("Maps that go on past their time", "{:.0f}%", lambda m: share(tally(m, "overtime"), len(job_maps(m)))),
        ("Maps in a match", "{:.1f}", lambda m: len(job_maps(m)) / len(m)),
        ("Matches that are as good as over before their last map", "{:.0f}%", settled_early),
        ("Comebacks that last under 2 seconds", "{:.0f}%", lambda m: share(
            sum(life < 2 for life in second_lives(m)), len(second_lives(m)))),
    ],
    "GOLD RUSH": [
        ("Times the gold changes hands on a map", "{:.1f}", gold_a_map("swaps")),
        ("Times it's thrown on a map", "{:.1f}", gold_a_map("hurl")),
        ("... that knocks a rival out", "{:.0f}%", lambda m: share(len(kos(m, "gold")), gold(m, "hurl"))),
        ("... that a teammate catches", "{:.0f}%", lambda m: share(gold(m, "caught"), gold(m, "hurl"))),
        ("... that a rival snatches out of the air", "{:.0f}%", lambda m: share(gold(m, "snatched"), gold(m, "hurl"))),
    ],
    "GOLDEN SWORD": [
        ("Times it changes hands on a map", "{:.1f}", lambda m: per_map(m, len(swaps(m)))),
        ("Seconds somebody keeps it", "{:.1f}", lambda m: middle([time["ticks"] / 60 for time in reigns(m)])),
        ("... the longest in a match", "{:.1f}", lambda m: middle([max(time["ticks"] for time in reigns([match])) / 60
            for match in m if reigns([match])])),
        ("Time nobody has it", "{:.0f}%", lambda m: share(nobody(m), total(m, "time", "play")) if reigns(m) else None),
        ("Times it's thrown on a map", "{:.1f}", lambda m: per_map(m, gold(m, "hurl"))),
    ],
    "CROWDING": [
        ("Pixels to the nearest rival", "{:.0f}", per("space", "gap", "faced")),
        ("Time with a rival too close to react to", "{:.0f}%", lambda m: share(
            total(m, "space", "near"), total(m, "time", "alive"))),
        ("Time with two rivals that close", "{:.1f}%", lambda m: share(
            total(m, "space", "ganged"), total(m, "time", "alive"))),
        ("Time with two enemy shots that close", "{:.1f}%", lambda m: share(
            total(m, "space", "swarmed"), total(m, "time", "alive"))),
        ("Fighters and shots on screen", "{:.1f}", lambda m: total(m, "space", "moving") / total(m, "time", "play")),
        ("Fighter height on screen, in pixels", "{:.0f}", lambda m: total(m, "space", "size") / total(m, "time", "play")),
    ],
    "CONTEST": [
        ("Matches won by a single point", "{:.0f}%", lambda m: share(sum(margin(match) == 1 for match in m), len(m))),
        ("Winner came from behind", "{:.0f}%", lambda m: share(sum(came_back(match) for match in m), len(m))),
        ("Round won by whoever took the first prize", "{:.0f}%", prize_wins),
        ("... taken while the sides were even", "{:.0f}%", lambda m: prize_wins(m, even=True)),
        ("Seconds from the gong to someone having the prize", "{:.1f}", lambda m: middle(
            [seconds for match in m for seconds in match.get("fetches", [])])),
        ("Hits on a piñata a minute", "{:.1f}", rate("whack")),
        ("Seconds from the burst to someone catching the prize", "{:.1f}", lambda m: middle(
            [seconds for match in m for seconds in match.get("scrambles", [])])),
        ("Burst prizes caught by the side that burst them", "{:.0f}%", lambda m: share(
            spills(m, "kept"), spills(m, "kept", "stolen"))),
        ("... that nobody catches", "{:.0f}%", lambda m: share(
            spills(m, "burst") - spills(m, "kept", "stolen"), spills(m, "burst"))),
        ("Round won by the side with the first KO", "{:.0f}%", first_blood_wins),
        ("Rounds nobody wins", "{:.1f}%", lambda m: share(
            sum(entry["winner"] < 0 for entry in rounds(m)), len(rounds(m)))),
        ("Round won by `cpu`, not `late` or `person`", "{:.0f}%", cpu_wins),
    ],
}


def numbers(text):
    """argparse calls this to read 108,204 or 1-30 into a list."""
    found = []
    for part in text.split(","):
        first, _, last = part.partition("-")  # Splits at the first dash; _ is a value we don't need.
        found.extend(range(int(first), int(last or first) + 1))
    if not found or max(found) > 999999:
        raise ValueError(text)
    return found


def play(project, mode, seats, seed, flags):
    events = capture.drive(project, [f"--mode={mode}", f"--seats={seats}", f"--seed={seed}", "--seconds=600",
                                     "--stats", *flags], detail=False)
    summary = events[-1]
    # ** copies one dictionary's entries into another.
    return {"mode": mode, "seats": seats, "seed": seed, **{name: summary[name] for name in ("score", "winner", "complete", "counts")},
            **next(event for event in events if event["event"] == "stats")}


def run(chosen):
    fields = {"mode": chosen.mode.split(","), "seats": chosen.seats or [",".join(["cpu"] * int(count))
                                                                        for count in chosen.players.split(",")]}
    flags = [f"--{name}={getattr(chosen, name)}" for name in ("rules", "set") if getattr(chosen, name)]
    with capture.turn():
        project = capture.revision(chosen.rev) if chosen.rev else chosen.project.resolve()
    entries = [(mode, seats, seed) for mode in fields["mode"] for seats in fields["seats"] for seed in chosen.seed]
    matches = []
    # Several at a time are dealt out in bigger helpings, so fewer of them wait for the slowest.
    helping = chosen.jobs ** 2
    while len(matches) < len(entries):
        with capture.turn(), ThreadPoolExecutor(chosen.jobs) as pool:  # Threads are enough: each only waits for a Godot.
            if chosen.rev:  # Another session's capture may have cleaned it up. The folder is named after the commit.
                project = capture.revision(project.name)
            started = time.monotonic()
            while len(matches) < len(entries) and time.monotonic() - started < HOLD:
                if sys.stderr.isatty():  # Only on a screen; in a log these would pile up.
                    print(f"\r{len(matches) + 1}/{len(entries)}", end="\r", file=sys.stderr, flush=True)
                # map() keeps the order, whichever match ends first. * passes a tuple as separate arguments.
                matches.extend(pool.map(lambda entry: play(project, *entry, flags), entries[len(matches):len(matches) + helping]))
        time.sleep(capture.POLL * 1.2)  # Long enough for a capture that is waiting its turn to get in.
    chosen.out.parent.mkdir(parents=True, exist_ok=True)
    chosen.out.write_text(json.dumps({
        "source": chosen.rev or capture.version(project), "rules": chosen.rules, "set": chosen.set,
        "matches": matches}), encoding="utf-8")
    if unfinished := sum(not match["complete"] for match in matches):  # := assigns inside an expression.
        print(f"{unfinished} match(es) ran past ten minutes and were cut short.")
    table({chosen.out.stem: matches})


def figures(matches, measure, pattern):
    """The measured value as text, and the range that resampling the matches gives."""
    value = measure(matches)
    if value is None:
        return "-", None
    chance = random.Random(1)  # Its own seeded generator, so the same file always prints the same range.
    values = sorted(found for _ in range(RESAMPLES)
                    if (found := measure(chance.choices(matches, k=len(matches)))) is not None)
    low, high = values[len(values) // 20], values[-1 - len(values) // 20]
    if len(matches) < 5:
        return pattern.format(value), None
    plain = pattern.rstrip("%")
    return f"{pattern.format(value)} ({plain.format(low)}-{plain.format(high)})", (low, high)


def table(columns, sections=MEASURES):
    """Prints one column of figures for each named list of matches."""
    names = list(columns)
    lines = [["", *names]]
    lines.append(["Matches", *(str(len(matches)) for matches in columns.values())])
    lines.append(["Rounds / KOs", *(f"{len(rounds(matches))} / {len(kos(matches))}" for matches in columns.values())])
    for heading, measures in sections.items():
        lines += [[], [heading]]
        for label, pattern, measure in measures:
            line, first = [label], None
            for name in names:
                text, reach = figures(columns[name], measure, pattern)
                if name == names[0]:
                    first = reach
                elif first and reach and (reach[0] > first[1] or reach[1] < first[0]):
                    text += " *"
                line.append(text)
            lines.append(line)
    layout(lines)


def happenings(columns):
    """Counts everything the game announces, so a mechanic added later shows up here by itself."""
    kinds = Counter()
    for matches in columns.values():
        for match in matches:
            kinds.update(match.get("counts", {}))
    table(columns, {"EVENTS A MINUTE": [(kind, "{:.1f}", rate(kind)) for kind, _ in kinds.most_common()]})


def layout(lines):
    widths = [max(len(line[index]) for line in lines if len(line) > index) for index in range(max(map(len, lines)))]
    for line in lines:
        # < pads on the right and > on the left, like {0,-20} and {0,20} in C#.
        print("  ".join(f"{cell:{'<' if index == 0 else '>'}{widths[index]}}"
                        for index, cell in enumerate(line)).rstrip())


def powers(matches):
    """Says how much each hero, pattern, effect and world effect gets used, and how often it kills."""
    casts, prizes, killers = Counter(), Counter(), Counter()
    for match in matches:
        casts.update(match["casts"])
        prizes.update(match["prizes"])
        killers.update(ko["form"] for ko in match["kos"] if "form" in ko)
    for part, heading in enumerate(["SUIT", "PATTERN", "EFFECT"]):
        groups = {}
        for source, column in ((casts, 0), (killers, 1), (prizes, 2)):
            for form, count in source.items():
                pieces = form.split("/")
                if len(pieces) == 3 or (part == 0 and form == "TEMP"):
                    groups.setdefault(pieces[part], [0, 0, 0])[column] += count
        lines = [[heading, "Shots", "KOs", "KOs per 100 shots", "Share of KOs", "Taken"]]
        for name, (shots, kills, taken) in sorted(groups.items(), key=lambda item: -item[1][1] / max(1, item[1][0])):
            lines.append([name, str(shots), str(kills), f"{100 * kills / max(1, shots):.0f}",
                          f"{100 * kills / max(1, sum(killers.values())):.0f}%", str(taken) if name != "TEMP" else "-"])
        print()
        layout(lines)
    worlds = [(name, count) for name, count in prizes.most_common() if "/" not in name and name != "TEMP"]
    print()
    layout([["WORLD EFFECT", "Taken"], *([name, str(count)] for name, count in worlds)])
    print(f"\n{sum('/' in form for form in casts)} of the 240 suit forms were fired and "
          f"{sum('/' in form for form in killers)} of them got a KO.")


def guns(matches):
    """Says how rounds go with each gun that everyone starts with, and which ones fill the screen."""
    played = [entry for entry in rounds(matches) if "space" in entry]
    if not played:
        raise capture.Problem("this file was saved before starting guns were recorded. Run it again.")
    parts = [entry["gun"].split("/") if "/" in entry["gun"] else ["none"] * 3 for entry in played]
    for part, heading in enumerate(["STARTING SUIT", "STARTING PATTERN"]):
        groups = {}
        for pieces, entry in zip(parts, played):  # zip walks two lists side by side.
            groups.setdefault(pieces[part], []).append(entry)
        lines = [[heading, "Rounds", "Seconds", "Moving things", "At the busiest", "Two shots close by"]]
        for name, group in sorted(groups.items(), key=lambda item: -busiest(item[1])):
            count = {key: sum(entry["space"][key] for entry in group) for key in ("play", "alive", "swarmed", "moving")}
            lines.append([name, str(len(group)), f"{middle([entry['seconds'] for entry in group]):.1f}",
                          f"{count['moving'] / count['play']:.1f}", f"{busiest(group):.0f}",
                          f"{share(count['swarmed'], count['alive']):.1f}%"])
        print()
        layout(lines)
    suits, patterns = (sorted({pieces[part] for pieces in parts}) for part in (0, 1))
    lines = [["AT THE BUSIEST", *patterns]]
    for suit in suits:
        groups = [[entry for pieces, entry in zip(parts, played) if pieces[:2] == [suit, pattern]] for pattern in patterns]
        lines.append([suit, *(f"{busiest(group):.0f}" if group else "-" for group in groups)])
    print()
    layout(lines)


def busiest(played):
    """The most fighters and shots on screen at once, in a typical round."""
    return middle([entry["space"]["most"] for entry in played])


def show(chosen):
    columns = {}
    for path in chosen.files:
        try:
            matches = json.loads(path.read_text(encoding="utf-8"))["matches"]
        except (OSError, ValueError, KeyError):
            raise capture.Problem(f"{path} isn't a file saved by `measure.py run`.")
        for match in matches:
            group = {"mode": match["mode"], "players": f"{match['seats'].count(',') + 1} players", "": ""}[chosen.by]
            columns.setdefault(" ".join(filter(None, [path.stem, group])), []).append(match)
    if chosen.powers or chosen.guns:
        for name, matches in columns.items():
            print(f"\n=== {name}, {len(matches)} matches")
            (powers if chosen.powers else guns)(matches)
    elif chosen.events:
        happenings(columns)
    else:
        table(columns)


def main():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    commands = parser.add_subparsers(required=True, metavar="run|show")
    play = commands.add_parser("run", help="play a batch of matches and save how they went")
    play.add_argument("out", type=Path, help="the .json file to save")
    play.add_argument("--seed", type=numbers, default="1-30", help="seeds, such as 108,204 or 1-30 (the default)")
    play.add_argument("--mode", default="last", help="last, slayer, desk, run or pay; several with commas")
    play.add_argument("--players", default="4", help="how many CPU players; several with commas, such as 2,3,4")
    play.add_argument("--seats", action="append", help="exact players instead, as in tests\\drive.gd; repeatable")
    play.add_argument("--rules", default="", help="house rules, as in tests\\drive.gd")
    play.add_argument("--set", default="", help="variables to set on Main first")
    play.add_argument("--jobs", type=int, default=1, help="matches to play at the same time, on a computer with nothing else to do")
    play.add_argument("--rev", help="play this commit or branch instead of the working tree")
    play.add_argument("--project", type=Path, default=capture.HERE.parent, help="another checkout of the game")
    play.set_defaults(command=run)
    look = commands.add_parser("show", help="put saved batches side by side")
    look.add_argument("files", type=Path, nargs="+")
    look.add_argument("--by", choices=["mode", "players"], default="", help="split each file into columns")
    look.add_argument("--powers", action="store_true", help="show which suits, patterns and effects get used and kill")
    look.add_argument("--guns", action="store_true", help="show how rounds go with each starting gun")
    look.add_argument("--events", action="store_true", help="count everything the game announces, per minute")
    look.set_defaults(command=show)
    chosen = parser.parse_args()
    if chosen.command is run:
        if not re.fullmatch(r"[234](,[234])*", chosen.players):
            parser.error("--players takes 2, 3 or 4")
        if not set(chosen.mode.split(",")) <= set(MODES):  # <= on sets means "is a subset of".
            parser.error(f"--mode takes {', '.join(MODES)}")
    try:
        chosen.command(chosen)
    except capture.Problem as problem:
        sys.exit(f"error: {problem}")


if __name__ == "__main__":
    main()
