// The loud half of the band: guitars through amplifiers turned all the way up, brass, a line of marching drums, a choir,
// church pipes and a robot, and the machines that chop, crush and swirl them. As in band.mjs, every instrument is worked
// out from how the real one behaves, with no recordings.
import {
  Filter, RATE, TAU, add, bend, blank, clamp, convolve, drive, fall, fft, filter, hertz, level, make, mix, place, read,
  rise, samples, saw, scale, square, sum, tilt, turning,
} from "../dsp.mjs";
import { Ladder, drift, gauge, guitar, human, kit, string } from "./band.mjs";
import { pair } from "./desk.mjs";

// --- Loud guitars ---

/**
 * How a loudspeaker answers a click, given how loud it is at each pitch as [Hz, dB] points. `ripple` is how uneven it
 * is in dB, as every real one is. Nothing comes before the click.
 */
export function speaker(random, points, { ripple = 2.2, size = 4096 } = {}) {
  const bumps = Array.from({ length: 92 }, () => random.noise());
  const loud = hz => {
    let i = 0;
    while (i < points.length - 2 && hz > points[i + 1][0]) i++;
    const [[a, x], [b, y]] = [points[i], points[i + 1]], spot = Math.log2(hz / 20) * 8, k = Math.floor(spot);
    return mix(x, y, clamp(Math.log(hz / a) / Math.log(b / a), 0, 1)) + ripple * mix(bumps[k], bumps[k + 1], spot - k);
  };
  const re = new Float64Array(size), im = new Float64Array(size), middle = size / 2;
  for (let i = 0; i <= middle; i++) re[i] = re[(size - i) % size] = loud(Math.max(20, i * RATE / size)) * Math.LN10 / 20;
  fft(re, im, true); // Folding the cepstrum forwards gives the least delay that goes with that loudness.
  for (let i = 1; i < middle; i++) { re[i] *= 2; re[size - i] = 0; }
  im.fill(0);
  fft(re, im);
  for (let i = 0; i < size; i++) { const size = Math.exp(re[i]), angle = im[i]; re[i] = size * Math.cos(angle); im[i] = size * Math.sin(angle); }
  fft(re, im, true);
  return re.slice(0, 1600).map((x, i) => x * rise((1600 - i) / RATE, 0.012));
}

const STACK = [[30, -34], [62, -14], [84, -2], [112, 3], [170, 1], [420, -3], [720, -1], [1300, 0.5], [2300, 4.5], [3300, 5.5], [4300, 2], [5200, -7], [6800, -24], [11000, -46], [24000, -70]];

/**
 * An amplifier turned all the way up, and `box`, its speaker. `gain` is how far, in dB. `tight` thins the low end in
 * front of it, which keeps fast notes apart, and `mids` pushes the middle in, as a pedal would.
 */
export function roar(sound, box, { gain = 30, tight = 140, mids = 7, scoop = -3, lean = 0.2 } = {}) {
  const far = level(gain), rest = Math.tanh(lean);
  let out = tilt(filter(sound, "high", tight, 0.55), "peak", 820, mids, 0.55);
  out = bend(gauge(out, 0.1), x => Math.tanh(x * far + lean) - rest);
  out = tilt(filter(filter(out, "high", 85, 0.6), "low", 8500, 0.6), "peak", 480, scoop, 0.7);
  return convolve(bend(out, x => Math.tanh(x * 1.8)), box).slice(0, sound.length);
}

/** Rhythm guitars: the same part played by two people, one on each side. */
export function riff(random, notes, seconds, { wide = 0.86, loose = 0.004, long = 3, high = 0.34, ...settings } = {}) {
  const out = pair(seconds);
  for (const side of [-1, 1]) {
    const dry = guitar(random, notes, seconds, { at: random.between(0.09, 0.12), pickup: 0.15, long, high, loose, strum: 0.003, detune: 2.5 });
    place(out, roar(dry, speaker(random, STACK), settings), 0, 1, side * wide);
  }
  return out;
}

