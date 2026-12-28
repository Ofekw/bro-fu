"""Puts the film together on GitHub's Linux computers: films every take the cut needs, joins them, adds the soundtrack and checks the result.

    python assemble.py OUT CUT.json [--song=anthem,hero] [--small]

CUT.json is what cut.py writes: the takes, the shots in order with how one goes over into the next, and the sound. A shot runs over its
own end for as long as the change to the next one takes. --song makes the film once for each of them. --small makes half-size pictures
for a quick look.
"""
import json
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import render

render.prepare()  # numpy comes with the rest of the tools.
import numpy as np  # noqa: E402

import cues  # noqa: E402

HERE = Path(__file__).resolve().parent
FPS = 60
CREW = {"P1": (77, 250, 156), "P2": (255, 44, 98), "P3": (47, 162, 255), "P4": (255, 204, 24), "HOT": (255, 92, 240)}


class Reel:
    """The pictures of one take, one after the other, as numbers. Asking for one further on skips those in between."""

    def __init__(self, path, wide, high, start):
        self.size = wide * high * 3
        self.shape = (high, wide, 3)
        self.at = start - 1
        self.last = None
        self.pipe = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "fatal", "-ss", f"{start / FPS:.6f}", "-i", str(path), "-f", "rawvideo",
                                      "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE, bufsize=self.size * 2)
        self.short = 0  # How many pictures were asked for that don't exist.

    def frame(self, number):
        while self.at < number:
            data = self.pipe.stdout.read(self.size)
            if len(data) < self.size:
                self.short += 1
                break  # It's over, so the last picture stays.
            self.last = np.frombuffer(data, np.uint8).reshape(self.shape)
            self.at += 1
        return self.last

    def close(self):
        self.pipe.stdout.close()
        self.pipe.terminate()


