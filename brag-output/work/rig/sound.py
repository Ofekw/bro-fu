"""Makes the soundtrack on GitHub's Linux computers: the clips that the cut asks for, the song, the mix, and pictures of it.

    python sound.py OUT CUT.json [song,song...]
"""
import json
import subprocess
import sys
from pathlib import Path

import render

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2]


def main(out, cut, songs):
    render.prepare()
    cues = {cue["clip"] for cue in json.loads(Path(cut).read_text(encoding="utf-8"))["cues"]}
    clips, folder = out.parent / "clips", out / "sound"
    folder.mkdir(parents=True, exist_ok=True)
    render.sh("node", GAME / "tools/audio/render.mjs", clips, *sorted(cues - {"riser", "boom", "suck"}))
    for song in songs:
        wav = folder / f"{song}.wav"
        done = render.sh("node", HERE / "soundtrack.mjs", cut, clips, wav, f"--song={song}", f"--kept={out.parent / 'kept'}", f"--stems={out.parent / 'stems'}")
        print(song, done.stdout[-1200:], flush=True)
        if done.returncode:
            continue
        # The wave over the spectrum, with a line on every bar.
        lines = ",".join(f"drawbox=x={round((4 + 4 * bar) / 63 * 1920)}:y=0:w=1:h=ih:color=white@0.35:t=fill" for bar in range(15))
        render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", wav, "-filter_complex",
                  f"[0:a]asplit=2[a][b];[a]showwavespic=s=1920x240:colors=0x49e2ff[w];[b]showspectrumpic=s=1920x420:legend=0:fscale=log:color=magma:drange=90[s];[w][s]vstack,{lines}[v]",
                  "-map", "[v]", "-frames:v", "1", folder / f"{song}.jpg")
        render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", wav, "-c:a", "aac", "-b:a", "256k", folder / f"{song}.m4a")


if __name__ == "__main__":
    main(Path(sys.argv[1]), sys.argv[2], sys.argv[3].split(",") if len(sys.argv) > 3 else ["anthem"])