/** One loud guitar with the tune. It slides into notes, and shakes the long ones. */
export function solo(random, notes, seconds, { long = 5, high = 0.8, at = 0.12, pickup = 0.27, shake = 24, rate = 5.5, later = 0.16, glide = 0.035, gain = 27, mids = 9, scoop = 1, tight = 200 } = {}) {
  const out = blank(seconds), line = [...notes].sort((a, b) => a.at - b.at);
  line.forEach((note, i) => {
    const last = line[i - 1], joined = last && note.at - last.at - last.long < 0.03;
    const from = note.slide && joined ? (last.pitch - note.pitch) * 100 : -14, turn = turning();
    const hard = clamp(note.loud * (note.slide && joined ? 0.45 : 1) * random.between(0.9, 1.08), 0.05, 1);
    const sounding = string(random, hertz(note.pitch), note.long * 1.12 + 0.15, { hard, at: at * random.between(0.9, 1.15), pickup, long, high, scrape: 0.16 });
    let spot = 0;
    const wide = shake * random.between(0.85, 1.15), speed = rate * random.between(0.95, 1.05);
    add(out, make(note.long + 0.06, t => {
      const cents = from * fall(t, note.slide && joined ? glide : 0.012) + wide * rise(t - later, 0.3) * Math.sin(turn(speed));
      const x = read(sounding, spot);
      spot += 2 ** (cents / 1200);
      return x * (t < note.long ? 1 : fall(t - note.long, 0.012));
    }), Math.max(0, note.at + human(random, 0.003)), mix(1, note.loud, 0.5));
  });
  return roar(out, speaker(random, STACK), { gain, mids, scoop, tight });
}

// --- Air ---

/** Puffs of air through lips or cords, one for each time round. `sharp`, from 0 to 1, is how sudden they are. */
const puffs = (angle, sharp) => {
  const square = sharp * sharp;
  return ((1 - square) / (1 - 2 * sharp * Math.cos(angle) + square) - 1) * Math.sqrt((1 - square) / 2) / sharp;
};

/**
 * A brass section. Blowing harder doesn't only make brass louder but brighter, and that's most of what tells you it is
 * brass. `bell` is how big the horn is, in Hz: about 1150 for a trumpet and 550 for a trombone.
 */
export function brass(random, notes, seconds, {
  players = 3, bell = 1150, bright = 2300, attack = 0.018, release = 0.06, scoop = 45, shake = 9, apart = 8, late = 0.006, spread = 0.5, where = 0, push = 1.4,
} = {}) {
  const out = pair(seconds);
  for (let player = 0; player < players; player++) {
    const part = blank(seconds), tune = human(random, apart), wobble = drift(random, 1.3), turn = turning(random() * TAU), air = new Filter();
    const rate = random.between(4.9, 5.7), seat = where + (players > 1 ? spread * (2 * player / (players - 1) - 1) : 0);
    for (const note of notes) {
      const hz = hertz(note.pitch), from = Math.max(0, note.at + random.between(0, late)), up = attack * mix(1.7, 0.8, note.loud), quiver = turning(random() * TAU);
      const sound = drive(make(Math.min(note.long + release * 5, seconds - from), t => {
        const blown = rise(t, up) * mix(1, 0.78, rise(t - 0.05, 0.22)) * (t < note.long ? 1 : fall(t - note.long, release));
        const cents = tune + 4 * wobble() - scoop * fall(t, 0.016) + shake * rise(t - 0.28, 0.4) * Math.sin(quiver(rate));
        const f = hz * 2 ** (cents / 1200);
        return (puffs(turn(f), Math.exp(-f / mix(240, bright, (blown * note.loud) ** 1.4))) + air.step(random.noise(), bell * 1.6, 0.8).band * 0.25 * fall(t, 0.03)) * blown * 0.3;
      }), push, 0.1); // Each note on its own, or a chord would growl below its lowest one.
      add(part, sound, from, note.loud);
    }
    place(out, part, 0, 1, clamp(seat, -1, 1));
  }
  return out.map(side => filter(scale(tilt(tilt(side, "lowshelf", bell * 0.55, -7), "peak", bell * 1.15, 3.5, 0.9), 0.7 / Math.sqrt(players)), "low", 10500, 0.6));
}

