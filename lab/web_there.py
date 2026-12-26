"""Plays a web build of this checkout in Edge on a GitHub Windows computer and brings back what it sends to the speakers.

    python lab/web_there.py OUT "NAME|QUERY|SECONDS[|SIZE]" ...

QUERY is what follows "?" in the address: lab/webmatch.gd reads it. SECONDS is the most it may take; it stops at the
end of the match. Everything ends up in OUT/NAME.wav, .json and .txt.
"""
import re
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
site = GAME.parent / "site"
site.mkdir(exist_ok=True)
project = GAME / "project.godot"
text = project.read_text(encoding="utf-8")
project.write_text(re.sub(r'run/main_scene=".*?"', 'run/main_scene="res://lab/webmatch.tscn"', text), encoding="utf-8", newline="\n")
code, said = quiet.godot(["--headless", "--path", GAME, "--import"], 600)
print("import:", code, [line for line in said.splitlines() if "ERROR" in line][:5], flush=True)
code, said = quiet.godot(["--headless", "--path", GAME, "--export-pack", "Web", site / "index.pck"], 600)
print("pack:", code, (site / "index.pck").stat().st_size, [line for line in said.splitlines() if "ERROR" in line][:5], flush=True)
# The engine itself is the same official build that the live site uses.
for name in ["index.html", "index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
    urllib.request.urlretrieve("https://ofekw.github.io/bro-fu/" + name, site / name)
page = (site / "index.html").read_text(encoding="utf-8")
(site / "index.html").write_text(re.sub(r'"index.pck":\d+', f'"index.pck":{(site / "index.pck").stat().st_size}', page), encoding="utf-8")

for job in sys.argv[2:]:
    name, query, seconds, *size = job.split("|")
    began = time.monotonic()
    run = subprocess.run(["node", "tools/web.mjs", str(site), f"--query={query}", f"--size={size[0] if size else '640x360'}", "--boot=2",
                          "--settle=0", "--steps=lab/listen.mjs", f"--for={seconds}", "--until=end", f"--limit={int(seconds) + 120}",
                          f"--wav={out / (name + '.wav')}"], cwd=GAME, capture_output=True, text=True, encoding="utf-8", errors="replace")
    (out / f"{name}.txt").write_text(run.stdout + "\n--- errors\n" + run.stderr, encoding="utf-8")
    print(f"{name}: code {run.returncode}, {time.monotonic() - began:.0f} s\n{run.stdout[:1500]}\n{run.stderr[:800]}", flush=True)
