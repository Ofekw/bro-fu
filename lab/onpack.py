"""Runs a suite against an exported pack, so it reads what players download: python lab/onpack.py PACK tests/sound.gd"""
import os
import shutil
import subprocess
import sys
import tempfile

pack, suite = (os.path.abspath(path) for path in sys.argv[1:3])
print(os.path.getsize(pack), "bytes")
# What isn't in the pack is looked for in the folder it runs from, and exports leave out the tests.
with tempfile.TemporaryDirectory() as beside:
    os.mkdir(beside + "/tests")
    shutil.copy("tests/stage.gd", beside + "/tests/stage.gd")
    sys.exit(subprocess.run([os.environ["GODOT"], "--headless", "--main-pack", pack, "--script", suite], cwd=beside).returncode)