/** A string section: bows never stop pushing, so it's all edge, and nobody is quite together. */
export function strings(random, notes, seconds, { players = 5, attack = 0.05, release = 0.09, apart = 11, late = 0.012, shake = 13, spread = 0.9, top = 5200 } = {}) {
  const out = pair(seconds);
  for (let player = 0; player < players; player++) {
    const part = blank(seconds), tune = human(random, apart), wobble = drift(random, 1.7), rate = random.between(5.2, 6.4), bow = new Filter();
    for (const note of notes) {
      const hz = hertz(note.pitch), source = saw(random()), quiver = turning(random() * TAU), from = Math.max(0, note.at + random.between(0, late)), up = attack * mix(1.5, 0.7, note.loud);
      add(part, make(Math.min(note.long + release * 5, seconds - from), t => {
        const drawn = rise(t, up) * (t < note.long ? 1 : fall(t - note.long, release));
        const x = source(hz * 2 ** ((tune + 5 * wobble() + shake * rise(t - 0.12, 0.3) * Math.sin(quiver(rate))) / 1200));
        return bow.step(x + random.noise() * 0.12 * fall(t, 0.04), top * mix(0.55, 1, drawn * note.loud), 0.6).low * drawn;
      }), from, note.loud);
    }
    place(out, part, 0, 1, players > 1 ? spread * (2 * player / (players - 1) - 1) : 0);
  }
  return out.map(side => tilt(tilt(filter(side, "high", 170, 0.6), "peak", 480, 2, 1.2), "peak", 2900, 3, 1).map(x => x * 0.2 / Math.sqrt(players)));
}

/** One resonance of a mouth. In a row of them, each hands the deep notes on untouched. */
class Cavity {
  #a = 1; #b = 0; #c = 0; #one = 0; #two = 0;

  tune(hz, wide) {
    const r = Math.exp(-Math.PI * wide / RATE);
    this.#c = -r * r;
    this.#b = 2 * r * Math.cos(TAU * hz / RATE);
    this.#a = 1 - this.#b - this.#c;
  }

  step(x) {
    const y = this.#a * x + this.#b * this.#one + this.#c * this.#two;
    this.#two = this.#one;
    return this.#one = y;
  }
}

/** A singer's mouth for each vowel: its resonances and how wide each one is, in Hz. The upper ones stand close together, which is what carries a voice across a hall. */
const SUNG = {
  ah: [[710, 90], [1130, 100], [2700, 130], [3080, 160], [3800, 240]], oh: [[470, 80], [830, 90], [2650, 130], [3050, 160], [3750, 240]],
  oo: [[340, 70], [720, 85], [2500, 130], [3000, 170], [3700, 240]], eh: [[570, 85], [1800, 120], [2640, 140], [3200, 170], [4000, 240]],
  ee: [[320, 70], [2200, 130], [2900, 150], [3400, 180], [4100, 240]],
};

/**
 * A choir. Each note gets `voices` singers, and each of them has a head of a different size, comes in a little late, slides
 * up to the note, shakes at a speed of their own and never quite stands still. `soft` is where a voice starts losing its
 * edge, in Hz, and `ring` how much the upper resonances stick out, in dB. A note can `say` its own vowel, and `huff` starts
 * each one with an h. On short notes everybody hurries.
 */
