// The canyon falls onto its back, away from the camera, and later it gets up again. It's a drawbridge the size of a
// cliff: a chain that takes the strain, runs out and drops it flat, and a winch that hauls it up until the latch
// catches. Everyone hangs in the air meanwhile and nothing else can happen, so there's room for all of it.
import {
  RATE, add, blank, blend, convolve, drive, filter, Filter, fall, make, mix, pair, pink, place, ring, rise, scale, shape, swing, turning,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, slap, snaps, takes, thump } from "../parts.mjs";
import { WARNING, closer, pebbles } from "./worlds.mjs";

const HITS = 0.55; // Arena.FALL_TIME * Arena.SLAM
const STANDS = 0.99; // Arena.FALL_TIME * Arena.STANDS

// Forged iron, so nothing in it is in tune with anything else.
const FORGED = [[1, 1, 1], [1.63, 0.8, 0.95], [2.49, 0.72, 0.95], [3.84, 0.5, 0.75], [5.62, 0.36, 0.55], [8.1, 0.24, 0.4]];

/** One link knocks against the next. It rings for `tau` seconds, less than a free one would, because it's held at both ends. */
function link(random, hz, tau) {
  const modes = FORGED.map(([ratio, last, gain]) => [hz * ratio * random.between(0.985, 1.015), tau * last, gain, random() * 6]);
  const out = scale(ring(tau * 7, modes), 0.4);
  return add(out, crack(random, { low: 900, high: 7500, tau: 0.0018, click: 0.6 }), 0, 0.7);
}

/** A link as big as a cart goes over the edge of the rock: it tips, drops into place, and the rock groans under it. */
function clank(random, near) {
  const out = blank(0.42), hz = mix(196, 262, near);
  add(out, link(random, hz * 1.9, 0.022), 0, 0.5);
  add(out, link(random, hz, 0.05), 0.028, 1);
  add(out, clunk(random, hz * 0.62, { tau: 0.045, bright: 0.5 }), 0.028, 0.9);
  return add(out, scale(lump(random, { low: 150, high: 1500, count: 12, tau: 0.03 }), 0.3), 0.03, 0.8);
}

/** The chain takes the strain, link after link, each sooner than the last. The next one would be the fall. */
function coming(random) {
  const out = pair(WARNING + 0.1), deep = new Filter(), air = pink(random);
  for (const [i, [at, gap, near]] of closer(7, 0.78).entries()) {
    const room = gap + 0.05; // It's cut short by the next one, or they'd all run into each other.
    place(out, shape(clank(random, near), t => rise(room - t, 0.04)), at, mix(0.6, 1, near), i % 2 ? 0.35 : -0.35);
  }
  place(out, make(WARNING, t => deep.step(air(), 150 + 170 * t, 1.1).band * t ** 1.8 * rise(WARNING - t, 0.02)), 0, 1.5);
  return blend(out, pebbles(random, WARNING - 0.03, 14), 0, 0.45);
}

/** The chain runs out, faster and faster, and the wind comes up past everyone. Then not a sound, just before it lands. */
function falling(random) {
  const out = pair(HITS), end = HITS - 0.09, low = new Filter(), high = new Filter();
  const rush = t => rise(end - t, 0.025);
  for (let at = 0, i = 0; at < end - 0.02; i++) {
    const near = at / end;
    place(out, link(random, mix(250, 560, near ** 1.2) * random.between(0.93, 1.07), mix(0.03, 0.012, near)), at, mix(0.75, 0.6, near) * random.between(0.75, 1), i % 2 ? 0.5 : -0.5);
    at += random.between(0.86, 1.14) / mix(18, 72, near ** 0.8);
  }
  const wind = make(HITS, t => (low.step(random.noise(), mix(170, 620, (t / end) ** 1.6), 0.9).band * 1.2 + high.step(random.noise(), mix(500, 2300, (t / end) ** 1.5), 1.2).band * 0.55) * (t / end) ** 1.5);
  blend(out, swing(wind, t => 0.5 * Math.sin(5 * t)), 0, 1.7);
  return out.map(side => shape(side, rush));
}

/** The biggest thing there is lies down flat: the ground, all the air under it, and what was left of the chain. Everyone
 * still hangs in the air while it dies away. */
