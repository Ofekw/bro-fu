"""Copies a file or folder of the checkout into the results: python lab/keep.py game/audio OUT/audio"""
import shutil
import sys
from pathlib import Path

source, target = Path(sys.argv[1]), Path(sys.argv[2])
if source.is_dir():
    shutil.copytree(source, target, dirs_exist_ok=True)
else:
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(source, target)
print("kept", target)