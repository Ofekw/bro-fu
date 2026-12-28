"""Goes closer in a finished film without filming it again: python reframe.py OLD.mp4 NEW.mp4

In two scenes everybody is too small to follow. There the pictures are cropped and enlarged, up to one and a half times, and the crop goes
along with the fight. All others stay as they are, apart from being compressed a second time, and the sound is copied byte for byte.
Edge decodes and encodes, because the only ffmpeg on this computer can't. Takes the lock that keeps everybody else's browser quiet.
"""
import base64
import json
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from rehearse import Lock
from takes import f

TOOLS = Path(__file__).resolve().parents[3] / "tools"
BITS = 40_000_000  # It uses about half of that.
CUTS = [0, 1] + [f(beat) for beat in (3, 11, 21, 25, 29, 33, 45, 49)]  # Picture 0 is the poster.
# [picture, how much closer, the middle of what shows then], the way it reads off a sheet whose pictures are 400 x 225.
FIGHT = [[149, 1.0], [172, 1.5, 180, 112], [180, 1.5, 188, 100], [190, 1.5, 186, 100], [200, 1.5, 182, 84], [210, 1.5, 184, 106], [220, 1.48, 182, 94],
         [230, 1.42, 176, 80], [240, 1.38, 168, 122], [250, 1.38, 188, 138], [264, 1.0]]
ROLL = [[f(45), 1.5, 198, 106], [1300, 1.5, 190, 110], [1310, 1.5, 205, 110], [1320, 1.5, 213, 116], [1340, 1.5, 215, 112], [1350, 1.5, 216, 106],
        [1360, 1.5, 222, 102], [1378, 1.5, 216, 106], [1394, 1.0]]
PROBES = [40, 420, 650, 760, 1000, 1200, 1480, 1700]  # Pictures nobody has touched: what has the second time cost them?

