"""Builds the web version on a GitHub runner with Windows and plays it in Edge there.

    python tools/webcheck.py OUT/today "swords=1&tilt=1&hills=today" [pictures] [seconds between them] [steps.mjs]

Several runs in one job share the build. Needs fetch_template.py and looks.mjs in tools/ as well.
"""
import os
import subprocess
import sys
from pathlib import Path

to, query = sys.argv[1], sys.argv[2]
count = sys.argv[3] if len(sys.argv) > 3 else "12"
every = sys.argv[4] if len(sys.argv) > 4 else "5"
steps = sys.argv[5] if len(sys.argv) > 5 else "tools/looks.mjs"
web = Path("dist/web")
if not (web / "index.wasm").exists():
    # bench.py gives every command settings of its own, so the template is fetched right before it's needed.
    subprocess.run([sys.executable, "tools/fetch_template.py", "web_nothreads_release.zip"], check=True)
    web.mkdir(parents=True, exist_ok=True)
    subprocess.run([os.environ["GODOT"], "--headless", "--path", ".", "--export-release", "Web", str(web / "index.html")],
                   check=True)
Path(to).parent.mkdir(parents=True, exist_ok=True)
played = subprocess.run(["node", "tools/web.mjs", str(web), f"--query={query}", "--size=960x540", "--boot=30",
                         "--limit=600", f"--steps={steps}", f"--every={every}", f"--count={count}", f"--to={to}"])
sys.exit(played.returncode)
