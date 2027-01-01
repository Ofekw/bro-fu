"""Exercise paired pickup judge packs without running the game."""
import contextlib
import io
import json
import runpy
import sys
import tempfile
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import taken


def main():
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        before, after = root / "before", root / "after"
        moments = []
        metadata = {}
        for number, light in enumerate(("day", "night"), 1):
            key = f"1:{light}:100"
            metadata[key] = {"eyes": [2], "who": 1, "near": [2], "what": "TWIN"}
            moments.append({"name": f"{number:02}", "seed": 1, "light": light, "tick": 100,
                            "truth": {"fighters": 4}, "there": [{"P2": [[20, 20]]}] * 6})
        for folder in (before, after):
            folder.mkdir()
            (folder / "clutter.json").write_text(json.dumps({"moments": moments}), encoding="utf-8")
            for moment in moments:
                taken.Image.new("RGB", (640, 2160)).save(folder / f"{moment['name']}-frames.png")
        (after / "taken.json").write_text(json.dumps(metadata), encoding="utf-8")
        pack = root / "pack"
        with contextlib.redirect_stdout(io.StringIO()):
            taken.pack(before, after, pack)
        keys = sorted(pack.glob("judge-*-key.json"))
        assert len(keys) == 2
        assignments = []
        for path in keys:
            data = json.loads(path.read_text(encoding="utf-8"))
            assignments.append({(s["seed"], s["light"], s["tick"]): s["set"] for s in data["sheets"].values()})
            answers = {n: {"who": "P1" if s["set"] == "before" else "lost", "what": "TWIN"}
                       for n, s in data["sheets"].items()}
            (pack / data["pack"] / "answers.json").write_text(json.dumps(answers), encoding="utf-8")
        assert len(assignments[0]) == len(assignments[1]) == 2
        assert all(assignments[0][key] != assignments[1][key] for key in assignments[0])
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            taken.mark(pack)
        assert "before who: {'right': 2}" in output.getvalue()
        assert "after who: {'lost': 2}" in output.getvalue()

        first = json.loads(keys[0].read_text(encoding="utf-8"))
        (pack / first["pack"] / "answers.json").write_text("{}", encoding="utf-8")
        try:
            taken.mark(pack)
        except ValueError as error:
            assert "answer every sheet" in str(error)
        else:
            raise AssertionError("A missing judge answer was counted as a result")

        moments[0]["truth"] = {"fighters": 3}
        (before / "clutter.json").write_text(json.dumps({"moments": moments}), encoding="utf-8")
        try:
            taken.pack(before, after, root / "invalid")
        except ValueError as error:
            assert "fights differ" in str(error)
        else:
            raise AssertionError("Mismatched fights were accepted")

        many = []
        metadata = {}
        for seed in range(41):
            moment = moments[1].copy()
            moment["seed"] = seed
            many.append(moment)
            metadata[f"{seed}:night:100"] = {"eyes": [2], "who": 1, "near": [2], "what": "TWIN"}
        for folder in (before, after):
            (folder / "clutter.json").write_text(json.dumps({"moments": many}), encoding="utf-8")
        (after / "taken.json").write_text(json.dumps(metadata), encoding="utf-8")
        try:
            taken.pack(before, after, root / "too-many")
        except ValueError as error:
            assert "at most 40" in str(error)
        else:
            raise AssertionError("A judge was given more than 40 pictures")

        night = root / "night"
        night.mkdir()
        args = ["takenone.py", str(night), "night", "1", "--seeds=1"]
        # run_path executes the command-line entry point; the mocks keep Godot out of this test.
        with mock.patch.object(sys, "argv", args), \
                mock.patch.object(taken.clutter, "play", return_value={"seed": 800, "events": [], "states": {}}) as play, \
                mock.patch.object(taken.clutter, "main"), contextlib.redirect_stdout(io.StringIO()):
            runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools" / "takenone.py"), run_name="__main__")
        assert play.call_args.args[2] == "night"
    print("Pickup judge packs: ok")


if __name__ == "__main__":
    main()