PAGE = r"""<!doctype html><title>film</title><script>
const INFO = __INFO__, W = 1920, H = 1080;
const nap = ms => new Promise(done => setTimeout(done, ms));
const lanczos = x => { x = Math.abs(x) * Math.PI; return x < 1e-6 ? 1 : x >= 3 * Math.PI ? 0 : 3 * Math.sin(x) * Math.sin(x / 3) / (x * x); };
// Which six points of the old picture every new one is made of, along one side of it.
function taps(size, unit, off, corner, close) {
  const at = new Int32Array(size * 6), share = new Float32Array(size * 6);
  for (let j = 0; j < size; j++) {
    const s = (corner + (j * unit + off) / close - off) / unit, a = Math.floor(s) - 2;
    let sum = 0;
    for (let k = 0; k < 6; k++) sum += share[j * 6 + k] = lanczos(s - a - k);
    for (let k = 0; k < 6; k++) { share[j * 6 + k] /= sum; at[j * 6 + k] = Math.min(size - 1, Math.max(0, a + k)); }
  }
  return { at, share };
}
// One plane made bigger: first along the rows that are needed, then down.
function enlarge(from, start, stride, w, h, across, down, out, to) {
  const a = across.at, s = across.share, b = down.at, v = down.share, lo = b[0], rows = b[h * 6 - 1] - lo + 1, half = new Float32Array(rows * w);
  for (let r = 0, q = 0; r < rows; r++) {
    const p = start + (lo + r) * stride;
    for (let j = 0, t = 0; j < w; j++, t += 6, q++)
      half[q] = from[p + a[t]] * s[t] + from[p + a[t + 1]] * s[t + 1] + from[p + a[t + 2]] * s[t + 2] + from[p + a[t + 3]] * s[t + 3] + from[p + a[t + 4]] * s[t + 4] + from[p + a[t + 5]] * s[t + 5];
  }
  for (let j = 0, t = 0, q = to; j < h; j++, t += 6) {
    const [r0, r1, r2, r3, r4, r5] = [0, 1, 2, 3, 4, 5].map(k => (b[t + k] - lo) * w), v0 = v[t], v1 = v[t + 1], v2 = v[t + 2], v3 = v[t + 3], v4 = v[t + 4], v5 = v[t + 5];
    for (let i = 0; i < w; i++, q++) out[q] = half[r0 + i] * v0 + half[r1 + i] * v1 + half[r2 + i] * v2 + half[r3 + i] * v3 + half[r4 + i] * v4 + half[r5 + i] * v5;
  }
}
async function read(frame) { const data = new Uint8Array(frame.allocationSize()); return { data, lay: await frame.copyTo(data) }; }
async function bright(frame) {
  const { data, lay: [y] } = await read(frame), made = new Uint8Array(W * H);
  for (let r = 0; r < H; r++) made.set(data.subarray(y.offset + r * y.stride, y.offset + r * y.stride + W), r * W);
  return made;
}
const apart = (a, b) => { let sum = 0; for (let i = 0; i < a.length; i++) sum += (a[i] - b[i]) ** 2; return sum / a.length; };
async function closer(frame, [close, left, top], timestamp) {
  const { data, lay } = await read(frame), out = new Uint8ClampedArray(W * H * 1.5), x = left * W, y = top * H;
  enlarge(data, lay[0].offset, lay[0].stride, W, H, taps(W, 1, 0.5, x, close), taps(H, 1, 0.5, y, close), out, 0);
  const across = taps(W / 2, 2, 0.5, x, close), down = taps(H / 2, 2, 1, y, close);
  for (const n of [0, 1]) {
    let from = data, { offset, stride } = lay[Math.min(n + 1, lay.length - 1)];
    if (frame.format === "NV12") {
      from = new Uint8Array(W * H / 4);
      for (let r = 0, q = 0; r < H / 2; r++) for (let i = 0; i < W / 2; i++) from[q++] = data[offset + r * stride + 2 * i + n];
      offset = 0; stride = W / 2;
    }
    enlarge(from, offset, stride, W / 2, H / 2, across, down, out, W * H * (1 + n / 4));
  }
  return new VideoFrame(out, { format: "I420", codedWidth: W, codedHeight: H, timestamp, duration: 16667, colorSpace: frame.colorSpace.toJSON() });
}
// Every picture of a stream, one after another and in the order they show.
async function play(setup, piece, each) {
  const asks = { ...setup, codedWidth: W, codedHeight: H, hardwareAcceleration: "prefer-software" }, ready = [];
  if (!(await VideoDecoder.isConfigSupported(asks)).supported) asks.hardwareAcceleration = "no-preference";
  let bad = null, fed = 0, seen = 0;
  const decoder = new VideoDecoder({ output: frame => ready.push(frame), error: error => bad = error });
  decoder.configure(asks);
  while (seen < INFO.count) {
    if (bad) throw bad;
    while (fed < INFO.count && decoder.decodeQueueSize < 8 && ready.length < 6) {
      decoder.decode(new EncodedVideoChunk(piece(fed++)));
      if (fed === INFO.count) decoder.flush().catch(error => bad = error);
    }
    if (!ready.length) { await nap(1); continue; }
    const frame = ready.shift();
    await each(frame, seen++);
    frame.close();
  }
  decoder.close();
}
window.work = async () => {
  const all = new Uint8Array(await (await fetch("/video.webm")).arrayBuffer());
  let setup = null;
  for (const codec of ["avc1.64002a", "avc1.4d002a", "avc1.42002a"]) for (const hardwareAcceleration of ["prefer-hardware", "prefer-software", "no-preference"]) for (const bitrateMode of ["variable", "constant"]) {
    const asks = { codec, width: W, height: H, bitrate: INFO.bits, bitrateMode, framerate: 60, latencyMode: "quality", hardwareAcceleration, avc: { format: "avc" } };
    if (!setup && (await VideoEncoder.isConfigSupported(asks).catch(() => ({}))).supported) setup = asks;
  }
  if (!setup) throw new Error("This browser can't encode H.264.");
  const made = [], kept = {}, jumps = [], psnr = {};
  let bad = null, out = null, before = null, last = 0, place = 0, colour = null;
  const encoder = new VideoEncoder({ error: error => bad = error, output: (chunk, more) => {
    out = more?.decoderConfig ?? out;
    const b = new Uint8Array(chunk.byteLength); chunk.copyTo(b); made.push({ b, key: chunk.type === "key", at: chunk.timestamp });
  } });
  encoder.configure(setup);
  await play({ codec: INFO.codec, description: Uint8Array.from(atob(INFO.avcc), c => c.charCodeAt(0)) },
    i => ({ type: INFO.keys[i] ? "key" : "delta", timestamp: INFO.stamps[i], data: all.subarray(place, place += INFO.sizes[i]) }), async (frame, n) => {
      while (encoder.encodeQueueSize > 4 && !bad) await nap(1);
      if (bad) throw bad;
      colour ??= [frame.format, frame.colorSpace.matrix, frame.colorSpace.fullRange];
      if (INFO.probes.includes(n)) kept[n] = await bright(frame);
      if (Math.abs(n - INFO.turn) < 4) { const now = await bright(frame); if (before) jumps.push([apart(before, now), n]); before = now; }
      const timestamp = Math.round(n * 1e6 / 60), view = INFO.views[n], keyFrame = INFO.cuts.includes(n) || n - last >= 240;
      const picture = view ? await closer(frame, view, timestamp) : new VideoFrame(frame, { timestamp, duration: 16667 });
      if (keyFrame) last = n;
      encoder.encode(picture, { keyFrame });
      picture.close();
    });
  await encoder.flush();
  if (bad || made.length !== INFO.count) throw bad ?? new Error(made.length + " pictures came out");
  await play({ codec: out.codec, description: out.description }, i => ({ type: made[i].key ? "key" : "delta", timestamp: made[i].at, data: made[i].b }), async (frame, n) => {
    if (kept[n]) psnr[n] = +(10 * Math.log10(255 ** 2 / apart(kept[n], await bright(frame)))).toFixed(1);
  });
  const d = out.description, avcc = ArrayBuffer.isView(d) ? new Uint8Array(d.buffer, d.byteOffset, d.byteLength) : new Uint8Array(d);
  const film = new Uint8Array(made.reduce((sum, one) => sum + one.b.length, 0));
  let at = 0;
  for (const one of made) { film.set(one.b, at); at += one.b.length; }
  window.piece = (from, to) => new Promise(done => { const r = new FileReader(); r.onload = () => done(r.result.split(",")[1]); r.readAsDataURL(new Blob([film.subarray(from, to)])); });
  return { total: film.length, sizes: made.map(one => one.b.length), keys: made.map(one => one.key), stamps: made.map(one => one.at), avcc: btoa(String.fromCharCode(...avcc)),
    setup: [setup.codec, setup.hardwareAcceleration, setup.bitrateMode], colour, psnr, turn: jumps.sort((a, b) => b[0] - a[0])[0][1] };
};
</script>"""

