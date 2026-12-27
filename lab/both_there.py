"""Films parts made by different scripts on a GitHub Windows computer and joins them into one WebM.

    python lab/both_there.py OUT/NAME lab/both.json [--size=1280x720] [--rate=2600k]

both.json is a list of {"name", "script", "flags", "start", "nth", "skip", "till" or "long"}: a part begins "skip" seconds after the
"nth" line its script prints with "kind" = "start", and ends with the first "till" after that, or after "long" seconds.
A part with "cards" instead of a script is made of pictures and clips (see cards.py): {"name", "cards": "lab/cards.json", "clips": "FOLDER"}.
"""
import json
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(GAME / "tools"), str(GAME / "lab")]
import quiet  # noqa: E402

out = Path(sys.argv[1])
parts = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
options = dict(arg[2:].split("=", 1) for arg in sys.argv[3:])
out.parent.mkdir(parents=True, exist_ok=True)

ffmpeg = shutil.which("ffmpeg")
if not ffmpeg:
    subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "imageio-ffmpeg"], check=True)
    import imageio_ffmpeg
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()


def run(*args):
    began = time.monotonic()
    done = subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", *map(str, args)], capture_output=True, text=True)
    print(f"{args[-1]}: code {done.returncode}, {time.monotonic() - began:.0f} s {done.stderr[-900:]}", flush=True)


def film(i, part):
    """Runs a part's script and keeps only what's wanted. Gives back the events, where the part begins, how long it is and its file."""
    movie = GAME.parent / f"{out.name}-{i + 1}.avi"  # Outside the results: it's far too big to send back.
    if "cards" in part:
        import cards
        short = movie.with_suffix(".mkv")
        long = cards.film(short, json.loads((GAME / part["cards"]).read_text(encoding="utf-8")), part["clips"], ffmpeg)
        print(f"{i + 1} {part['name']}: {long:.1f} s of pictures", flush=True)
        return [], 0.0, long, short
    started = time.monotonic()
    code, text = quiet.godot(["--audio-driver", "Dummy", "--fixed-fps", 60, "--disable-vsync", "--resolution", options.get("size", "1280x720"),
                              "--write-movie", movie, "--quit-after", 12000, "--path", GAME, "--script", GAME / "lab" / part["script"], "--", *part["flags"]], 1500)
    out.with_name(f"{out.name}-{i + 1}.txt").write_text(text, encoding="utf-8")
    events = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
    starts = [e["frame"] for e in events if e["kind"] == part["start"]]
    print(f"{i + 1} {part['name']}: code {code}, {time.monotonic() - started:.0f} s, {len(starts)} starts, movie {movie.stat().st_size / 1e6 if movie.exists() else 0:.0f} MB\n"
          + "\n".join(line for line in text.splitlines() if "ERROR" in line)[:2000], flush=True)
    if len(starts) <= part.get("nth", 0) or not movie.exists():
        return None
    first = starts[part.get("nth", 0)]
    begin = first / 60 + part.get("skip", 0)
    long = part.get("long") or next(e["frame"] for e in events if e["kind"] == part["till"] and e["frame"] > first) / 60 - begin
    short = movie.with_suffix(".mkv")
    run("-ss", f"{begin:.3f}", "-t", f"{long:.3f}", "-i", movie, "-c", "copy", short)
    movie.unlink()
    return events, begin, long, short


with ThreadPoolExecutor(int(options.get("at-once", 2))) as pool:
    films = list(pool.map(film, range(len(parts)), parts))
inputs, chains, names, heard = [], [], [], []
length = 0.0
for i, done in enumerate(films):
    if not done:
        continue
    events, begin, long, short = done
    heard += [dict(e, part=i + 1, at_second=round(e["frame"] / 60 - begin + length, 2)) for e in events if 0 <= e.get("frame", -1) / 60 - begin <= long]
    n = len(names)
    inputs += ["-i", short]
    chains.append(f"[{n}:v]fps=30,setpts=PTS-STARTPTS,fade=t=in:d=0.15,fade=t=out:st={long - 0.25:.3f}:d=0.25,setsar=1[v{n}]")
    chains.append(f"[{n}:a]asetpts=PTS-STARTPTS,afade=t=in:d=0.08,afade=t=out:st={long - 0.45:.3f}:d=0.45[a{n}]")
    names.append(f"[v{n}][a{n}]")
    length += long
out.with_suffix(".json").write_text(json.dumps(heard), encoding="utf-8")
if not names:
    sys.exit(1)
graph = ";".join(chains) + ";" + "".join(names) + f"concat=n={len(names)}:v=1:a=1[v][a]"
run(*inputs, "-filter_complex", graph, "-map", "[v]", "-map", "[a]", "-c:v", "libvpx-vp9", "-b:v", options.get("rate", "2600k"), "-deadline", "realtime",
    "-cpu-used", "5", "-row-mt", "1", "-pix_fmt", "yuv420p", "-c:a", "libopus", "-b:a", "160k", out.with_suffix(".webm"))
run("-i", out.with_suffix(".webm"), "-vn", "-acodec", "pcm_s16le", out.with_suffix(".wav"))
run("-i", out.with_suffix(".webm"), "-vf", "fps=1,scale=320:-1,tile=8x12", "-frames:v", "1", "-q:v", "4", out.with_suffix(".jpg"))

# Without this Windows' own VP9 decoder gives up after a frame or two, so the film never plays for the user.
import fix_colour  # noqa: E402
fixed, note = fix_colour.fix(out.with_suffix(".webm").read_bytes())
print("colours:", note, f"length {length:.1f} s")
if fixed:
    out.with_suffix(".webm").write_bytes(fixed)
