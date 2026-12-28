// What changes the whole arena. Each is something from around here: a harp, an iron weight, a toy
// cow, a barn door and a millstone. Each comes in parts that belong together,
// so players learn one sound and not three: a warning that runs for exactly the second before it happens,
// the change itself, and the way it ends.
import {
  RATE, TAU, add, blank, blend, convolve, drive, filter, Filter, fall, make, mix, pair, pink, place, ring, rise, scale, seeded, shape, sum, swing, tape,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, snaps, thump } from "../parts.mjs";
import { along, throat } from "../voices.mjs";

export const WARNING = 1; // Series.HEADS_UP
const TURN = 0.7; // Arena.TURN_TIME

/**
 * `count` moments, each `shrink` times as long after the last, so that everyone can tell when the next one
 * would be: `until`. For each, its time, how long until the next, and how near it all is.
 */
export function closer(count, shrink, until = WARNING) {
  const moments = [];
  for (let i = 0, at = 0, gap = until * (1 - shrink) / (1 - shrink ** count); i < count; i++, at += gap, gap *= shrink) {
    moments.push([at, gap, i / (count - 1)]);
  }
  return moments;
}

// --- Low gravity: a harp ---

/** One string, plucked a third of the way along. */
function string(random, hz) {
  const modes = [];
  for (let k = 1; k < 18 && hz * k < 9000; k++) {
    modes.push([hz * k * Math.sqrt(1 + 0.00008 * k * k), 0.9 / (1 + k * 0.34) * (330 / hz) ** 0.45, Math.abs(Math.sin(Math.PI * k * 0.31)) / k ** 1.25, random() * 0.4]);
  }
  return add(ring(1.5, modes), filter(make(0.012, t => random.noise() * fall(t, 0.0022)), "band", 1900, 0.8), 0, 0.35);
}

const SCALE = [0, 2, 5, 7, 9, 10]; // From B: B C# E F# G# A.
const pluck = (random, step, octave = 0) => string(random, 246.94 * 2 ** (octave + Math.floor(step / 6) + SCALE[step % 6] / 12));

/** It ripples up from the bottom, each note sooner than the last. The next one would be the world's first. */
function floatComing(random) {
  const out = pair(WARNING + 0.45), run = [0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 4, 5], when = closer(run.length, 0.92);
  for (const [i, step] of run.entries()) {
    // In octaves, because a laptop can't play the lower one.
    for (const octave of [-1, 0]) place(out, pluck(random, step, octave), when[i][0], mix(0.45, 0.9, i / run.length) * (octave ? 0.7 : 0.9), mix(-0.6, 0.3, i / run.length));
  }
  return out.map(side => shape(side, t => rise(WARNING + 0.45 - t, 0.5)));
}

/** It runs up and away, each note slower to leave than the last. */
function float(random) {
  const count = 11, long = 1.3, out = pair(long);
  for (let i = 0, at = 0, gap = 0.018; i < count; i++, at += gap, gap *= 1.26) {
    place(out, pluck(random, i), at, 0.6 + 0.4 * i / count, mix(-0.7, 0.7, i / (count - 1)));
  }
  return outdoors(out.map(side => shape(side, t => rise(long - t, 0.4))), random, { gain: 0.2, near: 0.12, slaps: 5, bright: 3600, wash: 0.3, seconds: 0.45 });
}

// --- High gravity: an iron weight on a rope ---

/** Something under strain, slipping in jerks. `rate` gives jerks a second. */
function groan(random, long, rate, level, modes, spread = 0.1) {
  const jerks = blank(long);
  for (let at = 0; at < long - 0.01;) {
    const now = rate(at);
    add(jerks, make(0.003, t => random.noise() * fall(t, 0.0007)), at, random.between(0.55, 1) * level(at));
    at += random.between(1 - spread, 1 + spread) / now;
  }
  return drive(scale(convolve(jerks, ring(0.14, modes)), 0.55), 2, 0.2);
}

/** One strand of a rope gives: a dry tick, and what's left of it twangs. */
function strand(random, hz) {
  const modes = [];
  for (let k = 1; k < 9; k++) {
    modes.push([hz * k * (1 + 0.002 * k * k), 0.05 / (1 + 0.35 * k), Math.abs(Math.sin(Math.PI * k * 0.23)) / k ** 0.8, random() * 0.4]);
  }
  return add(crack(random, { low: 1200, high: 8000, tau: 0.0022, click: 0.5 }), ring(0.25, modes), 0, 0.7);
}