class Blade:
    """A cut right through the picture: a line, and how far every pixel is from it and along it."""

    def __init__(self, wide, high, angle, x=0.5, y=0.5):
        turn = np.deg2rad(angle)
        self.way = np.array([np.cos(turn), np.sin(turn)], np.float32)
        self.off = np.array([self.way[1], -self.way[0]], np.float32)  # Up from the line.
        across, down = np.meshgrid(np.arange(wide, dtype=np.float32) - x * wide, np.arange(high, dtype=np.float32) - y * high)
        self.far = across * self.off[0] + down * self.off[1]
        self.along = across * self.way[0] + down * self.way[1]
        self.long = float(np.hypot(wide, high)) * 0.6
        self.unit = high / 1080.0

    def streak(self, picture, share, fade, tint):
        """The light of the blade: it runs along the line and burns out."""
        if fade <= 0.0:
            return picture
        head = -self.long + 2.0 * self.long * share
        lit = np.clip((head - self.along) / (60.0 * self.unit), 0.0, 1.0)
        near = np.abs(self.far) / self.unit
        thin = 1.0 - np.clip(np.abs(self.along) / self.long, 0.0, 1.0) ** 2
        core = np.clip(1.6 - near / (3.6 * fade * thin + 0.4), 0.0, 1.0) * lit
        glow = np.exp(-near / (26.0 * fade * thin + 2.0)) * lit * fade * 0.9
        light = picture.astype(np.float32)
        light += (np.array(tint, np.float32) * glow[..., None]) * (1.0 - light / 300.0)
        light += (255.0 - light) * core[..., None]
        return np.clip(light, 0, 255).astype(np.uint8)

    def part(self, old, new, share, tint, reach=0.78, slide=0.35):
        """The old picture in two halves, that far on their way out, over the new one."""
        high, wide = old.shape[:2]
        out = new.astype(np.float32)
        for side in (1.0, -1.0):
            shift = (self.off * side * reach + self.way * side * slide) * share * high
            dx, dy = int(round(shift[0])), int(round(shift[1]))
            moved = np.zeros_like(old)
            y0, y1, x0, x1 = max(0, dy), min(high, high + dy), max(0, dx), min(wide, wide + dx)
            if y1 <= y0 or x1 <= x0:
                continue
            moved[y0:y1, x0:x1] = old[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
            inside = np.zeros((high, wide), bool)
            inside[y0:y1, x0:x1] = True
            # How far into this half every pixel is.
            deep = (self.far - (shift[0] * self.off[0] + shift[1] * self.off[1])) * side
            shade = np.exp(np.minimum(deep, 0.0) / (46.0 * self.unit)) * 0.55
            out *= (1.0 - shade * (deep < 0.0))[..., None]
            edge = np.clip(deep + 0.5, 0.0, 1.0) * inside
            out += (moved - out) * edge[..., None]
            hot = np.exp(-np.maximum(deep, 0.0) / (7.0 * self.unit)) * (deep > -1.0) * inside * (1.0 - share) ** 0.6
            out += (np.array(tint, np.float32) * 0.5 + 127.0 - out * 0.5) * hot[..., None]
        return np.clip(out, 0, 255).astype(np.uint8)


def zoomed(picture, scale, wide, high, x=0.5, y=0.5):
    """The middle of a picture, a little larger. Good enough for the few frames it's there."""
    if scale <= 1.001:
        return picture
    columns = np.clip(((np.arange(wide) + 0.5 - x * wide) / scale + x * wide), 0, wide - 1).astype(np.int32)
    rows = np.clip(((np.arange(high) + 0.5 - y * high) / scale + y * high), 0, high - 1).astype(np.int32)
    return picture[rows[:, None], columns[None, :]]


def film_all(cut, out, lanes):
    """Every take the cut needs, two at a time."""
    needed = {shot["take"] for shot in cut["shots"]}
    takes = [take for take in cut["takes"] if take["name"] in needed]
    screens = [render.screen(90 + lane, cut["wide"], cut["high"]) for lane in range(lanes)]
    free, made = list(range(lanes)), {}

    def work(take):
        lane = free.pop()
        try:
            made[take["name"]] = render.film({**take, "wide": cut["wide"], "high": cut["high"]}, out, 90 + lane, max(1, render.CORES // lanes))
        finally:
            free.append(lane)

    with ThreadPoolExecutor(lanes) as pool:
        list(pool.map(work, takes))
    for server in screens:
        server.terminate()
    return made


def on_events(shot, log):
    """Where the picture jumps: at given pictures, or wherever something happens in the match."""
    made = []
    for hit in shot.get("hits", []):
        if "on" not in hit:
            made.append(hit)
            continue
        for event in log:
            at = round((event["frame"] - shot.get("skip", 0)) / shot.get("speed", 1.0))
            if event["kind"] == hit["on"] and 0 <= at < shot["frames"]:
                made.append({**hit, "f": at})
    return made


def join(cut, made, target):
    """Joins the shots, picture by picture."""
    wide, high = cut["wide"], cut["high"]
    encoder = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{wide}x{high}", "-r", str(FPS), "-i", "-",
                                "-c:v", "libx264rgb", "-qp", "0", "-preset", "ultrafast", str(target)], stdin=subprocess.PIPE)
    shots, total = cut["shots"], 0
    reels = {}
    for number, shot in enumerate(shots):
        log = [json.loads(line) for line in Path(made[shot["take"]]["log"]).read_text().splitlines()]
        hits = on_events(shot, log)
        reels[number] = Reel(made[shot["take"]]["out"], wide, high, shot.get("skip", 0))
        change = shot.get("change")  # How this one comes in.
        blade = Blade(wide, high, change.get("angle", -14), change.get("x", 0.5), change.get("y", 0.5)) if change and change["kind"] == "blade" else None
        after = shots[number + 1] if number + 1 < len(shots) else None
        coming = after.get("change") if after else None
        cutter = Blade(wide, high, coming.get("angle", -14), coming.get("x", 0.5), coming.get("y", 0.5)) if coming and coming["kind"] == "blade" else None
        ends = shot.get("ends")  # How the film itself comes to its end.
        last = Blade(wide, high, ends["angle"], ends.get("x", 0.5), ends.get("y", 0.5)) if ends else None
        for i in range(shot["frames"]):
            picture = reels[number].frame(shot.get("skip", 0) + round(i * shot.get("speed", 1.0)))
            for hit in hits:  # A blow makes the picture jump towards us, and maybe flash.
                since = i - hit["f"]
                if 0 <= since < 10:
                    picture = zoomed(picture, 1.0 + hit.get("zoom", 0.05) * (1.0 - since / 10.0) ** 2, wide, high, hit.get("x", 0.5), hit.get("y", 0.5))
                if hit.get("flash") and 0 <= since < 3:
                    much = hit["flash"] * [1.0, 0.45, 0.15][since]
                    picture = (picture + (255.0 - picture) * much).astype(np.uint8)
            if blade and i < change.get("frames", 12):
                share = ((i + 1) / change.get("frames", 12)) ** change.get("ease", 1.9)
                before = shots[number - 1]
                old = reels[number - 1].frame(before.get("skip", 0) + round((before["frames"] + i) * before.get("speed", 1.0)))
                picture = blade.part(old, picture, share, CREW[change.get("tint", "P1")])
                picture = blade.streak(picture, 1.0, max(0.0, 1.0 - (i + 1) / 5.0), CREW[change.get("tint", "P1")])
            left = shot["frames"] - i
            if cutter and left <= 3:
                picture = cutter.streak(picture, (4 - left) / 3.0, 1.0, CREW[coming.get("tint", "P1")])
            if last and i >= ends["f"] - 3:
                past = i - ends["f"]
                if past < 0:
                    picture = last.streak(picture, (past + 4) / 3.0, 1.0, CREW[ends["tint"]])
                elif past < ends["frames"]:
                    picture = last.part(picture, np.zeros_like(picture), ((past + 1) / ends["frames"]) ** ends["ease"], CREW[ends["tint"]])
                    picture = last.streak(picture, 1.0, max(0.0, 1.0 - (past + 1) / 5.0), CREW[ends["tint"]])
                else:
                    picture = np.zeros_like(picture)
            encoder.stdin.write(np.ascontiguousarray(picture).tobytes())
            total += 1
        if number - 1 in reels:
            old = reels.pop(number - 1)
            if old.short:
                print(f"{shots[number - 1]['take']} is {old.short} pictures short", flush=True)
            old.close()
    for reel in reels.values():
        reel.close()
    encoder.stdin.close()
    encoder.wait()
    return total


def main():
    words = [word for word in sys.argv[1:] if not word.startswith("--")]
    flags = dict((word[2:].split("=") + ["1"])[:2] for word in sys.argv[1:] if word.startswith("--"))
    out, cut = Path(words[0]), json.loads(Path(words[1]).read_text(encoding="utf-8"))
    out.mkdir(parents=True, exist_ok=True)
    cut["wide"], cut["high"] = (960, 540) if "small" in flags else (1920, 1080)
    began = time.time()
    made = film_all(cut, out, int(os.environ.get("LANES", "2")))
    print(f"filmed after {time.time() - began:.0f} s", flush=True)
    plain = out.parent / "plain.mkv"
    total = join(cut, made, plain)
    wanted = sum(shot["frames"] for shot in cut["shots"])
    print(f"joined {total} of {wanted} pictures after {time.time() - began:.0f} s", flush=True)
    logs = {}
    for name, take in made.items():
        Path(take["out"]).unlink(missing_ok=True)
        logs[name] = [json.loads(line) for line in Path(take["log"]).read_text().splitlines()]
    cut["sound"] = cues.gather(cut, logs)
    (out / "sound.json").write_text(json.dumps(cut["sound"], indent=1))
    finish(cut, out, plain, flags)
    print(f"done after {time.time() - began:.0f} s", flush=True)


def finish(cut, out, plain, flags):
    """Sound, the film itself, and pictures for whoever can't play it."""
    songs = flags.get("song", "anthem").split(",")
    poster, still = round(cut["poster"] * FPS), out.parent / "poster.png"
    render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", plain, "-vf", f"select='eq(n,{poster})'", "-frames:v", "1", still)
    render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", still, "-q:v", "2", out / "brag.jpg")
    sound = out.parent / "sound.json"
    sound.write_text(json.dumps(cut["sound"]))
    import sound as studio
    studio.main(out, str(sound), songs)
    for song in songs:
        wav = out / "sound" / f"{song}.wav"
        film = out / ("brag.mp4" if song == songs[0] else f"brag-{song}.mp4")
        listen = ["-i", str(wav)] if wav.exists() else []
        voice = ["-map", "2:a", "-c:a", "aac", "-b:a", "320k", "-ar", "48000"] if listen else []
        render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", plain, "-i", still, *listen, "-filter_complex",
                  "[0:v][1:v]overlay=enable='eq(n,0)':format=gbrp,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[v]", "-map", "[v]", *voice,
                  "-c:v", "libx264", "-preset", "slow", "-crf", cut.get("crf", "19"), "-maxrate", "14M", "-bufsize", "28M", "-profile:v", "high", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                  "-color_range", "tv", "-movflags", "+faststart", film)
        told = render.sh("ffprobe", "-v", "error", "-count_packets", "-show_entries", "stream=codec_name,width,height,r_frame_rate,nb_read_packets,duration", "-of", "compact", film).stdout
        print(film.name, film.stat().st_size, "bytes", told.replace("\n", " | "), flush=True)
        if wav.exists():
            wav.unlink()
    sheets(out / "brag.mp4", out / "sheets", cut)


def sheets(film, folder, cut):
    """Every so many pictures on sheets, each with its time in seconds, for judges who can't play it."""
    folder.mkdir(exist_ok=True)
    every = cut.get("every", 10)
    label = "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf:text='%{pts\\:hms}':x=8:y=h-32:fontsize=22:fontcolor=white:box=1:boxcolor=black@0.65"
    render.sh("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", film, "-vf",
              f"{label},select='not(mod(n,{every}))',scale=480:-2,tile=4x6:padding=4:color=0x20242c", "-fps_mode", "passthrough", "-q:v", "6", folder / "film-%02d.jpg")


if __name__ == "__main__":
    main()
