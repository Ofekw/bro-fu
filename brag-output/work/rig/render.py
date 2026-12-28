"""Runs on GitHub's Linux computers: films takes with Godot on a screen that isn't there, and makes sheets of them.

    python render.py OUT takes TAKES.json [name,name...] [--small] [--sparse]   films takes, then a sheet of pictures for each
    python render.py OUT scout FROM TO [flags...]          plays seeds FROM..TO without drawing and keeps what happened
python render.py OUT scan SCRIPT.gd FROM TO            goes through the stages of seeds FROM..TO with that script and keeps what it prints

Everything lands in OUT, the folder that bench.py brings back.
"""
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2]
GODOT = os.environ.get("GODOT", "godot")
CORES = os.cpu_count() or 4


def sh(*words, **more):
    done = subprocess.run([str(word) for word in words], capture_output=True, text=True, errors="replace", **more)
    if done.returncode:
        print("FAILED", " ".join(str(word) for word in words)[:300], "\n", done.stdout[-3000:], done.stderr[-3000:], flush=True)
    return done


def prepare():
    """A screen in memory, a software renderer and ffmpeg."""
    started = time.time()
    have = all(shutil.which(name) for name in ("Xvfb", "ffmpeg", "glxinfo")) and importlib.util.find_spec("numpy")
    if not have:
        sh("sudo", "apt-get", "update", "-qq")
        sh("sudo", "apt-get", "install", "-y", "-qq", "--no-install-recommends", "xvfb", "ffmpeg", "libgl1-mesa-dri", "libglx-mesa0", "libegl1",
           "mesa-utils", "python3-numpy", "libxcursor1", "libxinerama1", "libxi6", "libxrandr2", "libxkbcommon0", "fonts-dejavu-core")
    importlib.invalidate_caches()
    if not importlib.util.find_spec("numpy"):
        sh(sys.executable, "-m", "pip", "install", "--quiet", "--break-system-packages", "numpy")
        importlib.invalidate_caches()
    print(f"tools ready after {time.time() - started:.0f} s", flush=True)


