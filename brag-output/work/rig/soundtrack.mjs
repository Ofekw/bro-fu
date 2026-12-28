// The trailer's soundtrack: the game's own song, taken apart into its layers and put together again for this cut, with the game's
// own effects on the same beat and in the same hall.
//   node soundtrack.mjs CUT.json CLIPS OUT.wav [--song=anthem] [--kept=FOLDER] [--stems=FOLDER]
//
// CUT.json says which bars of the song play when, in beats of the film, and when each effect starts, in seconds. All four songs run at
// 126 beats a minute and have the same layers, so --song swaps the music and nothing else changes. CLIPS is a folder with the WAV files
// of tools/audio/render.mjs.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { RATE, add, blank, clamp, drive, fall, filter, level, make, mix, rise, samples, scale, seeded, sum, tilt, wav } from "../../../tools/audio/dsp.mjs";
import { knob } from "../../../tools/audio/music/electro.mjs";
import { glue, hall, limiter, overall, pair, report, send } from "../../../tools/audio/music/desk.mjs";
import { load, match } from "../../../tools/audio/music/play.mjs";

const words = process.argv.slice(2), flags = Object.fromEntries(words.filter(word => word.startsWith("--")).map(word => word.slice(2).split("=")));
const [cutFile, clips, out] = words.filter(word => !word.startsWith("--"));
const cut = JSON.parse(readFileSync(cutFile, "utf8")), name = flags.song ?? "anthem";
const TEMPO = 126, BEAT = 60 / TEMPO, RUN_IN = 0.125, LONG = cut.beats * BEAT;
const started = performance.now(), told = text => console.log(`${((performance.now() - started) / 1000).toFixed(0).padStart(4)} s  ${text}`);

/** Reads a WAV file of 16 bits into [left, right], at RATE. */
function read(path) {
  const file = readFileSync(path);
  let at = 12, channels = 1, rate = RATE, bits = 16, data;
  while (at < file.length - 8) {
    const id = file.toString("ascii", at, at + 4), size = file.readUInt32LE(at + 4);
    if (id === "fmt ") { channels = file.readUInt16LE(at + 10); rate = file.readUInt32LE(at + 12); bits = file.readUInt16LE(at + 22); }
    if (id === "data") data = file.subarray(at + 8, at + 8 + size);
    at += 8 + size + (size % 2);
  }
  if (bits !== 16) throw new Error(`${path} has ${bits} bits.`);
  const count = data.length / 2 / channels, step = rate / RATE, long = Math.floor(count / step);
  return Array.from({ length: 2 }, (_, side) => Float64Array.from({ length: long }, (_, i) => {
    const place = i * step, whole = Math.floor(place), part = place - whole, c = Math.min(side, channels - 1);
    const one = data.readInt16LE((whole * channels + c) * 2), next = whole + 1 < count ? data.readInt16LE(((whole + 1) * channels + c) * 2) : one;
    return (one + (next - one) * part) / 32768;
  }));
}

// --- The song ---------------------------------------------------------------------------------------------------------------------

const song = await load(name), layers = match(song, { kept: flags.kept }), round = song.beats;
told(`${name}: ${round} beats, layers ${Object.keys(layers).join(", ")}`);

/** One moment of a layer. The loops start with a little of their own ending. */
const heard = (layer, side, at) => {
  const sound = layers[layer][side];
  if (layer === "fanfare") return at < 0 || at >= sound.length - 1 ? 0 : sound[Math.floor(at)] + (sound[Math.floor(at) + 1] - sound[Math.floor(at)]) * (at % 1);
  const lead = samples(RUN_IN), turn = sound.length - lead, place = lead + ((at % turn) + turn) % turn, whole = Math.floor(place), part = place - whole;
  const next = whole + 1 >= sound.length ? lead : whole + 1;
  return sound[whole] + (sound[next] - sound[whole]) * part;
};