STEPS = r"""
import { appendFileSync, writeFileSync } from "node:fs";
const OUT = process.env.OUT;
export default async page => {
  await page.eval("(work().then(told => window.told = told, error => window.told = { error: String(error?.stack ?? error) }), 1)");
  let told = null;
  while (!(told = await page.eval("window.told ?? null"))) await new Promise(done => setTimeout(done, 1000));
  writeFileSync(OUT, "");
  for (let at = 0; at < (told.total ?? 0); at += 2 ** 21) appendFileSync(OUT, Buffer.from(await page.eval(`piece(${at}, ${at + 2 ** 21})`), "base64"));
  writeFileSync(OUT + ".json", JSON.stringify(told));
};
"""

SOUND = r"""
export default async page => console.log("SOUND " + await page.eval(`(async () => {
  const [a, b] = await Promise.all([0, 1].map(async n => new OfflineAudioContext(2, 48000, 48000).decodeAudioData(await (await fetch("/film" + n + ".webm")).arrayBuffer())));
  let apart = 0, sum = 0;
  for (let c = 0; c < a.numberOfChannels; c++) { const x = a.getChannelData(c), y = b.getChannelData(c); for (let i = 0; i < x.length; i++) { apart = Math.max(apart, Math.abs(x[i] - y[i])); sum += y[i] * y[i]; } }
  return JSON.stringify({ seconds: +b.duration.toFixed(2), channels: b.numberOfChannels, apart, rms: +(10 * Math.log10(sum / b.length / b.numberOfChannels)).toFixed(1) });
})()`));
"""


def curve(keys, at):
    """A smooth line through [picture, value] pairs that never goes further than they do."""
    xs, ys = zip(*keys)
    rise = [(b - a) / (q - p) for p, q, a, b in zip(xs, xs[1:], ys, ys[1:])]
    lean = [0.0] + [2 * a * b / (a + b) if a * b > 0 else 0.0 for a, b in zip(rise, rise[1:])] + [0.0]
    i = max(n for n in range(len(xs) - 1) if xs[n] <= at)
    wide, t = xs[i + 1] - xs[i], (at - xs[i]) / (xs[i + 1] - xs[i])
    return (1 + 2 * t) * (1 - t) ** 2 * ys[i] + t * (1 - t) ** 2 * wide * lean[i] + t * t * (3 - 2 * t) * ys[i + 1] + t * t * (t - 1) * wide * lean[i + 1]