def screen(number, wide=1920, high=1080):
    server = subprocess.Popen(["Xvfb", f":{number}", "-screen", "0", f"{wide}x{high}x24", "+extension", "GLX", "-nolisten", "tcp"],
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    return server


def flags_of(take):
    flags = [f"--seed={take['seed']}", f"--seats={take.get('seats', 'cpu,cpu,cpu,cpu')}", f"--mode={take.get('mode', 'last')}"]
    for name in ("rules", "kits", "moves", "aim", "steer"):
        if take.get(name):
            flags.append(f"--{name}={take[name]}")
    if "night" in take:
        flags.append(f"--set=stage_night:{take['night']}")
    if take.get("set"):
        flags.append(f"--set={take['set']}")
    return flags


def pace_of(take, at):
    """How fast time runs in a picture, the same as _pace() in film.gd."""
    steps = take.get("pace") or [[0, 1.0]]
    if at <= steps[0][0]:
        return steps[0][1]
    for (a, x), (b, y) in zip(steps, steps[1:]):
        if at < b:
            return x + (y - x) * (at - a) / (b - a)
    return steps[-1][1]


def sync(take, folder):
    """Moves the start of a take until what it asks for happens on the picture it asks for: [kind, about which tick, picture]. Dry runs only."""
    kind, near, picture = take["sync"]
    log, spec = folder / f"{take['name']}-dry.jsonl", folder / f"{take['name']}-dry.json"
    lead = sum(pace_of(take, i) for i in range(picture + 1))
    tried = []
    for attempt in range(6):
        spec.write_text(json.dumps({**take, "dry": True, "log": str(log)}))
        done = subprocess.run([GODOT, "--headless", "--path", str(GAME), "--script", str(HERE / "film.gd"), "--", *flags_of(take), f"--take={spec}"],
                              capture_output=True, text=True, errors="replace")
        found = [event for event in map(json.loads, log.read_text().splitlines()) if event["kind"] == kind and abs(event["tick"] - near) < 60] if log.exists() else []
        if not found:
            print(f"{take['name']}: no {kind} near tick {near}. {done.stderr[-400:]}", flush=True)
            break
        event = min(found, key=lambda event: abs(event["tick"] - near))
        tried.append((round(take["from"], 3), event["frame"], event["tick"]))
        if event["frame"] == picture:
            break
        take["from"] = event["tick"] - lead + 0.5 * pace_of(take, picture)
    print(f"{take['name']}: {kind} on picture {picture}: {tried}", flush=True)
    for path in (log, spec):
        path.unlink(missing_ok=True)


def film(take, out, display, threads):
    """Films one take. Its spec goes along as a file, and what it said comes back as a log."""
    take = dict(take)
    if take.get("sync"):
        (out / "takes").mkdir(parents=True, exist_ok=True)
        sync(take, out / "takes")
    folder = out / "takes"
    folder.mkdir(parents=True, exist_ok=True)
    take.setdefault("out", str(folder / f"{take['name']}.mkv"))
    take.setdefault("log", str(folder / f"{take['name']}.jsonl"))
    spec = folder / f"{take['name']}.json"
    spec.write_text(json.dumps(take))
    wide, high = take.get("wide", 1920), take.get("high", 1080)
    # Two that make their shader caches in the same place at the same time spoil each other's shaders.
    home = out.parent / "homes" / str(display)
    home.mkdir(parents=True, exist_ok=True)
    env = {**os.environ, "DISPLAY": f":{display}", "LP_NUM_THREADS": str(threads), "LIBGL_ALWAYS_SOFTWARE": "1", "MESA_LOADER_DRIVER_OVERRIDE": "llvmpipe",
           **{name: str(home) for name in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME")}}
    command = [GODOT, "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync", "--path", str(GAME),
               "--resolution", f"{wide}x{high}", "--script", str(HERE / "film.gd"), "--", *flags_of(take), f"--take={spec}"]
    began = time.time()
    for attempt in range(2):
        done = subprocess.run(command, env=env, capture_output=True, text=True, errors="replace")
        said = done.stdout + done.stderr
        if "shader_gles3" not in said:
            break
        print(f"{take['name']}: its shaders failed, so once more", flush=True)
    (folder / f"{take['name']}.txt").write_text(said)
    told = [line for line in said.splitlines() if line.startswith(("TOOK", "GPU")) or "ERROR" in line]
    print(f"{take['name']}: code {done.returncode}, {time.time() - began:.0f} s | " + " | ".join(told[:6]), flush=True)
    return take


def sheet(source, target, every=6, columns=4, rows=4, wide=480, start=0):
    """A sheet of small pictures in a row, each with its number of frames since the start."""
    label = "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='%{n}':x=6:y=6:fontsize=20:fontcolor=white:box=1:boxcolor=black@0.6"
    sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", source, "-vf",
       f"select='gte(n,{start})*not(mod(n-{start},{every}))',scale={wide}:-2,tile={columns}x{rows}:padding=4:color=0x20242c", "-frames:v", "1", "-q:v", "4", target)


def takes(out, listing, only):
    wanted = json.loads(Path(listing).read_text(encoding="utf-8"))
    if "--small" in sys.argv:
        wanted = [{**take, "wide": 960, "high": 540} for take in wanted]
    if "--sparse" in sys.argv:  # Only the pictures that go on the sheets.
        wanted = [{**take, "sparse": take.get("every", 8), "every": 1, "stills": []} for take in wanted]
    if only:
        wanted = [take for take in wanted if take["name"] in only]
    prepare()
    lanes = min(len(wanted), int(os.environ.get("LANES", "2")))
    screens = [screen(90 + lane) for lane in range(lanes)]
    print(sh("glxinfo", "-B", env={**os.environ, "DISPLAY": ":90"}).stdout[:900], flush=True)
    free = list(range(lanes))

    def work(take):
        lane = free.pop()
        try:
            made = film(take, out, 90 + lane, max(1, CORES // lanes))
        finally:
            free.append(lane)
        if made.get("plain"):
            return
        if Path(made["out"]).exists():
            frames = int(sh("ffprobe", "-v", "error", "-count_packets", "-select_streams", "v", "-show_entries", "stream=nb_read_packets", "-of", "csv=p=0",
                            made["out"]).stdout.strip().strip(",") or 0)
            (out / "sheets").mkdir(exist_ok=True)
            every = max(1, take.get("every", max(1, frames // 16)))
            sheet(made["out"], out / "sheets" / f"{take['name']}.jpg", every, take.get("columns", 4), take.get("rows", 4), take.get("cell", 480))
            if not take.get("keep"):
                if os.environ.get("SMALL", "1") == "1":
                    sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", made["out"], "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p",
                       "-preset", "veryfast", out / "takes" / f"{take['name']}.mp4")
                Path(made["out"]).unlink()

    with ThreadPoolExecutor(lanes) as pool:
        list(pool.map(work, wanted))
    for server in screens:
        server.terminate()
    if "--strips" in sys.argv:
        strips(out, [take for take in wanted if not take.get("plain")])
    plain = [take for take in wanted if take.get("plain")]
    if plain:
        album(out, plain)


def strips(out, wanted, many=8, wide=320):
    """Everything on one sheet: a row for every take, with that many pictures spread over it."""
    rows = []
    for take in wanted:
        source, row = out / "takes" / f"{take['name']}.mp4", out.parent / f"row-{take['name']}.png"
        if not source.exists():
            continue
        frames = int(sh("ffprobe", "-v", "error", "-count_packets", "-select_streams", "v", "-show_entries", "stream=nb_read_packets", "-of", "csv=p=0", source).stdout.strip().strip(",") or 1)
        picks = "+".join(f"eq(n,{round(i * (frames - 1) / (many - 1))})" for i in range(many))
        label = f"drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf:text='{take['name']} %{{n}}':x=5:y=5:fontsize=15:fontcolor=white:box=1:boxcolor=black@0.6"
        sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", source, "-vf", f"scale={wide}:-2,{label},select='{picks}',tile={many}x1:padding=3:color=0x20242c", "-fps_mode", "passthrough", "-frames:v", "1", row)
        rows.append(row)
    inputs = [word for row in rows for word in ("-i", row)]
    joined = "".join(f"[{i}:v]" for i in range(len(rows)))
    sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *inputs, "-filter_complex", f"{joined}vstack=inputs={len(rows)}[v]", "-map", "[v]", "-q:v", "5", out / "sheets" / "strips.jpg")


def album(out, wanted, columns=4, wide=480):
    """Puts the first picture of many takes on sheets of 16, each with its name."""
    (out / "sheets").mkdir(exist_ok=True)
    for page in range(0, len(wanted), 16):
        some = wanted[page:page + 16]
        inputs, filters = [], []
        for i, take in enumerate(some):
            inputs += ["-i", out / "takes" / f"{take['name']}.mkv"]
            filters.append(f"[{i}:v]scale={wide}:-2,drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='{take['name']}':x=6:y=6:fontsize=22:"
                           f"fontcolor=white:box=1:boxcolor=black@0.6[v{i}]")
        places = "|".join(f"{i % columns * (wide + 4)}_{i // columns * (wide * 9 // 16 + 4)}" for i in range(len(some)))
        joined = "".join(f"[v{i}]" for i in range(len(some)))
        sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *inputs, "-filter_complex",
           ";".join(filters) + f";{joined}xstack=inputs={len(some)}:layout={places}:fill=0x20242c[v]", "-map", "[v]", "-frames:v", "1", "-q:v", "4",
           out / "sheets" / f"album-{page // 16 + 1}.jpg")
    for take in wanted:
        (out / "takes" / f"{take['name']}.mkv").unlink(missing_ok=True)


def scout(out, first, last, more):
    folder = out / "scout"
    folder.mkdir(parents=True, exist_ok=True)

    def play(seed):
        done = subprocess.run([GODOT, "--headless", "--path", str(GAME), "--script", str(HERE / "scout.gd"), "--", f"--seed={seed}", *more],
                              capture_output=True, text=True, errors="replace")
        lines = [line for line in done.stdout.splitlines() if line.startswith("{")]
        return seed, lines, done.returncode, (done.stdout + done.stderr)[-600:]

    began = time.time()
    with ThreadPoolExecutor(CORES) as pool, open(folder / f"{first}-{last}.jsonl", "w") as file:
        for seed, lines, code, tail in pool.map(play, range(first, last)):
            if code:
                print(seed, "code", code, tail, flush=True)
            file.write(json.dumps({"match": seed, "flags": more}) + "\n")
            file.writelines(line + "\n" for line in lines)
    print(f"{last - first} matches in {time.time() - began:.0f} s", flush=True)


def scan(out, script, first, last):
    """Goes through stages with one of the scripts here, a few at a time on every core, and keeps what it prints."""
    step = 10
    def look(start):
        done = subprocess.run([GODOT, "--headless", "--path", str(GAME), "--script", str(HERE / script), "--", f"--from={start}", f"--to={min(last, start + step)}"],
                              capture_output=True, text=True, errors="replace")
        return done.returncode, [line for line in done.stdout.splitlines() if line.startswith("{")], (done.stdout + done.stderr)[-600:]

    with ThreadPoolExecutor(CORES) as pool, open(out / f"{Path(script).stem}.jsonl", "w") as file:
        for code, lines, tail in pool.map(look, range(first, last, step)):
            if code:
                print("code", code, tail, flush=True)
            file.writelines(line + "\n" for line in lines)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    if sys.argv[2] == "takes":
        names = [word for word in sys.argv[4:] if not word.startswith("--")]
        takes(out, sys.argv[3], set(names[0].split(",")) if names else None)
    elif sys.argv[2] == "scout":
        scout(out, int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:])
    elif sys.argv[2] == "scan":
        scan(out, sys.argv[3], int(sys.argv[4]), int(sys.argv[5]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
