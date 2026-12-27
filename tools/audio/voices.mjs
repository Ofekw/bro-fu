// Voices, of people, animals and things that everybody knows at once: an air horn, a firework, gold.
// Real things are something rough shaking something that rings, so most of these start as pulses or
// noise. Clean tones only ever say "synthesizer", whatever they play.
import { RATE, TAU, add, blank, clamp, drive, fall, filter, Filter, make, mix, ring, rise, scale, sum, tilt, turning } from "./dsp.mjs";

/** Slow, smooth noise of about -1 to 1, for anything a hand or the weather would shake. */
export function shake(random, speed) {
  const one = new Filter(), two = new Filter(), gain = Math.sqrt(3 * RATE / (2 * speed * 1.2)) * 0.8;
  return () => two.step(one.step(random.noise(), speed).low, speed * 1.5).low * gain;
}

/** A line through points of [seconds, value], for a pitch or a mouth that moves. */
export const along = points => t => {
  let i = 0;
  while (i < points.length - 2 && t > points[i + 1][0]) i++;
  const [[a, x], [b, y]] = points.slice(i, i + 2);
  return mix(x, y, clamp((t - a) / (b - a), 0, 1));
};

/** One puff of air: out, then back in. `width` is in seconds. */
function puff(into, at, width, gain) {
  const last = Math.min(into.length - 1, Math.ceil((at + 4 * width) * RATE));
  for (let i = Math.max(0, Math.floor((at - 4 * width) * RATE)); i <= last; i++) {
    const x = (i / RATE - at) / width;
    into[i] -= x * Math.exp(-x * x / 2) * gain;
  }
}

/** Breath let out with a puff. `fade` gives its level from 0 to 1 through its length in seconds. */
function hiss(random, into, at, seconds, gain, fade) {
  const from = Math.floor(at * RATE), count = Math.floor(seconds * RATE);
  for (let k = 0; k < count && from + k < into.length; k++) into[from + k] += random.noise() * gain * fade(k / count);
}

// --- Things ---

/**
 * An air horn. Gas forces a steel disc off its seat and the disc slams shut again, once a wave, never
 * twice the same. It scoops up to its note and sags as the gas runs out.
 */
export function horn(random, seconds, notes, { width = 0.1, air = 0.35, rattle = 0.012, scoop = 1.2, sag = 2.5, top = 7500 } = {}) {
  const discs = notes.map(hz => {
    const out = blank(seconds), sway = shake(random, 30), drift = make(seconds, () => sway());
    for (let at = 0; at < seconds;) {
      const left = seconds - at, bend = -scoop * fall(at, 0.01) - sag * (1 - rise(left, 0.06));
      const now = hz * 2 ** (bend / 12) * (1 + 0.004 * drift[Math.min(drift.length - 1, Math.floor(at * RATE))] + rattle * random.noise());
      const gain = rise(at, 0.006) * rise(left, 0.02) * (1 + 0.12 * random.noise());
      puff(out, at, width / now, gain);
      hiss(random, out, at, 0.45 / now, gain * air, s => 1 - s);
      at += 1 / now;
    }
    return out;
  });
  const brass = tilt(tilt(drive(sum(...discs), 1.7, 0.25), "peak", 1250, 8, 1.4), "peak", 2900, 9, 1.6);
  return filter(filter(brass, "high", notes[0] * 0.7), "low", top);
}

/** A firework on its way up. The fuel burns in pulses, so the whistle is rough. */
export function whistle(random, seconds, hz, { rough = 0.8, burn = 70 } = {}) {
  const turn = turning(), air = new Filter(), drift = shake(random, 60);
  return make(seconds, t => {
    const sway = drift(), f = hz(t) * (1 + 0.012 * sway), p = turn(f);
    const tone = Math.sin(p) + 0.4 * Math.sin(2 * p + 0.4) + 0.2 * Math.sin(3 * p);
    const breath = air.step(random.noise(), f * 1.1, 5).band * 2.6;
    return (tone * 0.62 + breath * rough) * (0.74 + 0.26 * Math.sin(TAU * burn * t + 1.6 * sway));
  });
}

/** Thick gold plate. The two halves of each note beat, so it shimmers instead of ringing like glass. */
export function gold(random, seconds, hz, { long = 0.3 } = {}) {
  const ratios = [1, 1.49, 2.31, 3.02, 3.88, 5.13, 6.62, 8.4, 10.9];
  return ring(seconds, ratios.flatMap((ratio, k) => {
    const tau = long / (1 + k * 0.42), gain = 0.86 ** k * random.between(0.75, 1);
    return [[hz * ratio, tau, gain, random() * TAU], [hz * ratio * (1.004 + 0.002 * random()), tau * 0.85, gain * 0.7, random() * TAU]];
  }));
}

// --- Throats: people, a coyote, a rooster, a donkey and a goat ---

/**
 * An animal's voice: a throat that opens `hz` times a second, behind a mouth that changes shape. `rough`
 * holds back every other opening, which turns a note into a bray. `mouth` lists its resonances as
 * [hertz, narrowness, level]. Pitch, roughness, gain and resonances are functions of time in seconds.
 */