function landing(random) {
  const out = pair(1.7);
  // Three of them, an octave apart. Small speakers can't play the lowest at all.
  place(out, thump(0.4, { floor: 88, drop: 210, sag: 24, hold: 0.012, tau: 0.075, push: 4, lean: 0.35 }), 0, 0.8, -0.25);
  place(out, thump(0.35, { floor: 174, drop: 280, sag: 40, hold: 0.012, tau: 0.06, push: 3.6, lean: 0.35 }), 0.002, 0.85, 0.25);
  place(out, crack(random, { low: 420, high: 5600, tau: 0.014 }), 0, 4);
  for (const side of [-1, 1]) {
    const dust = new Filter(), grit = new Filter();
    place(out, scale(lump(random, { low: 190, high: 2900, count: 26, tau: 0.075, slope: 0.4, long: 0.7 }), 0.42), 0, 1.5, side * 0.5);
    // The air has nowhere to go but out, to the left and to the right.
    const puff = make(0.8, t => (dust.step(random.noise(), 330 + 2400 * fall(t, 0.12), 0.7).band * 0.85 + grit.step(random.noise(), 3600, 0.8).band * 0.2) * rise(t, 0.012) * fall(t - 0.012, 0.16) * rise(0.8 - t, 0.2));
    place(out, puff, 0.018, 1.5, side * 0.9);
  }
  place(out, snaps(random, { count: 46, spread: 0.8, low: 700, high: 4200, dry: 0.005 }), 0.09, 1.2);
  // The last of the chain drops onto the heap.
  for (const [at, hz, gain, side] of [[0.4, 420, 0.42, 0.4], [0.49, 505, 0.32, 0.5], [0.545, 610, 0.23, 0.45], [0.58, 690, 0.15, 0.5]]) place(out, link(random, hz, 0.03), at, gain, side);
  const all = outdoors(out, random, { gain: 0.075, near: 0.1, slaps: 5, bright: 2400, wash: 0.8, seconds: 1.1 });
  // The lowest stays out of the echo, which would only smear it.
  place(all, thump(0.6, { floor: 43, drop: 170, sag: 14, hold: 0.02, tau: 0.09, push: 3.4, lean: 0.35 }), 0, 0.75);
  return all;
}

/** Then they drop: first the feet, then everything else, like a sack of flour. */
function plop(random) {
  const out = blank(0.4), sit = 0.07 * random.between(0.9, 1.1), flour = new Filter();
  add(out, thump(0.12, { floor: 165, drop: 190, sag: 30, hold: 0.004, tau: 0.018, push: 2.2, lean: 0.2 }), 0, 0.42);
  add(out, clunk(random, 240, { tau: 0.008, bright: 0.25 }), 0, 0.25);
  add(out, thump(0.26, { floor: 88, drop: 95, sag: 22, hold: 0.014, tau: 0.05, push: 3.4, lean: 0.4 }), sit, 0.9);
  // All the air goes out of it.
  return add(out, make(0.3, t => flour.step(random.noise(), 420 + 900 * fall(t, 0.07), 1.1).band * rise(t, 0.02) * fall(t - 0.02, 0.07) * rise(0.3 - t, 0.06)), sit, 1.5);
}

/** The winch hauls it up again, one tooth at a time, each quicker and higher than the last, and sand runs off it. */
function standing(random) {
  const out = pair(STANDS), sand = new Filter();
  for (let at = 0, i = 0; at < STANDS - 0.03; i++) {
    const near = at / STANDS, tooth = blank(0.12), hz = mix(300, 640, near);
    add(tooth, crack(random, { low: 1500, high: 6500, tau: 0.002, click: 0.6 }), 0, 0.9);
    add(tooth, clunk(random, hz, { tau: 0.016, bright: 0.9 }), 0, 0.9);
    add(tooth, link(random, hz * 0.55, 0.016), 0.004, 0.6);
    place(out, tooth, at, mix(0.6, 1, near), i % 2 ? 0.2 : -0.2);
    at += 1 / mix(11, 30, near);
  }
  const strain = blank(STANDS);
  for (let at = 0; at < STANDS - 0.02; at += random.between(0.93, 1.07) / mix(46, 118, (at / STANDS) ** 1.3)) add(strain, make(0.003, t => random.noise() * fall(t, 0.0008)), at, random.between(0.6, 1));
  place(out, shape(drive(scale(convolve(strain, ring(0.16, [[118, 0.02, 1], [236, 0.018, 1], [415, 0.014, 0.9], [790, 0.009, 0.7], [1430, 0.006, 0.5]])), 0.5), 2, 0.2), t => rise(t, 0.05) * mix(0.5, 1, t / STANDS) * rise(STANDS - t, 0.015)), 0, 0.7);
  const runs = make(STANDS, t => sand.step(random.noise(), 4200 - 1500 * t, 0.7).band * rise(t, 0.12) * rise(STANDS - t, 0.2));
  blend(out, swing(runs, t => mix(-0.5, 0.5, t / STANDS)), 0, 0.28);
  return out;
}

/** The latch catches. Short, dry and high, so nobody takes it for the landing. */
function latched(random) {
  const out = pair(0.8);
  place(out, thump(0.25, { floor: 82, drop: 120, sag: 20, hold: 0.008, tau: 0.035, push: 2 }), 0, 0.7);
  place(out, clunk(random, 212, { tau: 0.045, bright: 0.9 }), 0, 1.2, -0.15);
  place(out, link(random, 330, 0.07), 0, 0.9, 0.15);
  place(out, crack(random, { low: 900, high: 6500, tau: 0.005 }), 0, 1.4);
  place(out, clunk(random, 430, { tau: 0.03, bright: 1 }), 0.09, 0.8, 0.25);
  place(out, link(random, 610, 0.04), 0.09, 0.5, 0.25);
  return outdoors(out, random, { gain: 0.2, near: 0.09, slaps: 4, bright: 2800, wash: 0.4, seconds: 0.7 });
}

