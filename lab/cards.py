"""Pictures with captions and sound, as one part of a film: whoever is speaking is lit up, the others stay in the dark.

    python lab/cards.py OUT.mkv lab/cards.json AUDIO_FOLDER      (without ffmpeg it only writes OUT.wav and OUT-N.png)

cards.json: {"picture", "who": {"name": [left, right, "title"]}, "turns": [[who or null, "caption", ["clip", ...] or null, seconds of quiet after it], ...]}
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
import soundfile
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RATE = 48000


def font(size):
    for name in ("arialbd.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size)


def lit(picture, left, right):
    """The picture with everybody outside left to right in the dark."""
    dark = Image.eval(picture, lambda v: int(v * 0.24))
    mask = Image.new("L", picture.size, 0)
    ImageDraw.Draw(mask).rectangle([left, 0, right, picture.height], fill=255)
    return Image.composite(picture, dark, mask.filter(ImageFilter.GaussianBlur(26)))


def write(image, title, caption, note=""):
    image = image.copy()
    draw = ImageDraw.Draw(image)
    if title:
        wide = draw.textlength(title, font=font(44))
        draw.rounded_rectangle([640 - wide / 2 - 22, 22, 640 + wide / 2 + 22, 86], 14, fill=(24, 10, 44))
        draw.text((640, 54), title, font=font(44), fill=(255, 255, 255), anchor="mm")
    if caption:
        lines = caption.split("\n")
        draw.rectangle([0, 720 - 34 - 48 * len(lines), 1280, 720], fill=(24, 10, 44))
        for i, line in enumerate(lines):
            draw.text((640, 720 - 17 - 48 * (len(lines) - i) + 24), line, font=font(38 if i == 0 else 30), fill=(255, 224, 120) if i == 0 else (235, 230, 245), anchor="mm")
    return image


def build(plan, clips):
    """Every picture with how long it stays, and the sound that goes with them all."""
    picture = Image.open(Path(__file__).parent / plan["picture"]).convert("RGB")
    shots, sound, at = [], np.zeros(RATE * 240, np.float32), 0.0
    for who, caption, names, after in plan["turns"]:
        left, right, title = plan["who"][who] if who else (0, 1280, "")
        base = lit(picture, left, right) if who else picture
        long = 0.0
        for name in names or []:
            data, rate = soundfile.read(Path(clips) / f"{name}.wav", dtype="float32", always_2d=True)
            assert rate == RATE, name
            data = data.mean(axis=1) * 10 ** (plan.get("db", -4) / 20)
            start = round((at + 0.25 + long) * RATE)
            sound[start:start + len(data)] += data
            long += len(data) / RATE + 0.3
        seconds = round((0.25 + long + after) * 30) / 30
        shots.append((write(base, title, caption), seconds))
        at += seconds
    return shots, sound[:round(at * RATE)], at


def film(out, plan, clips, ffmpeg=None):
    out = Path(out)
    shots, sound, long = build(plan, clips)
    soundfile.write(out.with_suffix(".wav"), sound, RATE)
    listing = ["ffconcat version 1.0"]
    for i, (image, seconds) in enumerate(shots):
        image.save(out.with_name(f"{out.stem}-{i}.png"))
        listing += [f"file {out.stem}-{i}.png", f"duration {seconds:.4f}"]
    listing.append(f"file {out.stem}-{len(shots) - 1}.png")
    out.with_suffix(".txt").write_text("\n".join(listing), encoding="utf-8")
    if ffmpeg:
        subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(out.with_suffix(".txt")), "-i", str(out.with_suffix(".wav")),
                        "-vf", "fps=30,format=yuv420p", "-t", f"{long:.3f}", "-c:v", "mjpeg", "-q:v", "2", "-c:a", "pcm_s16le", str(out)], check=True)
    return long


if __name__ == "__main__":
    print(f"{film(sys.argv[1], json.loads(Path(sys.argv[2]).read_text(encoding='utf-8')), sys.argv[3]):.1f} s")