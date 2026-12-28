"""Sheets of pictures out of a finished film, the way a browser shows them: python frames.py FILM OUT NAME=START:STEP:COUNT[:COLUMNS[:WIDE]] ...

NAME.jpg gets COUNT pictures from START on, one every STEP seconds, each with its time. NAME=@1.5,2,7.25[:COLUMNS[:WIDE]] picks single times. FILM can be several with a | between
them, and then every sheet shows the same times of all of them. A name that ends in "0" counts from 0, for openings that
a judge should take for the beginning of a film. Takes the lock that keeps everybody else's browser quiet, and never plays any sound.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[3] / "tools"
LOCK = Path(os.environ["LOCALAPPDATA"]) / "bro-fu" / "timing"
STEPS = r"""
import { writeFileSync } from "node:fs";
const SHEETS = JSON.parse(process.env.SHEETS);
export default async page => {
  for (let n = 0; n < FILMS; n++) console.log("LENGTH " + await page.eval(`(async () => {
    const v = document.createElement("video"); v.muted = true; v.preload = "auto";
    v.src = URL.createObjectURL(await (await fetch("/film${n}.webm")).blob()); document.body.appendChild(v); (window.films ??= []).push(v);
    await new Promise((done, fail) => { v.onloadeddata = done; v.onerror = () => fail(new Error(v.error.message)); setTimeout(() => fail(new Error("never loaded")), 20000); });
    return v.duration + " s, " + v.videoWidth + "x" + v.videoHeight;
  })()`));
  for (const s of SHEETS) {
    const data = await page.eval(`(async s => {
      const all = window.films.flatMap(v => s.times.map(at => [v, at])), first = window.films[0];
      const high = Math.round(s.wide * first.videoHeight / first.videoWidth), rows = Math.ceil(all.length / s.columns);
      const c = document.createElement("canvas"); c.width = s.columns * (s.wide + 4); c.height = rows * (high + 4);
      const on = c.getContext("2d"); on.fillStyle = "#20242c"; on.fillRect(0, 0, c.width, c.height); on.imageSmoothingQuality = "high";
      for (let i = 0; i < all.length; i++) {
        const [v, at] = all[i];
        if (at >= v.duration) continue;
        const seeked = new Promise(done => v.addEventListener("seeked", done, { once: true }));
        v.currentTime = at + 0.5 / 60; await seeked; await new Promise(done => setTimeout(done, 30));
        const x = i % s.columns * (s.wide + 4), y = Math.floor(i / s.columns) * (high + 4), told = (s.zero ? at - s.start : at).toFixed(2) + " s";
        on.drawImage(v, x, y, s.wide, high);
        on.font = "bold 18px sans-serif"; on.fillStyle = "rgba(0,0,0,.65)"; on.fillRect(x, y + high - 26, on.measureText(told).width + 14, 26);
        on.fillStyle = "#fff"; on.fillText(told, x + 7, y + high - 7);
      }
      return c.toDataURL("image/jpeg", 0.8);
    })(${JSON.stringify(s)})`);
    writeFileSync(s.path, Buffer.from(data.split(",")[1], "base64"));
    console.log("SHEET " + s.path);
  }
};
"""


def main():
    films, out = [Path(name) for name in sys.argv[1].split("|")], Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    sheets = []
    for word in sys.argv[3:]:
        name, _, numbers = word.partition("=")
        if numbers.startswith("@"):
            times, *more = numbers[1:].split(":")
            times = [float(at) for at in times.split(",")]
        else:
            start, step, count, *more = numbers.split(":")
            times = [float(start) + i * float(step) for i in range(int(count))]
        sheets.append({"path": str(out / f"{name}.jpg"), "times": times, "start": times[0], "count": len(times), "columns": int(more[0]) if more else 6,
                       "wide": int(more[1]) if len(more) > 1 else 480, "zero": name.endswith("0")})
    until = time.time() + 900
    while True:
        try:
            LOCK.mkdir(parents=True)
            break
        except FileExistsError:
            if time.time() > until:
                sys.exit("Somebody else has been using the computer for 15 minutes.")
            time.sleep(1.0)
    try:
        (LOCK / "who.txt").write_text("trailer: frames.py", encoding="utf-8")
        with tempfile.TemporaryDirectory(prefix="bf-frames-", ignore_cleanup_errors=True) as name:
            folder = Path(name)
            (folder / "index.html").write_text("<!doctype html><title>film</title>", encoding="utf-8")
            (folder / "steps.mjs").write_text(STEPS.replace("FILMS", str(len(films))), encoding="utf-8")
            for number, film in enumerate(films):
                shutil.copy2(film, folder / f"film{number}.webm")  # The server only knows this kind of film, and the browser looks at what's inside.
            done = subprocess.run(["node", TOOLS / "web.mjs", folder, "--size=1280x720", "--boot=1", f"--steps={folder / 'steps.mjs'}", "--limit=280"],
                                  capture_output=True, text=True, encoding="utf-8", errors="replace", env={**os.environ, "SHEETS": json.dumps(sheets)})
    finally:
        shutil.rmtree(LOCK, ignore_errors=True)
    said = done.stdout + done.stderr
    print("\n".join(line for line in said.splitlines() if line.startswith(("LENGTH", "SHEET"))) or said[-1500:])
    for sheet in sheets:
        path = Path(sheet["path"])
        print(path, f"{path.stat().st_size // 1024} KB" if path.exists() else "MISSING")


if __name__ == "__main__":
    main()