def views():
    """For every picture that isn't whole: how much closer, and where its upper left corner is, from 0 to 1."""
    made = {}
    for keys in (FIGHT, ROLL):
        # The point it goes into, not the middle of the crop: that way it never leaves the picture.
        spots = [[at, close, *(min(1.0, max(0.0, (m / size - 0.5 / close) / (1 - 1 / close))) for m, size in zip(middle, (400, 225)))] for at, close, *middle in keys]
        for end, beside in ((0, 1), (-1, -2)):
            spots[end] = spots[end][:2] + (spots[end][2:] or spots[beside][2:])
        for at in range(keys[0][0], keys[-1][0] + 1):
            close, x, y = (curve([(spot[0], spot[i]) for spot in spots], at) for i in (1, 2, 3))
            if close > 1.0005:
                made[at] = [close, x * (1 - 1 / close), y * (1 - 1 / close)]
    return made


# --- The file: boxes in boxes ---------------------------------------------------------------------------------------------------------

NEST = {b"moov", b"trak", b"mdia", b"minf", b"stbl", b"edts"}


def tree(data):
    found, at = [], 0
    while at < len(data):
        size, kind = struct.unpack_from(">I4s", data, at)
        head = 8
        if size == 1:
            size, head = struct.unpack_from(">Q", data, at + 8)[0], 16
        body = data[at + head:at + size if size else len(data)]
        found.append([kind, tree(body) if kind in NEST else body])
        at += size or len(data)
    return found


def pack(nodes):
    bodies = [(kind, pack(body) if isinstance(body, list) else body) for kind, body in nodes]
    return b"".join(struct.pack(">I4s", len(body) + 8, kind) + body for kind, body in bodies)


def get(nodes, *path):
    for kind in path:
        nodes = next(body for name, body in nodes if name == kind)
    return nodes


def table(body, shape):
    return [struct.unpack_from(">" + shape, body, 8 + i * struct.calcsize(">" + shape)) for i in range(struct.unpack_from(">I", body, 4)[0])]


def full(rows, shape, head=bytes(4)):
    return head + struct.pack(">I", len(rows)) + b"".join(struct.pack(">" + shape, *row) for row in rows)


def tables(movie):
    """The tables of the pictures and of the sound, and the track that the pictures are in."""
    tracks = {get(body, b"mdia", b"hdlr")[8:12]: body for kind, body in get(movie, b"moov") if kind == b"trak"}
    return *(get(tracks[kind], b"mdia", b"minf", b"stbl") for kind in (b"vide", b"soun")), tracks[b"vide"]


def pieces(raw, stbl):
    """What's in a track, one piece after the other."""
    names, found, at = dict(stbl), [], 0
    same, count = struct.unpack_from(">II", names[b"stsz"], 4)
    sizes = [same] * count if same else struct.unpack_from(f">{count}I", names[b"stsz"], 12)
    runs = table(names[b"stsc"], "III")
    for chunk, (offset,) in enumerate(table(names[b"stco"], "I") if b"stco" in names else table(names[b"co64"], "Q"), 1):
        per = next(row[1] for row in reversed(runs) if row[0] <= chunk)
        for size in sizes[at:at + per]:
            found.append(raw[offset:offset + size])
            offset += size
        at += per
    return found


def runs_of(counts):
    rows = []
    for chunk, count in enumerate(counts, 1):
        if not rows or rows[-1][1] != count:
            rows.append((chunk, count, 1))
    return rows


def mux(movie, pictures, beats, told, out):
    """The old file with other pictures in it."""
    video, sound, track = tables(movie)
    names, n = dict(video), len(pictures)
    delta = table(names[b"stts"], "II")[0][1]
    late = [round(at * 60 / 1e6) - i for i, at in enumerate(told["stamps"])]
    shift = -min(late)
    kids = [[kind, base64.b64decode(told["avcc"]) if kind == b"avcC" else body] for kind, body in tree(names[b"stsd"][94:]) if kind != b"btrt"]
    if b"colr" not in dict(kids):
        kids.append([b"colr", b"nclx" + struct.pack(">HHHB", 1, 1, 1, 0)])
    entry = names[b"stsd"][12:94] + pack(kids)
    counts = [min(30, n - i) for i in range(0, n, 30)]
    ends = [round(len(beats) * min(i + 30, n) / n) for i in range(0, n, 30)]
    heard = [b - a for a, b in zip([0] + ends, ends)]
    video[:] = [[b"stsd", names[b"stsd"][:8] + struct.pack(">I", len(entry) + 4) + entry], [b"stts", full([(n, delta)], "II")],
                *([[b"ctts", full([(1, (one + shift) * delta) for one in late], "II")]] if any(late) else []),
                [b"stss", full([(i + 1,) for i, key in enumerate(told["keys"]) if key], "I")], [b"stsc", full(runs_of(counts), "III")],
                [b"stsz", struct.pack(f">III{n}I", 0, 0, n, *map(len, pictures))], [b"stco", b""]]
    for part in sound:
        if part[0] == b"stsc":
            part[1] = full(runs_of(heard), "III")
        elif part[0] == b"co64":
            part[0] = b"stco"
    edits = dict(track).get(b"edts")
    if edits:
        elst = get(edits, b"elst")
        shape = "Qqi" if elst[0] else "Iii"
        edits[:] = [[b"elst", full([(long, at if at < 0 else shift * delta, rate) for long, at, rate in table(elst, shape)], shape, elst[:4])]]
    data, places, a, b = bytearray(), ([], []), 0, 0
    for one, two in zip(counts, heard):
        places[0].append(len(data))
        data += b"".join(pictures[a:a + one])
        places[1].append(len(data))
        data += b"".join(beats[b:b + two])
        a, b = a + one, b + two

    def head(base):
        for stbl, spots in zip((video, sound), places):
            next(part for part in stbl if part[0] == b"stco")[1] = full([(base + spot,) for spot in spots], "I")
        return pack([[b"ftyp", get(movie, b"ftyp")], [b"moov", get(movie, b"moov")]])

    out.write_bytes(head(len(head(0)) + 8) + struct.pack(">I4s", len(data) + 8, b"mdat") + data)


