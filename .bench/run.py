"""Runs one job on a GitHub runner: installs Godot, runs the commands in job.json and keeps what they save.

bench.py puts this file and job.json in a throwaway commit. The run always ends green, because GitHub emails the
user about failed ones. out/bench.json says what really happened.
"""
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
import traceback
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parent
OUT = GAME.parent / "out"  # Beside the game: Godot would import pictures saved inside it.
WINDOWS = sys.platform == "win32"
RELEASE = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/"
# The official builds, and the checksums GitHub lists for them.
BUILDS = {
    "linux": ("Godot_v4.8-stable_linux.x86_64", "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893"),
    "arm": ("Godot_v4.8-stable_windows_arm64.exe", "3fa3b3305fc8b419947a8e08a9cba71dd373ad1787434cc4999577090b633af5"),
    "windows": ("Godot_v4.8-stable_win64.exe", "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001"),
}
# Every headless suite. A version that hasn't got one of them goes without it.
SUITES = ("ground terrain outline rockfall charges stones routes turn tilt slopes bindings controls movement arenas powers counterplay "
          "series swords perks crew sound game").split()
TROUBLE = re.compile(r"^\s*(?:SCRIPT |SHADER |USER )?ERROR:|Parse Error", re.MULTILINE)


def install(runner):
    """Downloads the official Godot, checks it and returns the program to run."""
    name, checksum = BUILDS[runner]
    folder = GAME.parent / "godot"
    folder.mkdir(exist_ok=True)
    archive = folder / "godot.zip"
    for left in (2, 1, 0):
        try:
            urllib.request.urlretrieve(RELEASE + name + ".zip", archive)
            break
        except OSError:  # Every network error is a kind of OSError.
            if not left:
                raise
            time.sleep(5)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != checksum:
        raise RuntimeError(f"{name}.zip doesn't match its checksum, so it wasn't unpacked.")
    with zipfile.ZipFile(archive) as file:
        file.extractall(folder)
    program = folder / name.replace(".exe", "_console.exe")  # Windows' other build prints nothing.
    program.chmod(0o755)  # Unpacking a zip loses the "may be run" flag on Linux. 0o means octal.
    return program


def widen():
    """Gives a Windows runner a full HD screen. They start at 1024x768, and Windows shrinks any bigger window to fit."""
    import ctypes
    from ctypes import wintypes

    class Mode(ctypes.Structure):  # Laid out like the C struct DEVMODEW, so Windows can fill it in.
        _fields_ = [("device", wintypes.WCHAR * 32), ("versions", wintypes.WORD * 2), ("size", wintypes.WORD),
                    ("extra", wintypes.WORD), ("fields", wintypes.DWORD), ("place", wintypes.DWORD * 4),
                    ("paper", wintypes.WORD * 5), ("form", wintypes.WCHAR * 32), ("inch", wintypes.WORD),
                    ("bits", wintypes.DWORD), ("width", wintypes.DWORD), ("height", wintypes.DWORD),
                    ("rest", wintypes.DWORD * 10)]

    user32 = ctypes.windll.user32
    modes = []
    while True:
        mode = Mode(size=ctypes.sizeof(Mode))
        if not user32.EnumDisplaySettingsW(None, len(modes), ctypes.byref(mode)):
            break
        modes.append(mode)
    big = [mode for mode in modes if mode.width >= 1920 and mode.height >= 1080 and mode.bits == 32]
    if not big:
        return "no screen big enough: " + ", ".join(sorted({f"{mode.width}x{mode.height}" for mode in modes}))
    chosen = min(big, key=lambda mode: mode.width * mode.height)
    code = user32.ChangeDisplaySettingsW(ctypes.byref(chosen), 0)
    return "ok" if code == 0 else f"{chosen.width}x{chosen.height} refused, code {code}"


def fill(arguments, godot):
    """Swaps in the names a command may use: godot, python and OUT."""
    names = {"godot": str(godot), "python": sys.executable}
    filled = []
    for argument in arguments:
        argument = names.get(argument, argument)
        argument = re.sub(r"^(.*=)?OUT(?=[\\/]|$)", lambda found: (found[1] or "") + str(OUT), argument)
        filled.append(argument if WINDOWS else argument.replace("\\", "/"))
    return filled


