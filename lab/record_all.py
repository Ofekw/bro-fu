"""Records several takes on a GitHub computer and brings back a WAV and the events of each.

    python lab/record_all.py OUT/real lab/takes.json [--rev=NAME ...]

takes.json is a list of {"name": folder, "flags": [record.gd's flags], "rev": a commit (default: this checkout),
"size": "64x36", "fps": 60, "limit": 900 seconds to record it in, "frames": true to keep the pictures, "stems": true to
keep every group of sounds on its own too, as stems/GROUP.flac, "script": another one in lab instead of record.gd}. Naming a commit in --rev makes bench.py send it.
"""
import array
import json
import shutil
import struct
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import capture  # noqa: E402
import quiet  # noqa: E402


def unpack(movie, out, pictures):
    """Splits Godot's AVI into sound.wav, at 16 bits, and frames/N.jpg. Returns how many frames and seconds there were."""
    raw = memoryview(movie.read_bytes())  # A view, so slicing copies nothing.
    frames, sound, form = 0, [], None
    if pictures:
        (out / "frames").mkdir(parents=True, exist_ok=True)
    stack = [(12, len(raw))]
    while stack:
        at, end = stack.pop()
        while at + 8 <= end:
            name, size = bytes(raw[at:at + 4]), struct.unpack_from("<I", raw, at + 4)[0]
            body = at + 8
            if name in (b"LIST", b"RIFF"):
                stack.append((body + size + (size & 1), end))
                at, end = body + 4, min(end, body + size)
                continue
            if name == b"strf" and size < 40:
                form = struct.unpack_from("<HHIIHH", raw, body)  # format, channels, rate, bytes a second, block, bits
            elif name[2:] == b"wb":
                sound.append(raw[body:body + size])
            elif name[2:] in (b"db", b"dc"):
                if pictures:
                    (out / "frames" / f"{frames}.jpg").write_bytes(raw[body:body + size])
                frames += 1
            at = body + size + (size & 1)
    data = b"".join(sound)
    _, channels, rate, _, _, bits = form
    if bits == 32:
        data = array.array("h", data)[1::2].tobytes()  # The upper half of each sample.
    head = b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, channels, rate, rate * channels * 2, channels * 2, 16)
    (out / "sound.wav").write_bytes(head + b"data" + struct.pack("<I", len(data)) + data)
    return frames, len(data) / channels / 2 / rate


def shrink(stems):
    """Turns each stem into a FLAC, which loses nothing, and drops the silent ones."""
    import soundfile

    for wav in stems.glob("*.wav"):
        sound, rate = soundfile.read(wav, dtype="int16")
        if sound.any():
            soundfile.write(wav.with_suffix(".flac"), sound, rate)
        wav.unlink()


def record(take, out):
    started = time.monotonic()
    folder = out / take["name"]
    folder.mkdir(parents=True, exist_ok=True)
    movie = folder / "take.avi"
    project = capture.revision(take["rev"]) if take.get("rev") else GAME
    # Godot looks for a plan in the project it opens, and an old revision doesn't have this folder.
    flags = [f"--cues={GAME / flag[7:]}" if flag.startswith("--cues=") else flag for flag in take["flags"]]
    script = GAME / "tests" / "record.gd"
    if take.get("stems"):
        script = GAME / "lab" / "stems.gd"
        (folder / "stems").mkdir(exist_ok=True)
        flags.append(f"--stems={(folder / 'stems').resolve().as_posix()}")
    if take.get("script"):
        script = GAME / "lab" / take["script"]
    code, text = quiet.godot(["--audio-driver", "Dummy", "--fixed-fps", take.get("fps", 60), "--disable-vsync", "--resolution", take.get("size", "64x36"),
                              "--write-movie", movie, "--path", project, "--script", script, "--", *flags], take.get("limit", 900))
    (folder / "log.txt").write_text(text, encoding="utf-8")
    events = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
    (folder / "events.json").write_text(json.dumps(events, indent=0), encoding="utf-8")
    trouble = [line for line in text.splitlines() if "ERROR" in line or "Parse Error" in line]
    facts = "no movie"
    if movie.exists():
        frames, seconds = unpack(movie, folder, take.get("frames"))
        facts = f"{frames} frames, {seconds:.2f} s of sound"
        movie.unlink()
    if take.get("stems"):
        shrink(folder / "stems")
    print(f"{take['name']}: code {code}, {facts}, {len(events)} events, {time.monotonic() - started:.0f} s, {len(trouble)} errors", flush=True)
    print("".join(f"    {line}\n" for line in trouble[:12]), end="", flush=True)
    return code == 0 and not trouble


if __name__ == "__main__":
    out, plan, *_ = sys.argv[1:]
    takes = json.loads(Path(plan).read_text(encoding="utf-8"))
    if any(take.get("stems") for take in takes):
        subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "--disable-pip-version-check", "soundfile"], check=True)
    for rev in {take["rev"] for take in takes if take.get("rev")}:
        project = Path(capture.revision(rev))  # Once, before several takes ask for it at the same time.
        (project / "lab").mkdir(exist_ok=True)  # The scripts in here load each other.
        for script in (GAME / "lab").glob("*.gd"):
            shutil.copy(script, project / "lab")
    with ThreadPoolExecutor(3) as pool:
        good = list(pool.map(lambda take: record(take, Path(out)), takes))
    sys.exit(0 if all(good) else 1)