"""Turns what happened in the takes into sounds: every blow in the film sounds the way it does in the game, on the picture it happens on.

The levels are for a film and not for a fight: music first, then whoever dies, then swords, and feet hardly at all.
"""
BLADES = {1: "deep", 2: "glass", 3: "steel", 4: "hot"}
WAYS = {6: "swing", 7: "roll", 8: "tilt"}  # How the canyon turns.
PERKS = ["double", "twin", "giant", "split", "hook", "bounce", "pierce", "blast"]
TAKES = {"cut": 6, "ko_blow": 6, "ko_burst": 6, "ko_chunk": 5, "clash_bang": 3, "parry": 3, "stomp": 3, "stomp_pop": 3, "whoosh": 2, "jump": 5, "flip": 3, "land": 5,
         "dash": 3, "kick": 3, "dig_usual": 3, "tug": 2, "plop": 3, "slash": 3, "palm": 3, "disarm": 3}


class Cues:
    def __init__(self):
        self.list, self.dips, self.turn = [], [], {}

    def take(self, name):
        """The next version of a sound, so that none comes twice in a row."""
        self.turn[name] = self.turn.get(name, 0) % TAKES[name] + 1
        return self.turn[name]

    def put(self, at, clip, db, pan=0.0, **more):
        self.list.append({"at": round(max(0.0, at), 4), "clip": clip, "db": db, "pan": round(max(-0.8, min(0.8, pan)), 2), **more})

    def event(self, event, at, slow=1.0, loud=0.0):
        """Everything that one thing in a match sounds like."""
        kind, who, pan = event["kind"], event["actor"], (event["sx"] - 640) / 640 * 0.6
        blade = BLADES.get(who, "deep")
        low = {"pitch": max(0.6, slow ** 0.35)} if slow < 0.8 else {}
        if kind == "slash":
            self.put(at, f"slash_{blade}_{self.take('slash')}", -21 + loud, pan, **low)
        elif kind == "ko":
            self.dips.append({"at": round(at, 4), "long": 0.16, "db": -5})
            if event["how"] == "blast":
                self.put(at + 0.02, f"ko_chunk_{self.take('ko_chunk')}", -11 + loud, pan * 0.5)
                self.put(at + 0.06, f"ko_burst_{self.take('ko_burst')}", -10 + loud, pan)
            elif event["how"] == "stomp":
                self.put(at, f"stomp_{self.take('stomp')}", -9 + loud, pan * 0.5)
                self.put(at + 0.12, f"stomp_pop_{self.take('stomp_pop')}", -14 + loud, pan)
                self.put(at, f"ko_burst_{self.take('ko_burst')}", -15 + loud, pan)
            else:
                self.put(at, f"cut_{self.take('cut')}", -11 + loud, pan * 0.5)
                self.put(at + 0.01, f"ko_blow_{self.take('ko_blow')}", -11 + loud, 0.0)
                self.put(at + 0.05, f"ko_burst_{self.take('ko_burst')}", -12 + loud, pan)
        elif kind == "clash":
            self.put(at, f"clash_bang_{self.take('clash_bang')}", -13 + loud, pan * 0.5)
        elif kind == "parry":
            self.put(at, f"parry_{self.take('parry')}", -15 + loud, pan)
        elif kind == "throw":
            self.put(at, f"whoosh_{self.take('whoosh')}", -17 + loud, pan, **low)
            self.put(at, f"fly_{blade}_1", -24 + loud, pan, long=0.6, fade=0.25, **low)
        elif kind == "hum":
            self.put(at, "hum_1", -7 + loud, pan, pitch=max(0.6, slow))
        elif kind == "boom":
            self.put(at, "boom_1", -5 + loud, pan * 0.5)
        elif kind == "stick":
            self.put(at, f"stick_{blade}_1", -19 + loud, pan)
        elif kind == "recall":
            self.put(at, f"tug_{self.take('tug')}", -15 + loud, pan)
            self.put(at, f"come_{blade}_1", -21 + loud, pan, long=0.5, fade=0.1)
        elif kind == "fetch" and event["data"] == 2:
            self.put(at, f"palm_{blade}_{self.take('palm')}", -12 + loud, pan)
        elif kind == "dash":
            self.put(at, f"dash_{self.take('dash')}", -25 + loud, pan)
        elif kind == "kick":
            self.put(at, f"kick_{self.take('kick')}", -28 + loud, pan)
        elif kind == "dig":
            self.put(at, f"dig_usual_{self.take('dig_usual')}", -26 + loud, pan)
        elif kind == "omen" and event["data"] in WAYS:
            self.put(at, f"omen_{WAYS[event['data']]}_1", -13 + loud)
        elif kind == "world" and event["data"] in WAYS:
            self.put(at, f"world_{WAYS[event['data']]}_1", -11 + loud)
        elif kind == "turned" and event["data"] in (6, 7):
            self.put(at, f"turned_{WAYS[event['data']]}_1", -11 + loud)
        elif kind == "perk":
            self.put(at, f"perk_{PERKS[event['data']]}_1", -9 + loud, pan * 0.5)
        elif kind == "bang":
            self.put(at, "turned_tilt_1", -8 + loud)
            for i, late in enumerate((0.55, 0.60, 0.66, 0.70)):
                self.put(at + late, f"plop_{self.take('plop')}", -22 + loud, [-0.4, 0.3, -0.1, 0.5][i], pitch=[1.0, 1.12, 0.89, 1.26][i])


def gather(cut, logs):
    """All the sounds of the film: what happens in each shot, and what the cut asks for on top of that."""
    cues, at = Cues(), 0
    for shot in cut["shots"]:
        skip = shot.get("skip", 0)
        mute = set(shot.get("mute", []))
        for event in logs.get(shot["take"], []):
            on = (event["frame"] - skip) / shot.get("speed", 1.0)
            if 0 <= on < shot["frames"] and event["kind"] not in mute:
                cues.event(event, (at + on) / 60, shot.get("slow", 1.0), shot.get("loud", 0.0))
        at += shot["frames"]
    for extra in cut["sound"].get("extra", []):
        cues.list.append(extra)
    return {**cut["sound"], "cues": sorted(cues.list, key=lambda cue: cue["at"]), "dips": cues.dips + cut["sound"].get("dips", [])}
