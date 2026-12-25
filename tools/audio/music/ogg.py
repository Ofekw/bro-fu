"""Saves a WAV as Ogg Vorbis, at about 120 kbit/s: python ogg.py IN.wav OUT.ogg

pack.mjs runs this. It needs one package: pip install soundfile
"""

import sys

import soundfile

source, target = sys.argv[1:]

# `with` closes both files at the end of the block, like C#'s `using`.
with soundfile.SoundFile(source) as wav, soundfile.SoundFile(
    target, "w", wav.samplerate, wav.channels, format="OGG", subtype="VORBIS", compression_level=0.6
) as ogg:
    # A whole song in one write can overflow the encoder's stack, so it goes in small pieces.
    # blocks() yields them one at a time, like an iterator method in C#.
    for piece in wav.blocks(4096):
        ogg.write(piece)
