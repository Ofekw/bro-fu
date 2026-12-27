"""Scores how far each fighter and each sword nobody holds stands out in the pictures capture.py saved.

    python tools\\standout.py C:\\shots\\before C:\\shots\\after
    python tools\\standout.py C:\\shots\\after --sheet=C:\\shots\\cuts.jpg

A score counts the other places in the picture that catch the eye at least as much: 0 means nothing
else does, and lower is better. "Catching the eye" is how different a spot's average colour is from the
ring around it. The score bar, the bottom strip and everything near another fighter or sword don't count.
"""
import argparse
import itertools
import json
import math
import statistics
import sys
import tempfile
import tkinter
from pathlib import Path

import jpeg

HUD_TOP, HUD_BOTTOM = 90, 26  # Screen pixels that never belong to the fight.
CUT, ACROSS = 96, 12  # The size of a cut-out on the sheet, and how many fit in a row.
# How much light each stored colour value stands for.
LIGHT = [v / 3294.6 if v <= 10 else ((v / 255 + 0.055) / 1.055) ** 2.4 for v in range(256)]


def lab(red, green, blue):
    """OKLab: lightness and two colour axes, where equal distances look about equally different."""
    r, g, b = LIGHT[red], LIGHT[green], LIGHT[blue]
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


class Picture:
    """One still at half size. All positions and sizes in here are in half-size pixels."""

    def __init__(self, path):
        small = tkinter.PhotoImage(file=path).subsample(2)
        self.width, self.height = small.width(), small.height()
        self.top, self.bottom = HUD_TOP // 2, self.height - HUD_BOTTOM // 2
        data = small.data(format="ppm")[-self.width * self.height * 3:]  # What's left after the header.
        known = {}
        colours = []
        for pixel in zip(data[0::3], data[1::3], data[2::3]):  # [0::3] takes every third byte from the first.
            if pixel not in known:
                known[pixel] = lab(*pixel)
            colours.append(known[pixel])
        # A running total per channel, so the sum over any box is four lookups.
        self.totals = []
        for channel in zip(*colours):  # zip(*rows) turns a list of rows into a list of columns.
            total = [[0.0] * (self.width + 1)]
            for y in range(self.height):
                line = itertools.accumulate(channel[y * self.width:(y + 1) * self.width], initial=0.0)
                total.append([above + here for above, here in zip(total[-1], line)])
            self.totals.append(total)

    def box(self, x, y, width, height):
        left, top = max(0, round(x - width / 2)), max(self.top, round(y - height / 2))
        right, bottom = min(self.width, round(x + width / 2)), min(self.bottom, round(y + height / 2))
        return left, top, right, bottom, max(0, right - left) * max(0, bottom - top)

    def pull(self, x, y, width, height):
        """How different the average colour of a box is from the ring around it."""
        left, top, right, bottom, inside = self.box(x, y, width, height)
        far_left, far_top, far_right, far_bottom, whole = self.box(x, y, width * 2.6, height * 2.6)
        if not inside or whole <= inside:
            return 0.0
        gap = 0.0
        for t in self.totals:
            near = t[bottom][right] - t[top][right] - t[bottom][left] + t[top][left]
            far = t[far_bottom][far_right] - t[far_top][far_right] - t[far_bottom][far_left] + t[far_top][far_left]
            gap += (near / inside - (far - near) / (whole - inside)) ** 2
        return math.sqrt(gap)

    def rivals(self, width, height, taken):
        """The pull of every separate spot on the screen that isn't near something in the fight."""
        step = max(2, round(height / 3.5))
        spots = []
        for y in range(self.top + step, self.bottom - step, step):
            for x in range(step, self.width - step, step):
                if all(abs(x - tx) > reach or abs(y - ty) > reach for tx, ty, reach in taken):
                    spots.append((self.pull(x, y, width, height), x, y))
        spots.sort(reverse=True)
        # Strongest first, skipping anything that overlaps a spot already kept. Cells keep that check short.
        kept, cells = [], {}
        for pull, x, y in spots:
            column, row = int(x // width), int(y // height)
            near = (spot for i in (-1, 0, 1) for j in (-1, 0, 1) for spot in cells.get((column + i, row + j), ()))
            if all(abs(x - kx) > width or abs(y - ky) > height for kx, ky in near):
                kept.append(pull)
                cells.setdefault((column, row), []).append((x, y))
        return kept


def score(path, where):
    """One entry per fighter and sword in a picture."""
    picture = Picture(path)
    things = [("fighter", spot) for spot in where["fighters"]] + [("sword", spot) for spot in where.get("swords", [])]
    # A badge floats over each fighter, so what's within two body lengths belongs to them.
    taken = [(spot["at"][0] / 2, spot["at"][1] / 2, spot["tall"] / 2 * (2.2 if kind == "fighter" else 1.5))
             for kind, spot in things]
    known, found = {}, []
    for kind, spot in things:
        (x, y), tall = (value / 2 for value in spot["at"]), max(4.0, spot["tall"] / 2)
        if not (0 <= x < picture.width and picture.top <= y < picture.bottom):
            continue
        shape = (round(tall * (0.9 if kind == "fighter" else 1.1), 1), round(tall * (1.15 if kind == "fighter" else 1.1), 1))
        if shape not in known:
            known[shape] = picture.rivals(*shape, taken)
        pull = max(picture.pull(x + i, y + j, *shape) for i in (-2, 0, 2) for j in (-3, -1, 1, 3))
        found.append({"who": f"P{spot['player']}" + (" sword" if kind == "sword" else ""), "path": path,
                      "at": spot["at"], "score": sum(other >= pull for other in known[shape])})
    return found


def study(folder):
    """Scores every picture in a set. Two moments can share a tick, so each tick counts once."""
    data = json.loads((folder / "set.json").read_text(encoding="utf-8"))
    found = []
    for take in data["takes"]:
        for moment in {moment["tick"]: moment for moment in take["moments"]}.values():
            if "where" not in moment:
                sys.exit(f"error: {folder} was captured before capture.py saved positions. Capture it again with --like.")
            for entry in score(folder / moment["still"], moment["where"]):
                found.append({**entry, "take": take["light"] or "any light"})
    return found


def sheet(found, out):
    """Cut-outs of every fighter, easiest to find first."""
    fighters = sorted((entry for entry in found if "sword" not in entry["who"]), key=lambda entry: entry["score"])
    rows = math.ceil(len(fighters) / ACROSS)
    page = tkinter.PhotoImage(width=ACROSS * (CUT + 4), height=rows * (CUT + 4))
    page.put("#202020", to=(0, 0, page.width(), page.height()))
    for i, entry in enumerate(fighters):
        picture = tkinter.PhotoImage(file=entry["path"])
        x = min(max(0, round(entry["at"][0]) - CUT // 2), picture.width() - CUT)
        y = min(max(0, round(entry["at"][1]) - CUT // 2), picture.height() - CUT)
        row, column = divmod(i, ACROSS)  # Quotient and remainder together, like Math.DivRem.
        page.copy_replace(picture, from_coords=(x, y, x + CUT, y + CUT), to=(column * (CUT + 4), row * (CUT + 4)))
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as scratch:
        page.write(Path(scratch) / "sheet.png", format="png")
        jpeg.save([(Path(scratch) / "sheet.png", out)])


def main():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    parser.add_argument("sets", type=Path, nargs="+", help="folders made by capture.py")
    parser.add_argument("--sheet", type=Path, help="save cut-outs of the last set's fighters, easiest to find first")
    chosen = parser.parse_args()
    tkinter.Tk().withdraw()  # Tk reads PNGs far faster than Python can. It needs a window, which stays hidden.
    studies = [study(folder) for folder in chosen.sets]

    print("How many other places catch the eye as much (median, then the worst picture). Lower is better.\n")
    wide = max(16, *(len(folder.name) + 2 for folder in chosen.sets))
    print(" " * 22 + "".join(f"{folder.name:>{wide}}" for folder in chosen.sets))
    lines = dict.fromkeys((entry["take"], entry["who"]) for found in studies for entry in found)  # Distinct, in order.
    order = sorted(lines, key=lambda line: (line[0] == "night", "sword" in line[1], line[1]))
    for take, who in order:
        cells = []
        for found in studies:
            scores = [entry["score"] for entry in found if (entry["take"], entry["who"]) == (take, who)]
            cells.append(f"{statistics.median(scores):.0f} ({max(scores)})" if scores else "-")
        print(f"{take:<10}{who:<12}" + "".join(f"{cell:>{wide}}" for cell in cells))
    for name, wanted in (("Fighters", False), ("Swords", True)):
        cells = []
        for found in studies:
            scores = [entry["score"] for entry in found if ("sword" in entry["who"]) == wanted]
            cells.append(f"{statistics.median(scores):.0f} ({max(scores)})" if scores else "-")
        print(f"{'all':<10}{name:<12}" + "".join(f"{cell:>{wide}}" for cell in cells))
    print(f"\nHardest to find in {chosen.sets[-1].name}:")
    for entry in sorted(studies[-1], key=lambda entry: -entry["score"])[:6]:
        print(f"  {entry['who']:<8} {entry['score']:>4}  {entry['path'].name} at {entry['at'][0]:.0f}, {entry['at'][1]:.0f}")
    if chosen.sheet:
        out = chosen.sheet.resolve().with_suffix(".jpg")
        sheet(studies[-1], out)
        print(f"\nSaved {out}, easiest first, {ACROSS} to a row.")


if __name__ == "__main__":
    main()
