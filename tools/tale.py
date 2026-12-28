"""Tells a match in plain words, a line for everything that happens, for testers who can't watch it.

    godot --headless --path . --script tests/drive.gd -- --seed=301 --seats=person,cpu --detail > LOG
    python tools/tale.py LOG [ROUND ...]
"""
import json
import sys

# How many ticks after a slash what comes of it is told instead of the slash.
SOON = 12
# What did it, for the end of a sentence about whoever did it.
MEANS = {"slash": "with a slash", "sword": "with a thrown sword", "blast": "with an explosion", "stomp": "with a jump on their head",
         "ram": "by flying right into them"}
WORLDS = {"SWING WORLD": "the canyon swings round to its other side", "ROLL WORLD": "the canyon tips onto its side",
          "TILT WORLD": "the canyon falls onto its back"}
# With partners, the first and the third play against the second and the fourth.
TEAMS = {"MOON": "P1 and P3", "SUN": "P2 and P4", "-": "nobody"}


def rows(path):
    # "utf-8-sig" reads files with and without a byte order mark.
    with open(path, encoding="utf-8-sig") as file:
        for line in file:
            if line.startswith("{"):
                yield json.loads(line)


def rounds(path):
    """One list of events per round, each starting with its GO."""
    found = []
    for row in rows(path):
        if row["event"] == "go":
            found.append([])
        if found:
            found[-1].append(row)
    return found


def name(seat):
    return f"P{seat}" if seat else "nobody"


def side(winner):
    names = TEAMS.get(winner, winner)
    return names + (" win" if " and " in names else " wins")


def came_of_it(events, i):
    """Whether a slash led to something that gets its own line."""
    row = events[i]
    who, until = row["player"], row["frame"] + SOON
    for other in events[max(0, i - 3):]:
        if other["frame"] > until:
            return False
        if other["frame"] >= row["frame"] and other["event"] in ("disarm", "ko", "burst", "clash", "parry") and who in (
                other.get("player"), other.get("target")):
            return True
    return False


def tell(events):
    """The story of one round."""
    lines = []
    over, turned, sudden = False, "", False
    # Whoever has called their sword and doesn't have it yet. Until then it cuts people on its way home. A set() is like a HashSet,
    # and discard() doesn't mind if somebody isn't in there.
    called = set()
    for i, row in enumerate(events):
        kind, who, whom = row["event"], row.get("player"), row.get("target")
        means = MEANS.get(row.get("how"), "")
        if row.get("called"):
            called.add(who)
        elif kind == "fetch":
            called.discard(who)
        elif row.get("how") == "sword" and who in called:
            means = "with the sword they've called back"
        text = ""
        if over and kind != "done":
            continue
        if kind == "go":
            text = "GO" + (", and the canyon lies on its back" if row.get("lies") else "")
        elif kind == "slash":
            if not came_of_it(events, i):
                text = f"{name(who)} slashes and hits nothing"
        elif kind == "disarm":
            text = f"{name(who)} knocks the sword out of {name(whom)}'s hand" + (" " + means if means != MEANS["slash"] else "")
        elif kind == "throw":
            text = f"{name(who)} throws their sword"
        elif kind == "stick":
            text = f"{name(who)}'s sword sticks in the rock"
        elif kind == "fetch":
            text = f"{name(who)} has their sword again"
        elif kind == "ping":
            text = f"{name(who)}, who is out, makes {name(whom)}'s lost sword flash"
        elif kind == "clash":
            what = {"punch": "fists", "sword": "flying swords"}.get(row.get("how"), "swords")
            text = f"the {what} of {name(who)} and {name(whom)} clash"
        elif kind == "parry":
            text = f"{name(who)} sends {name(whom)}'s flying sword back"
        elif kind == "punch":
            # A punch that hits has a "knock" a few ticks later.
            if not any(other["event"] == "knock" and other["frame"] - row["frame"] <= 6 for other in events[i + 1:i + 6]):
                text = f"{name(who)} punches and hits nobody"
        elif kind == "knock":
            text = f"{name(who)} knocks {name(whom)} down with a punch" if who else f"falling rock knocks {name(whom)} down"
        elif kind == "boop":
            text = f"falling rock comes down on {name(whom)}"
        elif kind == "ko":
            if not who:
                text = f"the closing walls knock {name(whom)} out"
            elif who == whom:
                text = f"{name(who)} knocks themselves out {means}"
            else:
                text = f"{name(who)} knocks {name(whom)} out {means}"
        elif kind == "burst":
            text = f"{name(who)} bursts the shield of {name(whom)} {means}" if who else f"the shield of {name(whom)} bursts {means}"
        elif kind == "return":
            text = f"{name(who)} gets up again"
        elif kind == "prize" and row["perk"] in WORLDS:
            text = "a card that turns the canyon for everybody is up for grabs"
        elif kind == "prize":
            text = f"a power-up is up for grabs: {row['perk']}"
        elif kind == "omen" and who:
            text = f"{name(who)} gets the card that turns the canyon"
        elif kind == "perk":
            text = f"{name(who)} gets the power-up {row['perk']}" + (f" as well, because {name(whom)} is their partner" if whom else "")
        elif kind == "recall":
            text = f"{name(who)} calls their sword back" if row.get("called") else \
                f"{name(who)}'s sword " + ("flies home to them" if sudden else "turns round in the air")
        elif kind == "hook":
            text = f"{name(who)} flies to their sword"
        elif kind == "unhook":
            # Once they've got there, "has their sword again" says it.
            if not row.get("arrived"):
                text = f"{name(who)} doesn't get all the way to their sword"
        elif kind == "boing" and whom:
            text = f"{name(who)} bounces off {name(whom)}'s head"
        elif kind == "boing" and sudden:
            text = f"a wall throws {name(who)} back into the ring"
        elif kind == "ricochet":
            text = f"{name(who)}'s sword bounces off"
        elif kind == "boom":
            text = f"{name(who)}'s sword blows up"
        elif kind == "pit":
            text = "that leaves a pit in the ground"
        elif kind == "tumble":
            text = f"{name(who)} falls into a pit"
        elif kind == "kip":
            text = f"{name(who)} presses Jump just as they land in it and springs straight out again"
        elif kind == "world":
            if row["world"] in WORLDS:
                turned = row["world"]
                text = WORLDS[turned]
            else:
                text = "the canyon stands up again" if turned != "SWING WORLD" else "the canyon swings back"
        elif kind == "warning":
            text = "a countdown to SUDDEN DEATH starts"
        elif kind == "sudden":
            sudden = True
            text = ("SUDDEN DEATH: every lost sword flies home, the walls on both sides start to close in to a ring, "
                    "and from now on one cut is the end")
        elif kind == "result":
            over = True
            points = ", ".join(f"{TEAMS.get(who, who)} {score}" for who, score in row["score"].items())
            text = f"{side(row['winner'])} the round. Points: {points}"
        elif kind == "done":
            text = f"{side(row['winner'])} the match"
        if text:
            lines.append(f"{row.get('in_map', 0) / 60:5.1f} s  {text}")
    return lines


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    wanted = [int(number) for number in sys.argv[2:]]
    for number, events in enumerate(rounds(sys.argv[1]), 1):
        if not wanted or number in wanted:
            print(f"Round {number}", *tell(events), "", sep="\n")