export function choir(random, notes, seconds, {
  voices = 8, vowel = "ah", attack = 0.15, release = 0.2, apart = 26, late = 0.075, shake = 52, wander = 15, scoop = 20, soft = 3000, air = 0.2, huff = 0, spread = 0.95, ring: carry = 7, open = 0.037, size = 1.12,
} = {}) {
  const out = pair(seconds);
  for (const note of notes) {
    const hz = hertz(note.pitch), women = note.pitch > 59, start = Math.min(attack, note.long * 0.3), slow = Math.min(late, note.long * 0.15), end = Math.min(release, 0.08 + note.long * 0.2);
    for (let voice = 0; voice < voices; voice++) {
      const head = random.between(0.93, 1.07) * (women ? 1.13 : 0.98) * size, mouth = SUNG[note.say ?? vowel], half = SUNG.oo, throat = mouth.map(() => new Cavity());
      const source = saw(random()), slack = new Filter(), tune = human(random, apart), wobble = drift(random, 2.6), restless = drift(random, 11), swell = drift(random, 3.1), quiver = turning(random() * TAU);
      const rate = random.between(4.9, 6.2), wide = shake * random.between(0.5, 1.3), from = Math.max(0, note.at - huff + random.between(-0.15, 1) * slow), up = start * random.between(0.7, 1.4), slide = scoop * random.between(0.3, 1.2), edge = soft * random.between(0.8, 1.25);
      let f = hz, level = 1;
      place(out, make(note.long + huff + end * 5, (now, i) => {
        const t = now - huff, sung = rise(t, up) * (t < note.long ? 1 : fall(t - note.long, end));
        if (i % 24 === 0) {
          f = hz * 2 ** ((tune + wander * wobble() * 1 + 3 * restless() - slide * fall(Math.max(0, t), 0.035) + wide * rise(t - 0.12, 0.4) * Math.sin(quiver(rate * 24))) / 1200);
          level = 1 + 0.16 * swell();
          const way = open ? rise(t, open) : 1; // A mouth is never open before its voice is there.
          mouth.forEach(([at, narrow], n) => throat[n].tune(Math.max(n ? 0 : f * 1.02, mix(half[n][0], at, way) * head), narrow));
        }
        const breath = random.noise() * (air * sung + (huff ? 1.3 * rise(now, 0.012) * fall(Math.max(0, t), 0.02) : 0));
        let x = slack.step(source(f), edge, 0.6).low * sung * level + breath;
        for (const part of throat) x = part.step(x);
        return x;
      }), from, note.loud * 0.4 / Math.sqrt(voices), voices > 1 ? spread * (2 * ((voice * 3 + note.pitch) % voices) / (voices - 1) - 1) : 0);
    }
  }
  return out.map(side => tilt(tilt(filter(side, "high", 110, 0.6), "peak", 2900, carry, 1.1), "highshelf", 5200, -3));
}

/**
 * A crowd that shouts HEY! together, more or less. Everybody has a pitch of their own, and it jumps up and falls again, as
 * it does when nobody is singing. `rough` is how hoarse they are. A note's pitch doesn't matter, only when it comes.
 */
export function crowd(random, notes, seconds, { people = 16, low = 190, high = 405, jump = 1.5, drop = 0.9, late = 0.055, huff = 0.036, rough = 0.06, soft = 4800, spread = 1, long = 1.6, push = 1.35, size = 1.1 } = {}) {
  const out = pair(seconds);
  for (const note of notes) {
    for (let person = 0; person < people; person++) {
      const hz = random.octaves(low, high), head = (0.94 + 0.2 * Math.log2(hz / low) / Math.log2(high / low)) * random.between(0.95, 1.05) * size, throat = SUNG.eh.map(() => new Cavity()), source = saw(random()), slack = new Filter();
      const lasts = note.long * long * random.between(0.8, 1.25), from = Math.max(0, note.at - huff + random.between(-0.4, 1) * late), shiver = drift(random, 55), under = turning(random() * TAU), hoarse = rough * random.between(0.4, 1.3), up = jump * random.between(0.9, 1.1);
      let f = hz;
      place(out, drive(make(lasts + huff + 0.25, (now, i) => {
        const t = now - huff, sung = rise(t, 0.022) * (t < lasts ? 1 - 0.25 * t / lasts : 0.75 * fall(t - lasts, 0.045));
        if (i % 16 === 0) {
          const way = clamp(t / lasts, 0, 1);
          f = hz * (way < 0.25 ? mix(1, up, rise(way, 0.25)) : mix(up, drop * 1, rise(way - 0.25, 0.9))) * (1 + 0.05 * hoarse * shiver());
          throat.forEach((part, n) => part.tune(Math.max(n ? 0 : f * 1.02, mix(SUNG.eh[n][0], SUNG.ee[n][0], rise(way - 0.3, 0.7) * 0.8) * head), SUNG.eh[n][1] * 1.25));
        }
        let x = slack.step(source(f), soft, 0.6).low * sung * (1 + hoarse * Math.sin(under(f / 2))) + random.noise() * (0.16 * hoarse * sung + 0.8 * rise(now, 0.02) * fall(Math.max(0, t), 0.018));
        for (const part of throat) x = part.step(x);
        return x * 0.5;
      }), push, 0.15), from, note.loud * 0.5 / Math.sqrt(people), spread * (2 * person / (people - 1) - 1));
    }
  }
  return out.map(side => tilt(filter(side, "high", 150, 0.6), "peak", 2600, 3, 0.8));
}

