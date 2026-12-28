// Plays a sketch the way the film needs it: from behind a wall until GO, stuttering at every kill, and home with the fanfare.
//   node tools/audio/music/sketches/show.mjs hero OUT.wav [--kept=FOLDER] [--only=drums,low] [--kills=3.10,8.20,17.47] [--plain]
//
// --plain leaves the wall and the stutters out. The kills are in seconds from GO.
import { writeFileSync } from "node:fs";
import { pathToFileURL } from "node:url";
import { RATE, blank, clamp, level, mix, read, rise, wav } from "../../dsp.mjs";
import { master, report } from "../desk.mjs";
import { knob } from "../electro.mjs";
import { perform } from "../play.mjs";
import { BEAT, FORM } from "../theme.mjs";

const flags = Object.fromEntries(process.argv.slice(2).filter(word => word.startsWith("--")).map(word => { const at = word.indexOf("="); return at < 0 ? [word.slice(2), true] : [word.slice(2, at), word.slice(at + 1)]; }));
const [name, out] = process.argv.slice(2).filter(word => !word.startsWith("--"));

/** The bar before GO, heard through a wall. Only the pickup gets out: it's the fuse. */
export function wall(channels, { from = 170, to = 620, whistle = 0.35 } = {}) {
  const go = -FORM.intro * BEAT, fuse = go - 0.56 * BEAT;
  const behind = knob(channels.map(c => c.slice(0, Math.round((go + 0.02) * RATE))), t => t < fuse ? from * (to / from) ** (t / fuse) : mix(to, 15000, rise(t - fuse, 0.05)), t => t < fuse ? whistle : 0.1);
  return channels.map((c, side) => c.map((x, i) => {
    const t = i / RATE;
    return t < go ? mix(behind[side][i] * mix(0.9, 1.15, clamp(t / fuse, 0, 1)), x, rise(t - go + 0.012, 0.012)) * rise(t, 0.05) : x;
  }));
}

/** A second-order high-pass whose corner can move. */
function thin(sound, hz) {
  let a = 0, b = 0, c = 0, d = 0;
  return sound.map((x, i) => {
    const k = 1 - Math.exp(-2 * Math.PI * hz(i / RATE) / RATE);
    a += (x - a) * k; const y = x - a;
    b += (y - b) * k; return y - b;
  });
}

/**
 * From a kill until `until` the band is stuck in one moment: the same piece of the song over and over, on the beat, with no
 * bass, so that the kill keeps the deep end to itself. A `rise` winds the tape up until it's that much faster.
 */
export function stutter(channels, kill, { until, cuts, rise: faster = 1, open = 170, loud = -1.5 }) {
  const beats = t => t / BEAT + FORM.intro, seconds = beat => (beat - FORM.intro) * BEAT;
  const start = Math.round(kill * RATE), end = Math.round(seconds(until) * RATE), from = kill / BEAT + FORM.intro;
  return channels.map(c => {
    const piece = blank((end - start) / RATE + 0.001);
    for (let i = 0; i < end - start; i++) {
      const beat = beats((start + i) / RATE), cut = cuts.find(([to]) => beat < to);
      if (!cut) continue; // A hole, so that what comes next lands in it.
      const [, long, where] = cut, phase = beat % long, part = phase / long, way = clamp((beat - from) / (until - from), 0, 1);
      const shape = rise(phase * BEAT, 0.0015) * mix(1, 0.3, rise(part - 0.55, 0.3)) * rise((1 - part) * long * BEAT, 0.002);
      piece[i] = read(c, (seconds(where) + phase * BEAT * mix(1, faster, way * way)) * RATE) * shape;
    }
    const high = thin(piece, t => open * mix(1, faster > 1 ? 5 : 1, clamp(t * RATE / (end - start), 0, 1) ** 2));
    const result = c.slice(), edge = Math.round(0.003 * RATE), gain = level(loud);
    for (let i = 0; i < end - start; i++) result[start + i] = mix(c[start + i], high[i] * gain, clamp(i / edge, 0, 1));
    for (let i = 0; i < 48; i++) result[end + i] *= i / 48;
    return result;
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const song = (await import(`./${name}.mjs`)).default, began = performance.now();
  let sound = perform(song, { only: flags.only?.split(","), kept: flags.kept, finish: false });
  if (!flags.plain) {
    sound = wall(sound, song.wall);
    const kills = (flags.kills ?? "3.10,8.20,17.47").split(",").map(Number);
    kills.forEach((kill, i) => { sound = stutter(sound, kill - FORM.intro * BEAT, song.stutters[i]); });
  }
  // The build-up steps back a little, so that what comes after it can step forward.
  const loud = beat => song.ride ? song.ride(beat) : beat >= FORM.again ? 1.2 : beat >= 24 ? -1.2 : 0;
  sound = sound.map(c => c.map((x, i) => x * level(loud(i / RATE / BEAT + FORM.intro))));
  sound = (song.finish ?? (x => x))(sound);
  sound = master(sound, song.master);
  const last = sound[0].length - 1, fade = 0.8 * RATE;
  sound = sound.map(c => c.map((x, i) => x * Math.min(1, (last - i) / fade)));
  writeFileSync(out, wav(sound));
  console.log(`${song.title}: ${(sound[0].length / RATE).toFixed(2)} s, ${report(sound)}, played in ${((performance.now() - began) / 1000).toFixed(0)} s`);
}
