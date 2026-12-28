"""Films knockouts out of a whole match, with the game's own picture and sound. For the bench:
    python -m pip install -q imageio-ffmpeg
    python tests/film_kill.py OUT --kos=1,2,3 --before=1.4 --after=3.2 --seed=117 --seconds=40 --seats=4 --rules=swords:true
Everything after our own flags goes to tests/record.gd.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import imageio_ffmpeg
import quiet

OURS = {"--kos": "1,2,3", "--before": "1.4", "--after": "3.2", "--zoom": "1", "--crf": "30", "--stills": "0", "--kind": "ko"}
out, *rest = sys.argv[1:]
out = Path(out).resolve()
out.mkdir(parents=True, exist_ok=True)
mine = dict(OURS)
flags = []
for arg in rest:
    name, _, value = arg.partition("=")
    if name in OURS:
        mine[name] = value
    else:
        flags.append(arg)
ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
encoders = subprocess.run([ffmpeg, "-hide_banner", "-encoders"], capture_output=True, text=True).stdout
print(ffmpeg, [name for name in ("libvpx-vp9", "libx264", "h264_mf", "libsvtav1", "libopus", "aac") if name in encoders])
movie = out / "take.avi"
code, text = quiet.godot(["--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync", "--resolution", "1280x720",
                          "--write-movie", movie, "--path", ROOT, "--script", ROOT / "tests" / "record.gd", "--", *flags], 1500)
events = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
(out / "events.json").write_text("\n".join(json.dumps(e) for e in events))
if code or not movie.exists():
    raise SystemExit(f"Recording failed ({code}):\n{text[-3000:]}")
kos = [e for e in events if e["kind"] in mine["--kind"].split("+")]
print(len(events), "events,", len(kos), "knockouts:", [(k["frame"], k.get("how"), k["actor"], k["target"], k["at"]) for k in kos])


def run(*args):
    done = subprocess.run([ffmpeg, "-y", "-hide_banner", "-loglevel", "error", *map(str, args)], capture_output=True, text=True)
    if done.returncode:
        print(done.stderr[-1500:])


for n in [int(x) for x in mine["--kos"].split(",") if x]:
    if n > len(kos):
        continue
    ko = kos[n - 1]
    at = ko["frame"] / 60.0
    start, length = max(0.0, at - float(mine["--before"])), float(mine["--before"]) + float(mine["--after"])
    zoom = float(mine["--zoom"])
    look = "null"
    if zoom > 1:
        w, h = int(1280 / zoom) // 2 * 2, int(720 / zoom) // 2 * 2
        x = min(max(0, ko["at"][0] - w // 2), 1280 - w)
        y = min(max(0, ko["at"][1] - h // 2), 720 - h)
        look = f"crop={w}:{h}:{x}:{y},scale=1280:720:flags=lanczos"
    # The moment itself from close by.
    near_x, near_y = min(max(0, ko["at"][0] - 160), 960), min(max(0, ko["at"][1] - 100), 540)
    close = f"crop=320:180:{near_x}:{near_y},scale=480:-2:flags=lanczos"
    piece = ["-ss", f"{start:.3f}", "-t", f"{length:.3f}", "-i", movie, "-vf", look, "-pix_fmt", "yuv420p"]
    if mine["--stills"] != "0":
        run("-ss", f"{at + 0.034:.3f}", "-i", movie, "-vf", f"crop=320:180:{near_x}:{near_y},scale=960:-2:flags=lanczos", "-frames:v", "1", "-q:v", "3", out / f"ko{n}-hit.jpg")
    elif "libvpx-vp9" in encoders:
        raw = out / f"raw{n}.webm"
        run(*piece, "-c:v", "libvpx-vp9", "-b:v", "0", "-crf", mine["--crf"], "-row-mt", "1", "-cpu-used", "3", "-c:a", "libopus", "-b:a", "128k", raw)
        subprocess.run([sys.executable, str(ROOT / "tools" / "fix_colour.py"), str(raw), str(out / f"ko{n}.webm")])
        if (out / f"ko{n}.webm").exists():
            raw.unlink()
    else:
        run(*piece, "-c:v", "libx264", "-crf", str(int(mine["--crf"]) - 9), "-preset", "slow", "-movflags", "+faststart", "-c:a", "aac", "-b:a", "160k", out / f"ko{n}.mp4")
    run("-ss", f"{at - 0.1:.3f}", "-t", "2.4", "-i", movie, "-vf", f"{look},fps=10,scale=400:-2,tile=4x6", "-frames:v", "1", "-q:v", "4", out / f"ko{n}-sheet.jpg")
    run("-ss", f"{at - 0.05:.3f}", "-t", "0.2", "-i", movie, "-vf", f"{close},tile=4x3", "-frames:v", "1", "-q:v", "4", out / f"ko{n}-frames.jpg")
films = sorted([*out.glob("ko?.webm"), *out.glob("ko?.mp4")])
for film in films:
    heard = subprocess.run([ffmpeg, "-hide_banner", "-i", str(film), "-vn", "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    print(film.name, f"{film.stat().st_size / 1e6:.1f} MB", [line.split("] ")[-1] for line in heard.splitlines() if "mean_volume" in line or "max_volume" in line])
    wrong = subprocess.run([ffmpeg, "-v", "error", "-i", str(film), "-f", "null", "-"], capture_output=True, text=True).stderr.strip()
    print("  plays to its end" if not wrong else f"  BROKEN: {wrong[:300]}")
if len(films) > 1:
    listed = out / "films.txt"
    listed.write_text("".join(f"file '{film.name}'\n" for film in films))
    run("-f", "concat", "-safe", "0", "-i", listed, "-c", "copy", out / f"reel{films[0].suffix}")
    listed.unlink()
movie.unlink()