/** The rows of pipes in a church organ: [how many times the note, how loud, how bright]. */
const RANKS = [[0.5, 0.6, 600], [1, 1, 1500], [1.0015, 0.6, 800], [2, 0.7, 2200], [3, 0.3, 2000], [4, 0.45, 2800], [6, 0.2, 3000], [8, 0.2, 3400]];

/**
 * A church organ with nearly everything pulled out. Every pipe speaks in its own time, and spits as it starts. `deep` and
 * `crown` turn the pipes below and well above the note up or down, and `reeds` is how bright they all are.
 */
export function pipes(random, notes, seconds, { ranks = RANKS, attack = 0.04, release = 0.18, spit = 0.55, spread = 0.7, deep = 0.63, crown = 1.7, reeds = 0.45 } = {}) {
  const out = pair(seconds);
  for (const note of notes) {
    const sound = blank(note.long + release * 6 + 0.02), hz = hertz(note.pitch);
    for (const [times, loud, bright] of ranks) {
      const f = hz * times * 2 ** (human(random, 2.2) / 1200), turn = turning(random() * TAU), sharp = Math.exp(-f / (bright * reeds)), wait = random.between(0, 0.012), up = attack * random.between(0.7, 1.4) * (hz * times < 200 ? 1.6 : 1), air = new Filter(), wind = drift(random, 4);
      if (f > 9000) continue;
      add(sound, make(note.long + release * 6, t => {
        const blown = rise(t - wait, up) * (t < note.long ? 1 : fall(t - note.long, release));
        return (puffs(turn(f), sharp) * (1 + 0.03 * wind()) + spit * air.step(random.noise(), Math.min(9000, f * 2.6), 2.5).band * (fall(t - wait, 0.022) + 0.05)) * blown;
      }), 0, loud * (times < 1 ? deep : times > 2 ? crown : 1));
    }
    place(out, sound, Math.max(0, note.at), note.loud * 0.16, spread * (note.pitch % 2 ? 1 : -1) * 0.8); // The pipes stand on both sides in turn.
  }
  return out;
}

// --- Chords for a dance floor ---

/** A wall of sawtooths, seven to a note, none quite in tune with the next. Stereo. `open` is where its filter rests and `snap` how far a note throws it open. */
export function stack(random, notes, seconds, { saws = 7, apart = 24, open = 5200, snap = 4200, close = 0.12, attack = 0.004, release = 0.05, spread = 0.95, thin = 140 } = {}) {
  const out = pair(seconds);
  for (const note of notes) {
    const hz = hertz(note.pitch), long = Math.min(note.long + release * 5, seconds - note.at);
    for (let n = 0; n < saws; n++) {
      const way = 2 * n / (saws - 1) - 1, wave = saw(random()), f = hz * 2 ** ((way * apart + human(random, 2)) / 1200), soft = new Filter();
      place(out, make(long, t => soft.step(wave(f), open + snap * note.loud * fall(t, close), 0.7).low * rise(t, attack) * (t < note.long ? 1 : fall(t - note.long, release))),
        note.at, note.loud * (n === (saws - 1) / 2 ? 0.2 : 0.13), way * spread * (n % 2 ? 1 : -1));
    }
  }
  return out.map(side => filter(side, "high", thin));
}

// --- A robot ---

const MOUTH = { // The first three resonances, in Hz.
  shut: [240, 700, 2000], r: [440, 1230, 1500], o: [545, 960, 2420], O: [400, 790, 2400], f: [340, 1440, 2480], u: [385, 790, 2480], g: [250, 1950, 2200],
  a: [760, 1220, 2600], i: [300, 2250, 3000], e: [600, 1780, 2560], w: [320, 640, 2250],
};