const music = pair(LONG + 3);
const EDGE = 0.006;
for (const piece of cut.music) {
  const from = piece.from * BEAT, to = piece.to * BEAT, begins = (round > 32 ? piece.song : piece.short ?? piece.song % 32) * BEAT;
  const start = samples(from), count = samples(to) - start;
  let place = begins * RATE; // Where the tape is. It can slow down.
  const part = [new Float64Array(count), new Float64Array(count)];
  for (let i = 0; i < count; i++) {
    const t = i / RATE, share = i / count;
    const speed = piece.tape ? mix(1, piece.tape, share ** 1.4) : 1;
    const edge = rise(t + (piece.joins ? EDGE : 0), EDGE) * rise((count - i) / RATE + (piece.goes ? EDGE : 0), EDGE);
    for (const [layer, db] of Object.entries(piece.layers)) {
      const loud = level(Array.isArray(db) ? mix(db[0], db[1], share) : db) * edge;
      for (let side = 0; side < 2; side++) part[side][i] += heard(layer, side, place) * loud;
    }
    place += speed;
  }
  // A filter that opens or shuts while it plays: [Hz at the start, Hz at the end].
  const shaped = piece.filter ? knob(part, t => piece.filter[0] * (piece.filter[1] / piece.filter[0]) ** clamp(t * RATE / count, 0, 1), () => piece.ring ?? 0.35) : part;
  shaped.forEach((side, i) => { for (let k = 0; k < count; k++) music[i][start + k] += side[k]; });
}
told("the song is laid out");

// --- What only a trailer needs ----------------------------------------------------------------------------------------------------

/** Air that climbs up to a moment. It's in the key of the song: E and its fifth sing in it. */
function riser(random, long, { low = 250, high = 6500, tone = 0.25 } = {}) {
  const hiss = make(long, () => random.noise()), out = [blank(long), blank(long)];
  for (const side of [0, 1]) {
    const swept = knob([hiss], t => low * (high / low) ** ((t / long) ** 1.3), () => 0.55)[0];
    swept.forEach((x, i) => { const share = i / swept.length; out[side][i] = x * share ** 2.2 * 0.5; });
  }
  let one = 0, two = 0;
  for (let i = 0; i < out[0].length; i++) {
    const share = i / out[0].length, bend = 2 ** (share * share * 1.0);
    one += 164.81 * bend / RATE; two += 246.94 * bend / RATE;
    const sing = ((one % 1) * 2 - 1 + ((two % 1) * 2 - 1) * 0.7) * share ** 3 * tone * 0.3;
    out[0][i] += sing; out[1][i] += sing;
  }
  return out.map((side, i) => filter(side, "high", 180 + i));
}

/** The weight under something big: a very low E that drops. */
const boom = (long = 1.6, hz = 41.2) => {
  let turn = 0;
  const low = make(long, t => { turn += (hz + 70 * fall(t, 0.05)) / RATE; return Math.sin(2 * Math.PI * turn) * rise(t, 0.002) * fall(t, long / 3.2); });
  const driven = drive(low, 2.2, 0.15);
  return [driven, driven];
};

/** A breath backwards into a cut. */
const suck = (random, long) => {
  const air = filter(filter(make(long, () => random.noise()), "band", 1400, 0.7), "high", 300).map((x, i, all) => x * (i / all.length) ** 3.2);
  return [air, air];
};

const made = {
  riser: cue => riser(seeded(`riser ${cue.at}`), cue.long ?? 1.9, cue),
  boom: cue => boom(cue.long, cue.hz),
  suck: cue => suck(seeded(`suck ${cue.at}`), cue.long ?? 0.35),
};

// --- The effects ------------------------------------------------------------------------------------------------------------------