/** The rope creaks, a little higher for every strand that goes, sooner each time. The weight takes it from the last one. */
function heavyComing(random) {
  const snap = 0.93, out = pair(WARNING + 0.06), lash = new Filter();
  for (const [i, [at, gap, near]] of closer(7, 0.76, snap).entries()) {
    const long = gap * 0.78, tight = 1 + 0.6 * near, side = i % 2 ? 0.35 : -0.35;
    const creak = groan(random, long, t => mix(mix(90, 135, near), mix(168, 240, near), (t / long) ** 1.3), t => rise(t, 0.006) * rise(long - t, 0.006) * mix(0.7, 1, t / long),
      [[205 * tight, 0.016, 1], [430 * tight, 0.013, 1.1], [905 * tight, 0.009, 1], [1560 * tight, 0.006, 0.8], [2700 * tight, 0.003, 0.6]], 0.12);
    place(out, filter(creak, "high", 170), at, mix(0.72, 0.8, near), side);
    if (i) place(out, strand(random, 220 * (1 + near)), at, mix(0.64, 0.8, near), side);
  }
  place(out, crack(random, { low: 900, high: 9000, tau: 0.004 }), snap, 1.2);
  // The loose end whips away overhead.
  return blend(out, swing(make(0.1, t => lash.step(random.noise(), 900 * 5 ** (t / 0.1), 1.6).band * Math.sin(Math.PI * t / 0.1) ** 2), t => 8 * t), snap, 1.8);
}

/** An iron weight lands, and the boards under it creak and give. */
function heavy(random) {
  const root = 176, tau = 0.09, last = 0.42, out = pair(1.2);
  // Iron, not flesh: this one must never be taken for a kill.
  for (const side of [-1, 1]) {
    const iron = scale(lump(random, { low: root, high: 5200, count: 26, tau, slope: 0.6, long: 0.6 }), 0.18);
    add(iron, ring(0.6, [[root, tau, 1], [root * 1.41, tau * 0.8, 0.9, 1], [root * 2.17, tau * 0.7, 0.8, 2], [root * 3.3, tau * 0.5, 0.6, 3]]));
    place(out, iron, 0, 0.55, side * 0.4);
  }
  place(out, crack(random, { low: 500, high: 6500, tau: 0.006 }), 0, 1.6);
  place(out, thump(0.4, { floor: 46, drop: 130, sag: 14, hold: 0.02, tau: 0.075, push: 2.2 }), 0, 1.3);
  const boards = groan(random, last, t => mix(120, 34, (t / last) ** 0.7) * (1 + 0.16 * Math.sin(TAU * 7 * t)), t => rise(t, 0.03) * rise(last - t, 0.08),
    [[330, 0.012, 1], [610, 0.01, 1], [1080, 0.007, 0.9], [1730, 0.005, 0.7], [2900, 0.003, 0.5]]);
  place(out, boards, 0.13, 0.75, 0.1);
  for (let i = 0; i < 12; i++) {
    const pebble = clunk(random, random.octaves(420, 1900), { tau: 0.004, bright: 0.6 });
    place(out, pebble, 0.06 + 0.4 * random() ** 1.5, random.between(0.08, 0.3), random.noise());
  }
  return outdoors(out, random, { gain: 0.16, near: 0.08, slaps: 4, bright: 1900, wash: 0.4, seconds: 0.9 });
}

// --- The canyon goes onto its head: the toy that moos when it's turned over ---

const MOO = 1.05; // Arena.UPEND_TIME

/** Lips shut, wide open, and nearly shut again. It rolls from one side to the other on the way. */
function flip(random) {
  const open = t => rise(t - 0.15, 0.16) * (1 - 0.87 * rise(t - 0.86, 0.19));
  const mouth = [[t => mix(326, 455, open(t)), 3.4, 1.2], [t => mix(687, 1060, open(t)), 4.4, 1.1], [1860, 5.5, 0.25], [3700, 4, 0.16]];
  const cow = throat(random, MOO, along([[0, 179], [0.31, 204], [0.95, 199], [MOO, 150]]), mouth, {
    gain: t => rise(t, 0.03) * rise(MOO - t, 0.1) * mix(0.55, 1, open(t)), rough: t => 0.12 * rise(t - 0.5, 0.3), width: 0.046, jitter: 0.0034, breath: 0.1,
  });
  return swing(drive(cow, 3.6, 0.15), t => 0.6 * Math.cos(Math.PI * t / MOO));
}

/** A tin with something heavy in it. `size` 1 is a big one. */
const tin = size => ring(0.4, [[322, 0.075, 1], [519, 0.06, 0.8, 1], [874, 0.05, 0.7, 2], [1413, 0.035, 0.6, 3], [2290, 0.022, 0.5]].map(([hz, tau, ...rest]) => [hz / size, tau * size, ...rest]));