/** What the robot can say: rows of [seconds from the beat, mouth, voice, hiss]. The last row is where the note ends. */
const SAYS = {
  bro: long => [[-0.075, "shut", 0, 0], [-0.07, "shut", 0.12, 0], [-0.028, "shut", 0.12, 0], [-0.014, "r", 0.8, 0], [0.03, "r", 0.95, 0], [0.085, "o", 1, 0], [mix(0.085, long, 0.6), "o", 1, 0], [long, "O", 0.95, 0]],
  fu: long => [[-0.115, "f", 0, 0], [-0.09, "f", 0, 1], [-0.012, "f", 0, 1], [0.012, "f", 0.8, 0.15], [0.075, "u", 1, 0], [long, "u", 1, 0]],
  go: long => [[-0.04, "g", 0, 0], [-0.03, "g", 0.05, 0], [-0.006, "g", 0.1, 0], [0.006, "g", 0.85, 0], [0.06, "o", 1, 0], [mix(0.06, long, 0.6), "o", 1, 0], [long, "O", 0.95, 0]],
  oh: long => [[0, "o", 1, 0], [long, "O", 1, 0]],
  oo: long => [[0, "u", 1, 0], [long, "u", 1, 0]],
  ah: long => [[0, "o", 1, 0], [0.05, "a", 1, 0], [long, "a", 1, 0]],
  wow: long => [[0, "w", 0.7, 0], [0.4 * long, "a", 1, 0], [long, "w", 0.8, 0]],
  yeah: long => [[0, "i", 0.8, 0], [0.07, "e", 1, 0], [long, "a", 1, 0]],
};
const POPS = { bro: [-0.026, 700, 0.9], go: [-0.004, 1900, 0.8] }; // Lips or a tongue letting go: when, its pitch, how loud.

/**
 * A robot that sings: a buzz with a mouth. Each note says one of the words above in `say`, and `under` adds the same
 * tune other steps away, [semitones, level]. It never slides by accident and it never breathes.
 */
export function robot(random, notes, seconds, { under = [[0, 1], [-12, 0.55]], glide = 0.012, apart = 6, hiss = 0.5, push = 1.8, air = 0.02, bright = 11, mouth = {}, wide = 1, pace = 1, lips = 1 } = {}) {
  const line = [...notes].sort((a, b) => a.at - b.at), shapes = { ...MOUTH, ...mouth };
  return [-1, 1].map(side => {
    const out = blank(seconds);
    line.forEach((note, n) => {
      const last = line[n - 1], from = note.slide && last ? last.pitch - note.pitch : 0;
      const rows = SAYS[note.say ?? "oh"](note.long).map(([at, ...row]) => [at < note.long * 0.5 ? at * pace : at, ...row]), start = Math.min(0, rows[0][0]), long = note.long + 0.05 - start;
      const sources = under.map(([steps, gain], i) => [saw(random()), hertz(note.pitch + steps) * 2 ** (side * apart * (i % 2 ? -1 : 1) / 2400), gain]);
      const throat = [new Cavity(), new Cavity(), new Cavity(), new Cavity(), new Cavity()], spit = new Filter(), pop = POPS[note.say];
      let k = 0, voice = 0, noise = 0;
      const sound = make(long, (now, i) => {
        const t = now + start;
        while (k < rows.length - 2 && t > rows[k + 1][0]) k++;
        if (i % 16 === 0) {
          const [a, b] = [rows[k], rows[k + 1]], way = rise(t - a[0], Math.max(1e-4, b[0] - a[0]));
          const [f1, f2, f3] = shapes[a[1]].map((hz, j) => mix(hz, shapes[b[1]][j], way));
          throat[0].tune(f1, 75 * wide); throat[1].tune(f2, 95 * wide); throat[2].tune(f3, 130 * wide); throat[3].tune(3450, 190 * wide); throat[4].tune(4400, 260 * wide);
          voice = mix(a[2], b[2], way); noise = mix(a[3], b[3], way);
        }
        const bent = from ? 2 ** (from * fall(Math.max(0, t), glide) / 12) : 1;
        let x = random.noise() * air * voice;
        for (const [source, hz, gain] of sources) x += source(hz * bent) * gain * voice;
        for (const part of throat) x = part.step(x);
        return (x * 0.32 + spit.step(random.noise(), 2600, 0.5).high * noise * hiss * 0.16) * rise(now, 0.004) * rise(note.long + 0.03 - t, 0.03);
      });
      if (pop) add(sound, filter(make(0.02, t => random.noise() * fall(t, 0.004) * rise(t, 0.0006)), "band", pop[1], 1.1), pop[0] * pace - start, pop[2] * lips);
      if (note.at + start < 0) add(out, sound.slice(samples(-note.at - start)), 0, note.loud); else add(out, sound, note.at + start, note.loud);
    });
    return tilt(tilt(drive(out, push, 0.1), "highshelf", 1000, bright), "lowshelf", 260, -3); // Brighter than any throat, as a synthesizer is.
  });
}

