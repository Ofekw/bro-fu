// The prizes that change the whole arena. Each is something big from around here: a harp, an iron weight,
// a bell, running feet, a rattlesnake, a barn door and a millstone. Each comes in parts that belong
// together, so players learn one sound and not three: a warning that runs for exactly the second before
// it happens, the change itself, and the way it ends.
import {
  RATE, TAU, add, blank, blend, convolve, drive, filter, Filter, fall, make, mix, pair, pink, place, ring, rise, scale, seeded, shape, sum, swing, tape,
  turning,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, slap, snaps, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";

const WARNING = 1; // Series.HEADS_UP
const TURN = 0.7; // Arena.TURN_TIME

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
  const out = pair(WARNING + 0.45), run = [0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 4, 5], shrink = 0.92;
  let at = 0, gap = WARNING * (1 - shrink) / (1 - shrink ** run.length);
  for (const [i, step] of run.entries()) {
    // In octaves, because a laptop can't play the lower one.
    for (const octave of [-1, 0]) place(out, pluck(random, step, octave), at, mix(0.45, 0.9, i / run.length) * (octave ? 0.7 : 0.9), mix(-0.6, 0.3, i / run.length));
    at += gap;
    gap *= shrink;
  }
  return out.map(side => shape(side, t => rise(WARNING + 0.45 - t, 0.5)));
}