def browse(folder, steps, limit, **more):
    (folder / "steps.mjs").write_text(steps, encoding="utf-8")
    done = subprocess.run(["node", TOOLS / "web.mjs", folder, "--size=1280x720", "--boot=1", f"--steps={folder / 'steps.mjs'}", f"--limit={limit}"],
                          capture_output=True, text=True, encoding="utf-8", errors="replace", env={**os.environ, **more})
    return done.stdout + done.stderr


def main():
    old, new = Path(sys.argv[1]), Path(sys.argv[2])
    raw = old.read_bytes()
    movie = tree(raw)
    video, sound, _ = tables(movie)
    names, pictures, beats = dict(video), pieces(raw, video), pieces(raw, sound)
    delta = table(names[b"stts"], "II")[0][1]
    late = [offset for count, offset in table(names[b"ctts"], "Ii") for _ in range(count)] if b"ctts" in names else [0] * len(pictures)
    keys = {number - 1 for number, in table(names[b"stss"], "I")}
    avcc = get(tree(names[b"stsd"][94:]), b"avcC")
    info = {"count": len(pictures), "sizes": [len(one) for one in pictures], "keys": [i in keys for i in range(len(pictures))], "stamps": [round((i + late[i] / delta) * 1e6 / 60) for i in range(len(pictures))],
            "avcc": base64.b64encode(avcc).decode(), "codec": "avc1." + avcc[1:4].hex(), "views": views(), "cuts": CUTS, "bits": BITS, "probes": PROBES, "turn": f(45)}
    new.parent.mkdir(parents=True, exist_ok=True)
    with Lock(), tempfile.TemporaryDirectory(prefix="bf-reframe-", ignore_cleanup_errors=True) as name:
        folder = Path(name)
        (folder / "index.html").write_text(PAGE.replace("__INFO__", json.dumps(info)), encoding="utf-8")
        (folder / "video.webm").write_bytes(b"".join(pictures))  # The server only knows this kind of film.
        made = folder / "made.bin"
        said = browse(folder, STEPS, 600, OUT=str(made))
        told = json.loads(Path(f"{made}.json").read_text(encoding="utf-8")) if Path(f"{made}.json").exists() else {"error": said[-1500:]}
        if "error" in told:
            sys.exit(told["error"])
        data, at, fresh = made.read_bytes(), 0, []
        for size in told["sizes"]:
            fresh.append(data[at:at + size])
            at += size
        mux(movie, fresh, beats, told, new)
        again = new.read_bytes()
        one, two, _ = tables(tree(again))
        same = pieces(again, one) == fresh and pieces(again, two) == beats
        (folder / "film0.webm").write_bytes(raw)
        (folder / "film1.webm").write_bytes(again)
        said = browse(folder, SOUND, 120)
    heard = next((json.loads(line[6:]) for line in said.splitlines() if line.startswith("SOUND ")), {"error": said[-600:]})
    print(f"{len(fresh)} pictures by {told['setup']} from {told['colour']}, {len(again) / 1e6:.1f} MB; the shot begins at {told['turn']}; untouched pictures in dB: {told['psnr']}")
    print(f"tables and sound are the same: {same}; sound in the browser: {heard}")
    if not same or heard.get("apart") != 0 or told["turn"] != f(45) or min(told["psnr"].values()) < 35:
        sys.exit("Something isn't right.")


if __name__ == "__main__":
    main()