/** The rock sits down on its head, and so does what's in the toy: it knocks on the lid, and once more. */
function flipHome(random) {
  const out = pair(0.8);
  place(out, thump(0.4, { floor: 58, drop: 90, sag: 16, hold: 0.015, tau: 0.075, push: 2.2 }), 0, 1.1);
  place(out, crack(random, { low: 600, high: 6000, tau: 0.009 }), 0, 1.6);
  place(out, tin(1), 0, 1.3, -0.15);
  place(out, tin(0.8), 0.15, 0.6, 0.25);
  place(out, snaps(random, { count: 14, spread: 0.3, low: 1100, high: 6500, dry: 0.005 }), 0.03, 1.4);
  return outdoors(out, random, { gain: 0.045, near: 0.09, slaps: 5, bright: 2600, wash: 0.5, seconds: 0.9 });
}

/** The start of a moo, backwards: from shut lips to wide open, and it stops dead. */
function oom(random, long, high) {
  const open = t => rise(t, long * 0.75), tight = high ** 0.4;
  const mouth = [[t => mix(326, 520, open(t)) * tight, 3.4, 1.2], [t => mix(687, 1160, open(t)) * tight, 4.4, 1.1], [1860, 5.5, 0.3], [3700, 4, 0.2]];
  const cow = throat(random, long, t => mix(129, 204, t / long) * high, mouth, {
    gain: t => rise(t, 0.008) * rise(long - t, 0.004) * mix(0.8, 1, t / long), width: 0.046, jitter: 0.0034, breath: 0.1,
  });
  return drive(cow, 3.6, 0.15);
}

/** The toy is tipped to and fro, faster and faster, and never gets to finish. */
function flipComing(random) {
  const out = pair(WARNING);
  for (const [i, [at, gap, near]] of closer(8, 0.78).entries()) {
    place(out, oom(random, gap * 0.85, 1 + 0.5 * near), at, mix(0.65, 1, near), i % 2 ? 0.5 : -0.5);
  }
  return out;
}

// --- The canyon turns ---
// Everyone hangs in the air until it's done, so these come in two halves: the turn, then the rock locking. It turns every
// few seconds, so only the lock has any weight.

/** Rust sticks and slips, and the pitch of the creak is how often. `rate` gives slips a second. */
function creak(random, long, rate, level) {
  const slips = blank(long);
  for (let at = 0; at < long - 0.01;) {
    const now = rate(at);
    add(slips, make(0.002, t => random.noise() * fall(t, 0.0005)), at, random.between(0.6, 1) * level(at));
    at += random.between(0.93, 1.07) / now;
  }
  const iron = convolve(slips, ring(0.2, [[410, 0.012, 1], [733, 0.016, 1], [1290, 0.013, 1.1], [2140, 0.009, 0.9], [3370, 0.006, 0.6]]));
  return drive(scale(iron, 0.5), 2.2, 0.2);
}

/** Stones shaken loose, more and more of them until the end. */
export function pebbles(random, long, count) {
  const out = pair(long + 0.12);
  for (let i = 0; i < count; i++) {
    const pebble = clunk(random, random.octaves(700, 2900), { tau: 0.004, bright: 0.7 });
    place(out, pebble, long * Math.sqrt((i + random()) / count), random.between(0.2, 0.7) * mix(0.4, 1, i / count), random.noise());
  }
  return out;
}

/** Something the size of a cliff starts to give: a hinge slips, and slips again, sooner each time. */
function swingComing(random) {
  const out = pair(WARNING + 0.12);
  blend(out, swing(creak(random, WARNING, t => 8 * 11.5 ** (t / WARNING), t => mix(0.55, 1, t / WARNING)), t => -0.7 - 0.2 * t), 0, 0.8);
  return blend(out, pebbles(random, WARNING - 0.03, 6), 0, 0.5);
}

/** A barn door the size of a cliff, on a hinge nobody has oiled. */
function swingRound(random) {
  const out = pair(TURN), air = new Filter();
  const iron = creak(random, TURN, t => 92 + 230 * Math.sin(Math.PI * (t / TURN) ** 1.3) ** 2 + 40 * Math.sin(TAU * 2.6 * t), t => rise(TURN - t, 0.04));
  blend(out, swing(iron, t => mix(-0.9, 0.9, t / TURN)), 0, 0.8);
  // All the air it has to push out of the way.
  const wind = make(TURN, t => air.step(random.noise(), 190 + 720 * Math.sin(Math.PI * t / TURN) ** 2, 0.8).band * Math.sin(Math.PI * t / TURN) ** 1.4);
  return blend(out, swing(wind, t => mix(0.9, -0.9, t / TURN)), 0, 1);
}