export function throat(random, seconds, hz, mouth, { gain = () => 1, rough = () => 0, width = 0.1, jitter = 0.01, breath = 0.25 } = {}) {
  const cords = blank(seconds), air = blank(seconds);
  for (let at = 0, k = 0; at < seconds; k++) {
    const held = k % 2 ? rough(at) : 0, now = hz(at) * (1 + jitter * random.noise());
    const level = gain(at) * (1 - held) * random.between(0.88, 1.1);
    puff(cords, at + 0.15 * held / now, width / now, level);
    hiss(random, air, at, 0.6 / now, level, s => 1 - s);
    at += 1 / now;
  }
  const voice = sum(cords, scale(air, breath));
  return filter(sum(...mouth.map(([cutoff, q, level]) => scale(filter(voice, "band", cutoff, q), level))), "high", 180);
}

/** A dog's voice, held: nearly one pure note. `open` is how wide its mouth is, 0 to 1, and gives it its edge. */
export function howl(random, seconds, hz, { open = () => 0.5, gain = () => 1, waver = 0.012, breath = 0.3 } = {}) {
  const turn = turning(), sway = shake(random, 8), air = new Filter();
  return make(seconds, t => {
    const wide = open(t), f = hz(t) * (1 + waver * sway()), p = turn(f);
    let x = Math.sin(p);
    for (let k = 2; k < 8; k++) x += Math.sin(k * p + k) * wide ** (k - 1);
    return (x + air.step(random.noise(), f * 1.4, 2).band * breath * (0.4 + wide)) * gain(t);
  });
}

const even = sound => scale(sound, 0.25 / Math.sqrt(sound.reduce((all, x) => all + x * x, 1e-9) / sound.length));

/** A bird's voice: a skin that hums at the bottom of a pipe. Once it tears, every other wave is different. */
function syrinx(random, seconds, hz, wide, { f1, f2, narrow, soft, air }, { gain, rough }) {
  const turn = turning(), sway = shake(random, 9), shiver = shake(random, 40), breath = new Filter();
  return make(seconds, t => {
    const f = hz(t) * (1 + 0.006 * sway()), p = turn(f), a = f1 * wide(t), b = f2 * wide(t), torn = rough(t), step = torn > 0.01 ? 0.5 : 1;
    const room = (h, at) => 1 / Math.hypot(1, narrow * (h / at - at / h));
    let x = 0;
    for (let k = step; k * f < 10500 && k < 15; k += step) x += Math.sin(k * p + 1.9 * k * k) * k ** -soft * (0.05 + room(k * f, a) + 0.8 * room(k * f, b)) * (k % 1 ? torn : 1);
    return (x * (1 + 0.15 * shiver()) + 2 * air * breath.step(random.noise(), a, 1).band) * gain(t);
  });
}

/** One syllable out of a beak, which is wide open after `open` of it and shuts at the end. A `beak` is three resonances with
 * their levels, a throat behind them and `bird`, how much of a syrinx it has: 0 to 1. */
export function squawk(random, beak, seconds, pitch, { rough = () => 0, open = 0.3, off = 0.4 } = {}) {
  const { f1, f2, f3, q, b1, b2, b3, shut, width, jitter, breath, push, bird = 0, unsteady = 0.02 } = beak;
  const wide = along([[0, shut], [open * seconds, 1], [0.75 * seconds, 1], [seconds, shut]]), sway = shake(random, 11);
  const hz = t => pitch(t) * (1 + unsteady * sway()), gain = t => rise(t, 0.006) * rise(seconds - t, off * seconds);
  const said = even(throat(random, seconds, hz, [[t => f1 * wide(t), q, b1], [t => f2 * wide(t), 1.4 * q, b2], [f3, 1.6 * q, b3], [1.36 * f3, 1.6 * q, 0.5 * b3]], { gain, rough, width, jitter, breath }));
  return drive(bird ? sum(scale(said, 1 - bird), scale(even(syrinx(random, seconds, hz, wide, beak, { gain, rough })), bird)) : said, push, 0.2);
}

// The numbers look odd because they were found, not chosen: out of hundreds, a listening model found this one the most like a
// rooster.
export const COCK = { f1: 1180, f2: 1490, f3: 2760, q: 2.99, b1: 1.3, b2: 1.05, b3: 0.556, shut: 0.754, width: 0.111, jitter: 0.0057, breath: 0.035, push: 2.29, bird: 0.514, narrow: 3.83, soft: 0.847, air: 0.066, unsteady: 0.023 };

/** Cock-a-doodle-doo, a bit short of breath by the end. The last one lasts `long`. */
export function crow(random, long) {
  const out = blank(0.48 + long);
  for (const [at, seconds, high, end, loud] of [[0, 0.13, 1, 0.9, 0.85], [0.128, 0.076, 1.36, 0.92, 0.85], [0.288, 0.155, 1.39, 0.85, 1], [0.479, long, 1.51, 0.83, 1]]) {
    const top = 452 * high, last = at > 0.4, pitch = along([[0, 0.63 * top], [0.25 * seconds, top], [0.6 * seconds, top * mix(1, end, 0.3)], [seconds, top * end]]);
    add(out, squawk(random, COCK, seconds, pitch, { rough: t => 0.076 + (last ? 0.58 * rise(t - 0.35 * seconds, 0.4 * seconds) : 0), off: last ? 0.35 : 0.45 }), at, loud);
  }
  return out;
}
