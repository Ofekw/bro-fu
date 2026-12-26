"""Packs songs on a GitHub computer:  python lab/pack_there.py OUT/music canyon-run [...]"""
import os
import subprocess
import sys

out, *songs = sys.argv[1:]
extra = ["--break-system-packages"] if sys.platform == "linux" else []
subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "--disable-pip-version-check", *extra, "soundfile"], check=True)
for song in songs:
    # pack.mjs starts Python again to write the Ogg files, and must find the one that just got the package.
    subprocess.run(["node", "tools/audio/music/pack.mjs", song, f"--wav={out}"], check=True, env={**os.environ, "PYTHON": sys.executable})