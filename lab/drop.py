"""Leaves only the numbers of some recordings, because the sound itself is big: python lab/drop.py FOLDER [FOLDER ...]"""
import shutil
import sys
from pathlib import Path

for folder in sys.argv[1:]:
    for stems in Path(folder).glob("*/stems"):
        shutil.rmtree(stems)