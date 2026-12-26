"""Films showcase.gd, or film.gd, on a GitHub Windows computer and brings back a WebM, its sound and a sheet of stills.

    python lab/film_there.py OUT/NAME [--size=1280x720] [--rate=2600k] [--scout=SECONDS] [--script=film.gd] -- FLAGS FOR THE SCRIPT

--scout first plays forty matches without a picture and films the one with the most to hear.
"""
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(GAME / "tools"), str(GAME / "lab")]
import quiet  # noqa: E402

cut = sys.argv.index("--")  # What comes before belongs to this script, what comes after to the game.
mine, theirs = sys.argv[1:cut], sys.argv[cut + 1:]
out = Path(mine[0])
options = dict(arg[2:].split("=", 1) for arg in mine[1:])
out.parent.mkdir(parents=True, exist_ok=True)
movie = GAME.parent / (out.name + ".avi")  # Outside the results: it's far too big to send back.

if "scout" in options:
    code, text = quiet.godot(["--headless", "--path", GAME, "--script", GAME / "lab" / "showcase.gd", "--", "--part=scout", f"--seconds={options['scout']}"], 600)
    lines = [line for line in text.splitlines() if line.startswith(("seed", "best")) or "ERROR" in line]
    print("\n".join(lines))
    best = next((line.split()[-1] for line in lines if line.startswith("best")), None)
    if best:
        theirs.append(f"--seed={best}")

started = time.monotonic()
code, text = quiet.godot(["--audio-driver", "Dummy", "--fixed-fps", 60, "--disable-vsync", "--resolution", options.get("size", "1280x720"),
                          "--write-movie", movie, "--quit-after", 9000, "--path", GAME, "--script", (GAME / "lab" / options.get("script", "showcase.gd")).resolve(), "--", *theirs], 1200)
out.with_suffix(".txt").write_text(text, encoding="utf-8")
print(f"code {code}, {time.monotonic() - started:.0f} s, movie {movie.stat().st_size / 1e6 if movie.exists() else 0:.0f} MB")
print("\n".join(line for line in text.splitlines() if "ERROR" in line or line.startswith(("level", "mode", "began", "ended")))[:3000], flush=True)
events = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
out.with_suffix(".json").write_text(json.dumps(events), encoding="utf-8")
if not movie.exists():
    sys.exit(1)

ffmpeg = shutil.which("ffmpeg")
if not ffmpeg:
    subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "imageio-ffmpeg"], check=True)
    import imageio_ffmpeg
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
print("ffmpeg:", ffmpeg)


def run(*args):
    began = time.monotonic()
    done = subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", *map(str, args)], capture_output=True, text=True)
    print(f"{args[-1]}: code {done.returncode}, {time.monotonic() - began:.0f} s {done.stderr[-600:]}", flush=True)


run("-i", movie, "-vn", "-acodec", "pcm_s16le", out.with_suffix(".wav"))
run("-i", movie, "-vf", "fps=1/2,scale=300:-1,tile=6x6", "-frames:v", "1", "-q:v", "4", out.with_suffix(".jpg"))
run("-i", movie, "-vf", "fps=30", "-c:v", "libvpx-vp9", "-b:v", options.get("rate", "2600k"), "-deadline", "realtime", "-cpu-used", "5",
    "-row-mt", "1", "-pix_fmt", "yuv420p", "-c:a", "libopus", "-b:a", "160k", out.with_suffix(".webm"))
movie.unlink()

# Without this Windows' own VP9 decoder gives up after a frame or two, so the film never plays for the user.
import fix_colour  # noqa: E402
fixed, note = fix_colour.fix(out.with_suffix(".webm").read_bytes())
print("colours:", note)
if fixed:
    out.with_suffix(".webm").write_bytes(fixed)