// --- Bass with a grudge ---

/**
 * A bass guitar slapped so hard that its strings hit the frets, on top of a synthesizer an octave deeper, through an
 * amplifier that's had enough. A note's `open` moves its filter, from 0 to 1.
 */
export function growl(random, notes, seconds, { deep = 0.55, slap = 1, bite = 3600, close = 0.075, ring: whistle = 0.42, gain = 15, top = 5200, tail = 0.014 } = {}) {
  const low = blank(seconds), high = blank(seconds);
  for (const note of notes) {
    const hz = hertz(note.pitch), ladder = new Ladder(), a = saw(random()), b = square(random()), under = turning(), open = note.open ?? 0.6;
    const shut = t => rise(t, 0.0012) * (t < note.long ? 1 : fall(t - note.long, tail));
    add(low, make(note.long + tail * 6, t => (Math.sin(under(hz)) + 0.35 * Math.sin(2 * under(0))) * shut(t) * mix(1, 0.75, rise(t, 0.15))), note.at, note.loud);
    add(high, make(note.long + tail * 6, t => ladder.step((a(hz * 2.003) + 0.7 * b(hz * 1.001, 0.36)) * 0.5, 170 + bite * open * fall(t, close * mix(0.7, 1.6, open)) + 380 * open, whistle) * shut(t)), note.at, note.loud);
    if (!slap) continue;
    const metal = string(random, hz * 2, Math.min(note.long, 0.5) + 0.05, { hard: 1, at: 0.07, pickup: 0.11, long: 0.7, high: 0.3, bends: 3, bend: -0.45, scrape: 0.5 });
    add(high, bend(scale(metal, 2.2), x => clamp(x, -0.45, 0.55)).map((x, i) => x * shut(i / RATE)), note.at, slap * note.loud);
  }
  const far = level(gain), rest = Math.tanh(0.35);
  let out = bend(gauge(filter(high, "high", 95, 0.6), 0.16), x => { const y = Math.tanh(x * far + 0.35) - rest; return y + 0.22 * Math.sin(y * 4); });
  out = filter(filter(tilt(tilt(out, "peak", 950, 4, 0.8), "peak", 320, -3, 0.9), "low", top, 0.8), "low", top * 1.6, 0.6);
  const under = drive(gauge(low, 0.2), 1.6, 0.1);
  return out.map((x, i) => x * 0.5 + under[i] * deep);
}

// --- Drums that march, and drums that are machines ---

/** A line of marching drummers. They're good, but they aren't one person. */
export function parade(random, hits, seconds, { players = 4, tuned = 305, loose = 0.005, spread = 0.75 } = {}) {
  const out = pair(seconds);
  for (let player = 0; player < players; player++) {
    const play = kit(random, { snare: tuned * random.octaves(0.95, 1.06), toms: [118, 148, 187, 236].map(hz => hz * random.octaves(0.98, 1.02)), crack: { low: 0.4, tau: 0.03, tight: 0.72, wires: 1.25 } });
    for (const hit of hits) place(out, play(hit.drum, clamp(hit.loud * random.between(0.85, 1.12), 0.05, 1)), Math.max(0, hit.at + human(random, loose)), 1 / Math.sqrt(players), players > 1 ? spread * (2 * player / (players - 1) - 1) : 0);
  }
  return out;
}

/** The kick of a drum machine: a note that falls so fast you hear it as a punch. */
function boom(random, loud, { low = 48, high = 200, drop = 0.013, sag = 0.06, hold = 0.045, tau = 0.075, click = 0.5, push = 2.4, long = 0.38 } = {}) {
  const turn = turning();
  const body = make(long, t => Math.sin(turn(low + (high - low) * fall(t, drop) + 0.4 * low * fall(t, sag))) * rise(t, 0.0008) * fall(Math.max(0, t - hold), tau) * rise(long - t, 0.03));
  const tick = filter(make(0.012, t => random.noise() * fall(t, 0.0011)), "band", 3700, 0.7);
  return add(drive(body, push, 0.08), tick, 0, click * 2).map(x => x * loud);
}

