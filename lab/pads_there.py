"""Plays the real game from a web build of this checkout in Edge with two made-up pads, and holds their shakes against the match.

    python lab/pads_there.py OUT [SECONDS]
"""
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

out = Path(sys.argv[1])
seconds = sys.argv[2] if len(sys.argv) > 2 else "60"
out.mkdir(parents=True, exist_ok=True)
site = GAME.parent / "site-pads"
site.mkdir(exist_ok=True)
project = GAME / "project.godot"
text = project.read_text(encoding="utf-8")
assert "[autoload]" not in text
project.write_text(text + '\n[autoload]\n\nTell="*res://lab/tell.gd"\n', encoding="utf-8", newline="\n")
code, said = quiet.godot(["--headless", "--path", GAME, "--import"], 600)
print("import:", code, [line for line in said.splitlines() if "ERROR" in line][:5], flush=True)
code, said = quiet.godot(["--headless", "--path", GAME, "--export-pack", "Web", site / "index.pck"], 600)
print("pack:", code, (site / "index.pck").stat().st_size, [line for line in said.splitlines() if "ERROR" in line][:5], flush=True)
project.write_text(text, encoding="utf-8", newline="\n")
# The engine itself is the same official build that the live site uses.
for name in ["index.html", "index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
    urllib.request.urlretrieve("https://ofekw.github.io/bro-fu/" + name, site / name)
page = (site / "index.html").read_text(encoding="utf-8")
(site / "index.html").write_text(re.sub(r'"index.pck":\d+', f'"index.pck":{(site / "index.pck").stat().st_size}', page), encoding="utf-8")

bad = 0
for name, more in {"pads": [f"--picture={out / 'settings.jpg'}"], "broken": ["--broken"]}.items():
    run = subprocess.run(["node", "tools/web.mjs", str(site), "--query=view=2d", "--size=960x540", "--boot=14", "--steps=lab/pads.mjs",
                          f"--for={seconds}", f"--out={out / (name + '.json')}", f"--limit={int(seconds) + 150}", *more],
                         cwd=GAME, capture_output=True, text=True, encoding="utf-8", errors="replace")
    (out / f"{name}.txt").write_text(run.stdout + "\n--- errors\n" + run.stderr, encoding="utf-8")
    print(f"=== {name}: code {run.returncode}\n{run.stdout[:6000]}\n{run.stderr[:800]}", flush=True)
    bad += run.returncode != 0
sys.exit(bad)
