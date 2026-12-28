"""Plays films to their end in Edge on this PC, with its video chip on, the way the Copilot app does.

    python tools\\plays.py FILM.webm [FILM.webm ...]

Prints PLAYS or BROKEN for each one and ends with code 1 if any is broken. Run it on every film before you hand
it over: one from ffmpeg can stop after a frame or two here and still play on GitHub's machines, which have no
video chip. fix_colour.py repairs those. Needs Node, like web.mjs. Only one of these runs at a time on this PC.
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

LOCK = Path(os.environ["LOCALAPPDATA"]) / "bro-fu" / "timing"
# Loads each film whole, jumps to its middle and back, then plays it through at four times the speed.
STEPS = r"""
export default async page => {
  for (let n = 0; n < FILMS; n++) {
    const told = await page.eval(`(async () => {
      const v = document.createElement("video"); let bad = null; v.muted = true; v.onerror = () => { bad = v.error.message; };
      const wait = (what, ms) => new Promise(r => { v.addEventListener(what, r, { once: true }); setTimeout(r, ms); });
      const ready = wait("loadeddata", 8000);
      v.src = URL.createObjectURL(await (await fetch("/${n}.webm")).blob()); document.body.appendChild(v); await ready;
      v.currentTime = v.duration * 0.6; await wait("seeked", 5000); v.currentTime = 0; await wait("seeked", 5000);
      const from = v.getVideoPlaybackQuality().totalVideoFrames; v.playbackRate = 4; const ended = wait("ended", v.duration * 250 + 6000);
      v.play().catch(() => 0); await Promise.race([ended, wait("error", 1e6)]);
      const line = [${n}, v.ended && !bad ? "PLAYS" : "BROKEN", "length " + v.duration, "stopped at " + v.currentTime.toFixed(2), "frames " + (v.getVideoPlaybackQuality().totalVideoFrames - from), v.videoWidth + "x" + v.videoHeight, bad || ""];
      v.remove(); return "FILM " + line.join(" | ");
    })()`);
    console.log(told);
  }
};
"""


def play(films):
    """Runs them all in one page. Returns what web.mjs printed."""
    # The folder is gone again when the block ends, like a "using" in C#.
    with tempfile.TemporaryDirectory(prefix="bf-plays-", ignore_cleanup_errors=True) as name:
        folder = Path(name)
        (folder / "index.html").write_text("<!doctype html><title>films</title>", encoding="utf-8")
        (folder / "steps.mjs").write_text(STEPS.replace("FILMS", str(len(films))), encoding="utf-8")
        for number, film in enumerate(films):  # Index and item together, like Select((film, i) => ...).
            try:
                os.link(film, folder / f"{number}.webm")
            except OSError:  # A link can't reach another drive.
                shutil.copy(film, folder / f"{number}.webm")
        began = time.monotonic()
        while True:
            try:
                LOCK.mkdir(parents=True)  # Only one program can make the folder, so having made it means it's your turn.
                break
            except FileExistsError:
                if time.monotonic() - began > 600:
                    sys.exit(f"{LOCK} was held for ten minutes. Nothing was tested.")
                time.sleep(2)
        try:
            (LOCK / "who.txt").write_text(f"plays.py: {', '.join(film.name for film in films)}", encoding="utf-8")
            done = subprocess.run(["node", Path(__file__).with_name("web.mjs"), folder, "--size=1280x720", "--boot=1",
                                   f"--steps={folder / 'steps.mjs'}", "--limit=280"],
                                  capture_output=True, text=True, encoding="utf-8", errors="replace")
        finally:
            shutil.rmtree(LOCK, ignore_errors=True)
    return done.stdout + done.stderr


def main():
    films = [Path(name) for name in sys.argv[1:]]
    if not films:
        sys.exit(__doc__)  # A text instead of a number prints it and ends with code 1.
    missing = [str(film) for film in films if not film.is_file()]
    if missing:
        sys.exit(f"No such film: {', '.join(missing)}")
    said = play(films)
    told = [line.split("FILM ", 1)[1] for line in said.splitlines() if "FILM " in line]
    for line in told:
        number, rest = line.split(" | ", 1)
        print(f"{films[int(number)]}: {rest}")
    if len(told) < len(films):
        print("BROKEN or not tested, no answer for:", ", ".join(str(film) for film in films[len(told):]))
        print(said[-1500:])
    # all() of an empty list is true, so the count has to be checked as well.
    sys.exit(0 if len(told) == len(films) and all(" | PLAYS | " in line for line in told) else 1)


if __name__ == "__main__":
    main()