/** A big flat clap with a snare inside, and a room that somebody shuts the door on after `shut` seconds. */
function smack(random, loud, { shut = 0.17, low = 185, room = 0.5, snap = 1 } = {}) {
  const long = shut + 0.03, hands = [0, 0.0085, 0.0165, 0.025];
  const clap = blank(long);
  hands.forEach((at, i) => add(clap, make(0.12, t => random.noise() * fall(t, i < 3 ? 0.0038 : 0.03)), at, i < 3 ? 0.7 : 0.9));
  const skin = make(long, t => (Math.sin(TAU * (low + 90 * fall(t, 0.01)) * t) + 0.6 * Math.sin(TAU * (low * 1.78) * t)) * fall(t, 0.045) * rise(t, 0.0008));
  const wires = filter(make(long, t => random.noise() * fall(t, 0.055)), "high", 1500);
  const door = filter(make(long, t => random.noise() * rise(t, 0.004) * mix(1, 0.6, t / shut) * rise(shut - t, 0.012)), "band", 1500, 0.35);
  return drive(sum(scale(filter(clap, "band", 1400, 0.6), snap), scale(skin, 0.6), scale(wires, 0.4), scale(door, room)), 2, 0.05).map(x => x * loud);
}

/** A drum machine: machine(drum, loud), just like kit() in band.mjs, and its cymbals come from there. */
export function machine(random, { kick = {}, clap = {}, cymbals = {} } = {}) {
  const others = kit(random, cymbals);
  return (drum, loud) => drum === "kick" ? boom(random, loud, kick) : drum === "clap" ? smack(random, loud, clap) : others(drum, loud);
}

// --- Machines to put it all through ---

/** Swirls: a row of filters that slide up and down together, and carve moving gaps into a sound. */
export function phaser(channels, { rate = 0.2, from = 350, to = 2400, stages = 6, back = 0.35, wet = 0.5, turn = 0 } = {}) {
  return channels.map((c, side) => {
    const xs = new Float64Array(stages), ys = new Float64Array(stages);
    let last = 0;
    return c.map((x, i) => {
      const hz = from * (to / from) ** (0.5 - 0.5 * Math.cos(TAU * rate * i / RATE + turn + side * 0.7)), g = Math.tan(Math.PI * hz / RATE), a = (g - 1) / (g + 1);
      let y = x + last * back;
      for (let k = 0; k < stages; k++) { const next = a * y + xs[k] - a * ys[k]; xs[k] = y; ys[k] = next; y = next; }
      last = y;
      return x * (1 - wet) + y * wet;
    });
  });
}

/** An old sampler: too few samples a second, and too few steps between loud and quiet. */
export function crush(channels, { rate = 26040, bits = 12, top = 11500 } = {}) {
  const steps = 2 ** (bits - 1);
  return channels.map(c => {
    let held = 0, due = 1;
    return filter(c.map(x => { due += rate / RATE; if (due >= 1) { due -= 1; held = Math.round(x * steps) / steps; } return held; }), "low", top, 0.7);
  });
}

/** One filter over a whole mix, on a knob: `cutoff` in Hz and `whistle` from 0 to 1, both by the second. */
export function knob(channels, cutoff, whistle = () => 0.3) {
  return channels.map(c => { const ladder = new Ladder(); return c.map((x, i) => ladder.step(x * 0.7, cutoff(i / RATE), whistle(i / RATE)) / 0.7); });
}

/**
 * Cuts a sound up and puts it back in another order. Each cut is { at, from, long, back, speed, loud }, in seconds: what
 * plays at `at` was at `from`, backwards if `back`. Whatever isn't in a cut is silent.
 */
export function chop(channels, cuts, seconds, { fade = 0.002 } = {}) {
  return channels.map(c => {
    const out = blank(seconds);
    for (const { at, from, long, back = false, speed = 1, loud = 1 } of cuts) {
      add(out, make(long, t => read(c, (from + (back ? long - t : t) * speed) * RATE) * rise(t, fade) * rise(long - t, fade)), at, loud);
    }
    return out;
  });
}

/** Flattens everything past `ceiling`, with a rounded corner. Loud, and meant to be. */
export const flatten = (channels, ceiling = 0.7) => channels.map(c => bend(c, x => {
  const size = Math.abs(x) / ceiling;
  return Math.sign(x) * ceiling * (size < 0.6 ? size : 0.6 + 0.4 * Math.tanh((size - 0.6) / 0.4));
}));