def run(title, arguments, stop, log):
    """Runs a command until it ends or the time is up, and returns one line of the report."""
    started = time.monotonic()
    home = GAME.parent / "home" / log  # Its own settings and saves, so suites can't disturb each other.
    home.mkdir(parents=True, exist_ok=True)
    places = {name: str(home) for name in ("APPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME")}
    path = OUT / "log" / f"{log}.txt"
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "wb") as file:
        try:
            # A new session lets killpg() below reach everything the command started.
            process = subprocess.Popen(arguments, cwd=GAME, env={**os.environ, **places}, stdin=subprocess.DEVNULL,
                                       stdout=file, stderr=subprocess.STDOUT, start_new_session=not WINDOWS)
            try:
                code = process.wait(max(1, stop - time.monotonic()))
                result = "ok" if code == 0 else f"exit {code}"
            except subprocess.TimeoutExpired:
                if WINDOWS:
                    subprocess.run(["taskkill", "/T", "/F", "/PID", str(process.pid)], capture_output=True)
                else:
                    os.killpg(process.pid, signal.SIGKILL)
                process.wait()
                result = "out of time"
        except OSError as problem:
            result = f"didn't start: {problem}"
    text = path.read_text(encoding="utf-8", errors="replace")
    line = {"what": title, "result": result, "errors": len(TROUBLE.findall(text)),
            "seconds": round(time.monotonic() - started, 1), "log": f"log/{log}.txt"}
    print(f"::group::{title}: {result}, {line['seconds']} s\n{text}\n::endgroup::", flush=True)
    return line


def keep_uids():
    """Godot writes a .uid file for each new script and shader. Those belong in the repository, so they go back too."""
    listed = subprocess.run(["git", "ls-files", "--others", "--", "*.uid"], cwd=GAME, capture_output=True, text=True)
    for name in listed.stdout.splitlines():
        (OUT / "uid" / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(GAME / name, OUT / "uid" / name)


def work(job, report):
    stop = time.monotonic() + job["minutes"] * 60
    started = time.monotonic()
    godot = install(job["on"])
    os.environ["GODOT"] = str(godot)  # tools/quiet.py looks here.
    report.append({"what": "install Godot", "result": "ok", "errors": 0, "seconds": round(time.monotonic() - started, 1)})
    if WINDOWS:
        report.append({"what": "widen the screen", "result": widen(), "errors": 0, "seconds": 0})
    for name, commit in job["revs"].items():
        subprocess.run(["git", "tag", "--force", name, commit], cwd=GAME, check=True)
    report.append(run("import", [str(godot), "--headless", "--path", ".", "--import"], stop, "import"))
    keep_uids()
    for number, arguments in enumerate(job["commands"], 1):
        name, _, some = arguments[0].partition(":")
        if name == "suites":
            suites = some.split(",") if some else [suite for suite in SUITES if (GAME / "tests" / f"{suite}.gd").exists()]
            with ThreadPoolExecutor(4) as pool:  # Four threads, each waiting for one Godot.
                report.extend(pool.map(lambda suite: run(suite, [
                    str(godot), "--headless", "--path", ".", "--script", f"tests/{suite}.gd"], stop, suite), suites))
        else:
            report.append(run(" ".join(arguments), fill(arguments, godot), stop, f"{number:02}"))


def main():
    OUT.mkdir(exist_ok=True)
    report, crash = [], ""
    try:
        work(json.loads((HERE / "job.json").read_text(encoding="utf-8")), report)
    except Exception:
        crash = traceback.format_exc()
        print(crash, flush=True)
    (OUT / "bench.json").write_text(json.dumps({"report": report, "crash": crash}, indent=1), encoding="utf-8")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        rows = "".join(f"| {line['what'].replace('|', '/')} | {line['result']} | {line['errors']} | {line['seconds']} |\n" for line in report)
        with open(summary, "a", encoding="utf-8") as file:
            file.write(f"| Command | Result | Errors | Seconds |\n|---|---|---|---|\n{rows}\n{crash}\n")


if __name__ == "__main__":
    main()