/** It runs up and away, each note slower to leave than the last. */
function float(random) {
  const count = 15, out = pair(1.9);
  for (let i = 0, at = 0, gap = 0.03; i < count; i++, at += gap, gap *= 1.07) {
    place(out, pluck(random, i), at, 0.55 + 0.45 * i / count, mix(-0.7, 0.7, i / (count - 1)));
  }
  return outdoors(out.map(side => shape(side, t => rise(1.9 - t, 0.7))), random, { gain: 0.4, near: 0.12, slaps: 5, bright: 3600, wash: 0.7, seconds: 1.4 });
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

/** The rope creaks, faster and faster, and snaps. The weight takes it from there. */
function heavyComing(random) {
  const snap = 0.93, out = pair(WARNING + 0.06), lash = new Filter();
  const rope = groan(random, snap, t => mix(30, 175, (t / snap) ** 1.7) * (1 + 0.22 * Math.sin(TAU * 2.6 * t)), t => rise(t, 0.02) * mix(0.5, 1, t / snap),
    [[205, 0.016, 1], [430, 0.013, 1.1], [905, 0.009, 1], [1560, 0.006, 0.8], [2700, 0.003, 0.6]], 0.14);
  blend(out, swing(rope, t => 0.4 * Math.sin(TAU * 0.9 * t)), 0, 0.8);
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
  const boards = groan(random, last, t => mix(210, 74, (t / last) ** 0.7) * (1 + 0.16 * Math.sin(TAU * 7 * t)), t => rise(t, 0.03) * rise(last - t, 0.08),
    [[330, 0.012, 1], [610, 0.01, 1], [1080, 0.007, 0.9], [1730, 0.005, 0.7], [2900, 0.003, 0.5]]);
  place(out, boards, 0.13, 0.75, 0.1);
  for (let i = 0; i < 12; i++) {
    const pebble = clunk(random, random.octaves(420, 1900), { tau: 0.004, bright: 0.6 });
    place(out, pebble, 0.06 + 0.4 * random() ** 1.5, random.between(0.08, 0.3), random.noise());
  }
  return outdoors(out, random, { gain: 0.16, near: 0.08, slaps: 4, bright: 1900, wash: 0.4, seconds: 0.9 });
}

// --- Flip world: a bell ---

const CHIME = [329.63, 493.88, 739.99, 1108.73];
const struck = (long, hz) => ring(long, [[hz, 0.42, 1], [hz * 2.76, 0.2, 0.7], [hz * 5.4, 0.09, 0.45], [hz * 1.004, 0.36, 0.7, 1], [hz * 8.9, 0.03, 0.25, 2]]);

/** The bell's four notes played backwards. They swell up and stop dead, one after another. */
function flipComing() {
  const out = pair(WARNING + 0.02);
  for (const [i, end] of [0.37, 0.62, 0.83, 1].entries()) {
    const back = shape(struck(end, CHIME[i]), t => rise(t, 0.002) * rise(end - t, 0.05)).reverse();
    place(out, back, 0, 0.5 + 0.12 * i, i % 2 ? 0.7 : -0.7);
  }
  return out;
}

/** The bell backwards, then forwards, with the whole room going over in between. */
function flip(random) {
  const turn = 0.18, long = 0.85, out = pair(turn + long);
  for (const [i, hz] of CHIME.entries()) {
    const chime = struck(long, hz), back = chime.slice(0, Math.round(turn * RATE)).reverse();
    place(out, shape(back, t => rise(t, 0.02)), 0, 0.55, i % 2 ? 0.7 : -0.7);
    place(out, chime, turn, 0.46, i % 2 ? -0.7 : 0.7);
  }
  const spin = turning(), air = new Filter();
  const over = make(0.22, t => {
    const s = t / 0.22, f = 150 * 2 ** (2.3 * Math.sin(Math.PI * s));
    return (Math.sin(spin(f)) * 0.9 + air.step(random.noise(), f * 4, 1.6).band * 1.1) * Math.sin(Math.PI * s) ** 1.4;
  });
  blend(out, swing(over, t => mix(-0.9, 0.9, t / 0.22)), turn - 0.11, 1.1);
  return outdoors(out, random, { gain: 0.16, near: 0.09, slaps: 4, bright: 3400, wash: 0.4, seconds: 0.9 });
}

// --- Tailwind: running feet ---

/** One bare foot on hard ground. */
function foot(random, hz) {
  const skin = ring(0.1, [[hz, 0.03, 1], [hz * 1.59, 0.017, 0.65, 1], [hz * 2.3, 0.01, 0.4, 2]]);
  return add(skin, slap(random, { low: 700, high: 5200, tau: 0.004 }), 0, 0.75);
}

const STEPS = [262, 330, 294, 392];

/** Somebody's running up behind you. */
function rushComing(random) {
  const out = pair(WARNING + 0.08);
  for (let at = 0, i = 0; at < WARNING - 0.02; at += 1 / mix(6, 15, at / WARNING), i++) {
    const near = at / WARNING;
    place(out, foot(random, STEPS[i % 4] * mix(0.8, 1, near)), at, mix(0.25, 0.8, near ** 1.3), (i % 2 ? 0.4 : -0.4) - 0.5 * (1 - near));
  }
  return out;
}

/** Cartoon feet scramble for grip, then they're gone and only the wind is left. */
function rush(random) {
  const off = 0.45, out = pair(1.3);
  for (let at = 0, i = 0; at < off; i++) {
    const s = at / off;
    place(out, foot(random, STEPS[i % 4] * (1 + 0.45 * s)), at, 0.55 + 0.45 * s, i % 2 ? 0.4 : -0.4);
    at += 1 / mix(15, 31, s);
  }
  const gust = 0.72, low = new Filter(), high = new Filter(), air = pink(random), reed = turning();
  const wind = make(gust, t => {
    const s = t / gust, near = Math.sin(Math.PI * s ** 0.55) ** 1.5, x = air() * 1.4 + random.noise() * 0.5;
    const f = 480 * 2 ** (2.5 * Math.sin(Math.PI * s ** 0.6));
    return (low.step(x, f, 1.8).band * 1.6 + high.step(x, f * 2.7, 2.6).band * 1.1 + 0.1 * Math.sin(reed(f))) * near;
  });
  blend(out, swing(wind, t => mix(-1, 1, rise(t, gust * 0.9))), off - 0.07, 1.5);
  return out;
}

// --- Heat haze: a rattlesnake ---

/** Its tail. `melt` goes from 0, as fast as a snake can, to 1, almost stopped. */
function rattle(random, long, melt, level) {
  const first = 72, last = 4, out = pair(long);
  for (const [hz, pan, gain, part] of [[4300, -0.75, 1, 1], [5300, 0.75, 0.9, 1.11], [6600, 0, 0.7, 0.93]]) {
    const one = new Filter(), two = new Filter(), swell = shake(random, 5);
    let phase = random();
    const rings = make(long, t => {
      const much = melt(t), rate = first * part * (last / first) ** much;
      phase += rate / RATE;
      const knock = fall(phase % 1 / rate, 0.0024 * (1 + 2.5 * much)), f = hz * 2 ** (-0.2 * much), x = random.noise();
      return (one.step(x, f, 9).band * 2.4 + two.step(x, f * 1.19, 12).band * 1.7) * knock * (1 + 0.25 * swell()) * level(t);
    });
    place(out, rings, 0, gain, pan);
  }
  return out;
}

/** The rattle starts up, quietly at first, and gets closer. */
const slowComing = random => rattle(random, WARNING + 0.03, () => 0, t => (0.12 + 0.88 * (t / WARNING) ** 1.8) * rise(t, 0.05) * rise(WARNING + 0.03 - t, 0.04));

/** It gives its warning, and the heat melts it into slow motion. */
const slow = random => rattle(random, 1.25, t => rise(t - 0.34, 0.86) ** 0.6, t => rise(t, 0.06) * rise(1.25 - t, 0.06));

// --- The canyon turns ---
// Everyone hangs in the air until it's done, so these come in two halves: the turn, then the rock locking.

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
function pebbles(random, long, count) {
  const out = pair(long + 0.12);
  for (let i = 0; i < count; i++) {
    const pebble = clunk(random, random.octaves(700, 2900), { tau: 0.004, bright: 0.7 });
    place(out, pebble, long * Math.sqrt((i + random()) / count), random.between(0.2, 0.7) * mix(0.4, 1, i / count), random.noise());
  }
  return out;
}

/** Something the size of a cliff starts to give: a hinge slips, and slips again, sooner each time. */
function swingComing(random) {
  const out = pair(WARNING + 0.12), deep = new Filter(), air = pink(random);
  blend(out, swing(creak(random, WARNING, t => 8 * 11.5 ** (t / WARNING), t => mix(0.55, 1, t / WARNING)), t => -0.7 - 0.2 * t), 0, 0.8);
  place(out, make(WARNING + 0.02, t => deep.step(air(), 210 + 190 * t, 1.1).band * t ** 1.6 * rise(WARNING + 0.02 - t, 0.03)), 0, 1.6);
  return blend(out, pebbles(random, WARNING - 0.03, 15), 0, 0.6);
}

/** A barn door the size of a cliff, on a hinge nobody has oiled. */
function swingRound(random) {
  const out = pair(TURN), air = new Filter();
  const iron = creak(random, TURN, t => 92 + 230 * Math.sin(Math.PI * (t / TURN) ** 1.3) ** 2 + 40 * Math.sin(TAU * 2.6 * t), t => rise(TURN - t, 0.04));
  blend(out, swing(iron, t => mix(-0.9, 0.9, t / TURN)), 0, 0.8);
  // All the air it has to push out of the way.
  const wind = make(TURN, t => air.step(random.noise(), 190 + 720 * Math.sin(Math.PI * t / TURN) ** 2, 0.8).band * Math.sin(Math.PI * t / TURN) ** 1.4);
  return blend(out, swing(wind, t => mix(0.9, -0.9, t / TURN)), 0, 1.7);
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
  return blend(out, pebbles(random, WARNING - 0.03, 15), 0, 0.6);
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
  place(out, snaps(random, { count: 34, spread: 0.5, low: 1100, high: 6500, dry: 0.005 }), 0.02, 2.6);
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
const dull = true;

export default [
  clip("omen_float", floatComing, { dull }), clip("world_float", float, { dull }), clip("end_float", rewind("world_float_1", float, [1.5, 2.8]), { dull }),
  clip("omen_heavy", heavyComing, { dull }), clip("world_heavy", heavy, { dull }), clip("end_heavy", rewind("world_heavy_1", heavy, [1.2, 2]), { dull }),
  clip("omen_flip", flipComing, { dull }), clip("world_flip", flip, { dull }), clip("end_flip", rewind("world_flip_1", flip, [1.2, 1.8]), { dull }),
  clip("omen_rush", rushComing, { dull }), clip("world_rush", rush), clip("end_rush", rewind("world_rush_1", rush, [1.3, 1.9]), { dull }),
  clip("omen_slow", slowComing), clip("world_slow", slow), clip("end_slow", rewind("world_slow_1", slow, [2, 0.9]), { dull }),
  clip("omen_swing", swingComing, { dull }), clip("world_swing", swingRound, { dull }), clip("turned_swing", swingShut, { dull }),
  clip("omen_roll", rollComing, { dull }), clip("world_roll", rollRound, { dull }), clip("turned_roll", rollHome, { dull }),
];