const near = pair(LONG + 3), far = pair(LONG + 3), kept = new Map(), missing = new Set();
for (const cue of cut.cues) {
  let sound;
  if (made[cue.clip]) sound = made[cue.clip](cue);
  else {
    if (!kept.has(cue.clip)) {
      const path = join(clips, `${cue.clip}.wav`);
      if (!existsSync(path)) { missing.add(cue.clip); continue; }
      kept.set(cue.clip, read(path));
    }
    sound = kept.get(cue.clip);
  }
  const pitch = cue.pitch ?? 1, from = cue.skip ?? 0, count = Math.floor(Math.min((sound[0].length - from * RATE) / pitch, (cue.long && !made[cue.clip] ? cue.long : 1e9) * RATE));
  const start = samples(cue.at), loud = level(cue.db ?? -6), pan = clamp(cue.pan ?? 0, -1, 1), sides = [Math.cos((pan + 1) * Math.PI / 4) * Math.SQRT2, Math.sin((pan + 1) * Math.PI / 4) * Math.SQRT2];
  const wet = level(cue.hall ?? -17);
  for (let i = 0; i < count; i++) {
    const at = start + i;
    if (at < 0 || at >= near[0].length) continue;
    const place = from * RATE + i * pitch, whole = Math.floor(place), part = place - whole, edge = rise((count - i) / RATE, cue.fade ?? 0.01) * rise(i / RATE + (cue.soft ? 0 : 0.01), cue.soft ?? 0.01);
    for (let side = 0; side < 2; side++) {
      const x = (sound[side][whole] + ((sound[side][whole + 1] ?? 0) - sound[side][whole]) * part) * loud * sides[side] * edge;
      near[side][at] += x;
      far[side][at] += x * wet;
    }
  }
}
if (missing.size) console.log("NO SUCH CLIP:", [...missing].join(", "));
const effects = pair(LONG + 3);
send(near, [[effects, cut.effects ?? 0]]);
send(hall(far, song.hall), [[effects, cut.effects ?? 0]]);
told(`${cut.cues.length} effects`);

// --- The mix ----------------------------------------------------------------------------------------------------------------------

// The song steps back for a blow and is there again on the beat after it, as it does in the game.
const gains = new Float64Array(music[0].length).fill(1);
for (const { at, long = 0.3, db = -8, back = 0.09 } of cut.dips ?? []) {
  for (let i = Math.max(0, samples(at)); i < Math.min(gains.length, samples(at + long + back)); i++) {
    const t = i / RATE - at, deep = level(db);
    gains[i] = Math.min(gains[i], t < long ? mix(1, deep, rise(t, 0.006)) : mix(deep, 1, rise(t - long, back)));
  }
}
const played = music.map(side => side.map((x, i) => x * gains[i] * level(cut.loud ?? 0)));
// How loud the song and the effects are in every bar, for whoever can't listen.
const rms = (sides, from, to) => { let all = 0; for (const side of sides) for (let i = samples(from); i < samples(to); i++) all += side[i] * side[i]; return 10 * Math.log10(all / 2 / (samples(to) - samples(from)) + 1e-12); };
for (let bar = 0; bar < cut.beats; bar += 4) {
  const [from, to] = [bar * BEAT, Math.min(cut.beats, bar + 4) * BEAT], one = rms(played, from, to), two = rms(effects, from, to);
  console.log(`beat ${String(bar).padStart(2)}: song ${one.toFixed(1).padStart(6)} dB, effects ${two.toFixed(1).padStart(6)} dB, ${(two - one).toFixed(1).padStart(5)}`);
}
let all = [0, 1].map(side => sum(played[side], effects[side]));
all = all.map(side => side.slice(0, samples(LONG)));
all = glue(all, { threshold: -14, ratio: 1.6, attack: 0.02, release: 0.18 });
const wanted = cut.lufs ?? -14;
for (let pass = 0; pass < 2; pass++) all = limiter(all.map(side => scale(side, level(wanted - overall(all)))), 0.86);
const last = samples(cut.fade ?? 0.5);
all = all.map(side => side.map((x, i) => x * rise((side.length - i) / RATE, last / RATE)));
writeFileSync(out, wav(all));
told(`${report(all)}, ${(all[0].length / RATE).toFixed(3)} s, saved to ${out}`);
if (flags.stems) {
  mkdirSync(flags.stems, { recursive: true });
  writeFileSync(join(flags.stems, "music.wav"), wav(played.map(side => scale(side.slice(0, samples(LONG)), 0.7))));
  writeFileSync(join(flags.stems, "effects.wav"), wav(effects.map(side => scale(side.slice(0, samples(LONG)), 0.7))));
}