// --- Pits ---
// While it lies there, a pit in it is a clay pot as big as a house: whoever comes down at the bottom makes it answer.

/** A knock on its floor. The wall rings, and the air in it slides up on its way out. */
function pot(random, hz, { wall = 1, air = 1, long = 0.6 } = {}) {
  const out = blank(long), turn = turning(), hollow = new Filter();
  add(out, ring(0.4, [[hz * 2.76, 0.055, 1], [hz * 4.31, 0.04, 0.8, 1], [hz * 6.9, 0.024, 0.6, 2], [hz * 10.7, 0.012, 0.45, 3]]), 0, wall);
  const pitch = t => hz * 2 ** (0.65 * rise(t - 0.05, 0.16)), swell = t => rise(t, 0.012) * (t < 0.1 ? 1 : fall(t - 0.1, 0.1)) * rise(long - 0.02 - t, 0.05);
  const breath = drive(make(long - 0.02, t => Math.sin(turn(pitch(t))) * swell(t)), 3, 0.6);
  add(out, breath, 0.012, 0.8 * air);
  return add(out, make(long - 0.02, t => hollow.step(random.noise(), 3 * pitch(t), 7).band * swell(t)), 0.012, 1.8 * air);
}

/** Somebody comes down there, and a moment later so does the pebble they took along. */
function tumble(random, take) {
  const out = blank(0.85), hz = [192, 176, 204][take] * random.between(0.98, 1.02);
  add(out, thump(0.2, { floor: 96, drop: 170, sag: 20, hold: 0.006, tau: 0.024, push: 2.6 }), 0, 0.7);
  add(out, crack(random, { low: 500, high: 5200, tau: 0.004 }), 0, 0.9);
  add(out, pot(random, hz), 0.004, 1);
  if (take < 2) add(out, pot(random, hz * [2.2, 2.7][take], { air: 0.3, long: 0.25 }), [0.5, 0.42][take], 0.35);
  return out;
}

/** Whoever presses Jump at the right moment is spat right out again. Both feet slap its floor, the air goes up with them,
 * and at the rim it pops. */
function kip(random, take) {
  const rim = 0.1, out = blank(0.42), hz = [262, 294][take] * random.between(0.99, 1.01), turn = turning(), hollow = new Filter();
  add(out, slap(random, { low: 420, high: 6000, tau: 0.007 }), 0, 0.8);
  add(out, clunk(random, hz * 2, { tau: 0.012, bright: 0.8 }), 0.001, 0.8);
  const pitch = t => hz * 2 ** (1.75 * (Math.min(t, rim) / rim) ** 1.6), swell = t => rise(t, 0.008) * mix(0.3, 1, (t / rim) ** 1.5) * rise(rim - t, 0.004);
  add(out, drive(make(rim, t => Math.sin(turn(pitch(t))) * swell(t)), 2.4, 0.5), 0.004, 0.75);
  add(out, make(rim, t => hollow.step(random.noise(), 2.4 * pitch(t), 5).band * swell(t)), 0.004, 1.7);
  const lips = turning(), top = pitch(rim);
  add(out, make(0.09, t => Math.sin(lips(top * (1 + 6 * t))) * fall(t, 0.016) * rise(0.09 - t, 0.02)), rim, 1.7);
  add(out, crack(random, { low: 1800, high: 8000, tau: 0.0018, click: 0.8 }), rim, 1);
  return add(out, ring(0.3, [[top * 1.5, 0.085, 1], [top * 1.5 * 2.76, 0.035, 0.5, 1]]), rim + 0.002, 0.6);
}

/** A blast has torn one open: the rock slides in, deeper and deeper, until the pot has a floor to knock on. */
function pit(random) {
  const full = 0.6, out = blank(full + 0.55), grit = pink(random), slope = new Filter();
  add(out, make(full, t => slope.step(grit() * 1.5, mix(2700, 420, (t / full) ** 0.6), 0.9).band * rise(t, 0.03) * rise(full - t, full)), 0, 1.6);
  for (let i = 0; i < 26; i++) {
    const s = ((i + random()) / 26) ** 1.6;
    add(out, clunk(random, 1900 * 0.18 ** s * random.between(0.8, 1.25), { tau: mix(0.006, 0.015, s), bright: mix(0.8, 0.2, s) }), full * s, random.between(0.6, 1.4));
  }
  return add(out, pot(random, 140, { long: 0.5 }), full, 0.8);
}

const clip = (name, make) => ({ name: `${name}_1`, make, dull: true });

export default [
  clip("omen_tilt", coming), clip("world_tilt", falling), clip("turned_tilt", landing), ...takes("plop", 3, plop, { dull: true }),
  clip("stand_tilt", standing), clip("stood_tilt", latched), ...takes("tumble", 3, tumble, { dull: true }), ...takes("kip", 2, kip, { dull: true }),
  ...takes("pit", 2, pit, { dull: true }),
];