/** It slams, and the latch drops. */
function swingShut(random) {
  const out = pair(0.8);
  place(out, thump(0.3, { floor: 70, drop: 110, sag: 20, hold: 0.012, tau: 0.045, push: 2 }), 0, 0.8);
  place(out, clunk(random, 118, { tau: 0.05, bright: 0.6 }), 0, 1.2);
  place(out, scale(lump(random, { low: 190, high: 2600, count: 14, tau: 0.032 }), 0.4), 0, 1, -0.3);
  place(out, crack(random, { low: 500, high: 5200, tau: 0.006 }), 0, 1);
  place(out, clunk(random, 540, { tau: 0.014, bright: 0.9 }), 0.105, 0.7, 0.4);
  place(out, clunk(random, 820, { tau: 0.01, bright: 0.9 }), 0.128, 0.5, 0.4);
  return outdoors(out, random, { gain: 0.24, near: 0.09, slaps: 5, bright: 2400, wash: 0.5, seconds: 0.9 });
}

/** A millstone rocking round on its rim. `turns` gives turns a second. */
function grind(random, long, turns, level) {
  const grit = pink(random), low = new Filter(), high = new Filter();
  let phase = 0;
  return make(long, t => {
    phase += turns(t) / RATE;
    const lean = (0.5 + 0.5 * Math.cos(TAU * phase)) ** 3, x = grit() * 1.7 + (random() < 0.012 ? random.noise() * 5 : 0), quick = turns(t) / 20;
    return (low.step(x, 210 + 240 * quick, 1.4).band * 1.7 + high.step(x, 1150 + 820 * quick, 1.1).band * 0.9) * (0.25 + 1.1 * lean) * level(t);
  });
}

/** The stone rocks where it stands, further each time. */
function rollComing(random) {
  const out = pair(WARNING + 0.12);
  place(out, grind(random, WARNING, t => 2.5 + 2.5 * t, t => rise(t, 0.05) * mix(0.35, 1, t / WARNING) * rise(WARNING - t, 0.02)), 0, 1.4, -0.4);
  return blend(out, pebbles(random, WARNING - 0.03, 6), 0, 0.5);
}

/** It tips past its edge and grinds round. */
function rollRound(random) {
  const stone = grind(random, TURN, t => 5 + 15 * (t / TURN) ** 1.6, t => rise(t, 0.03) * rise(TURN - t, 0.03));
  return swing(stone, t => Math.sin(TAU * 0.72 * t - 1.3));
}

/** It drops into its socket, rocks twice and sits, and what it shook loose comes down. */
function rollHome(random) {
  const out = pair(0.9);
  place(out, drive(ring(0.7, [[54, 0.12, 1.2], [88, 0.1, 1], [141, 0.09, 0.8], [226, 0.07, 0.65], [367, 0.05, 0.5], [598, 0.03, 0.4]]), 2.2, 0.2), 0, 1.15);
  place(out, crack(random, { low: 700, high: 6500, tau: 0.012 }), 0, 3.4);
  place(out, clunk(random, 640, { tau: 0.02, bright: 0.9 }), 0.095, 1.3, -0.3);
  place(out, clunk(random, 960, { tau: 0.014, bright: 0.9 }), 0.16, 0.9, 0.3);
  place(out, snaps(random, { count: 16, spread: 0.3, low: 1100, high: 6500, dry: 0.005 }), 0.02, 2);
  return outdoors(out, random, { gain: 0.24, near: 0.09, slaps: 5, bright: 3000, wash: 0.5, seconds: 0.9 });
}

/**
 * A world running out: how it began, wound back, and stopping dead on the moment it ends. `speeds` is
 * how fast the tape runs at first and at last.
 */
const rewind = (name, make, [first, last]) => () => {
  const long = 0.5, played = make(seeded(name)), start = Math.round(long * (first + last) / 2 * RATE);
  const whole = sum(...played.map(side => scale(side.slice(0, start), 0.5))).reverse();
  const back = tape(whole, t => mix(first, last, t / long), long);
  return [filter(shape(back, t => rise(t, 0.05) * rise(long - t, 0.012)), "high", 180)];
};

const clip = (name, make, extra) => ({ name: `${name}_1`, make, ...extra });
const dull = true, light = true;

export default [
  clip("omen_float", floatComing, { dull }), clip("world_float", float, { dull }), clip("end_float", rewind("world_float_1", float, [1.5, 2.8]), { dull }),
  clip("omen_heavy", heavyComing, { dull }), clip("world_heavy", heavy, { dull }), clip("end_heavy", rewind("world_heavy_1", heavy, [1.2, 2]), { dull }),
  clip("omen_flip", flipComing, { dull }), clip("world_flip", flip, { dull }), clip("turned_flip", flipHome, { dull }),
  clip("end_flip", rewind("world_flip_1", flip, [1.2, 1.8]), { dull }),
  clip("omen_swing", swingComing, { dull, light }), clip("world_swing", swingRound, { dull, light }), clip("turned_swing", swingShut, { dull }),
  clip("omen_roll", rollComing, { dull, light }), clip("world_roll", rollRound, { dull, light }), clip("turned_roll", rollHome, { dull }),
];
