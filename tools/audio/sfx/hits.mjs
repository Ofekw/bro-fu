// What became of a shot. Someone swallowed it, dodged it or lost a shield to it, or it hit rock. Each has
// its own material, so players know which without having to look: wood, air, gold and stone.
import { TAU, add, blank, drive, fall, filter, Filter, make, mix, ring, rise, scale, shape, sum, turning } from "../dsp.mjs";
import { crack, snaps, takes, thump } from "../parts.mjs";
import { gold, whistle } from "../voices.mjs";

/** A dojo staff, struck near the middle: tok. */
const staff = (random, hz) => add(ring(0.18, [
  [hz, 0.017, 1], [hz * 1.68, 0.012, 0.75, 1], [hz * 2.57, 0.008, 0.5, 2], [hz * 3.9, 0.005, 0.4, 3], [hz * 0.31, 0.016, 0.9],
]), make(0.005, t => random.noise() * fall(t, 0.0007)), 0, 0.9);

/** A dash swallows the shot. The staff knocks it aside, and it goes off whining. */
function guard(random, i) {
  const out = blank(0.4), away = 0.27, from = 2600 + 350 * i;
  add(out, staff(random, [760, 690, 840][i]));
  const whine = whistle(random, away, t => from * 2 ** (-1.15 * (t / away) ** 0.8), { rough: 0.4, burn: 46 });
  return add(out, shape(whine, t => rise(t, 0.006) * fall(t, 0.075) * rise(away - t, 0.05)), 0.008, 0.5);
}

/** A perfect block: the staff again, sharper, and three gold notes climbing out of it. The last one shimmers. */
function perfect(random, i) {
  const out = blank(0.4), top = 2637.02, long = 0.22;
  const note = hz => shape(gold(random, 0.2, hz, { long: 0.2 }), t => rise(0.09 - t, 0.02));
  add(out, staff(random, 1120 + 60 * i));
  add(out, crack(random, { low: 1800, high: 9000, tau: 0.002, click: 0.6 }), 0, 0.7);
  add(out, note(1318.51), 0.016, 0.38);
  add(out, note(1975.53), 0.07, 0.38);
  const last = sum(ring(long, [[top, 0.5, 1], [top * 2.76, 0.12, 0.3, 1], [top * 5.4, 0.04, 0.2, 2]]), scale(gold(random, long, top, { long: 0.17 }), 0.6));
  return add(out, shape(last, t => rise(t, 0.001) * rise(long - t, 0.05) * (0.62 + 0.38 * Math.cos(TAU * 16 * Math.max(0, t - 0.05)))), 0.124, 0.3);
}

/** The gold shield gives way: a plate splits, and the pieces ring on the floor. */
function broken(random, i) {
  const out = blank(0.8);
  add(out, crack(random, { low: 1200, high: 9000, tau: 0.003, click: 0.8 }), 0, 1.2);
  add(out, thump(0.16, { floor: 105, drop: 200, sag: 30, hold: 0.004, tau: 0.02, push: 2.2 }), 0, 0.6);
  // Cracked metal doesn't sing. It clanks.
  add(out, drive(scale(gold(random, 0.4, 311 - 14 * i, { long: 0.09 }), 0.4), 2.2, 0.2), 0, 0.9);
  add(out, snaps(random, { count: 12, spread: 0.1, low: 1400, high: 4800, dry: 0.004 }), 0.004, 0.8);
  for (let k = 0; k < 9; k++) {
    const hz = random.octaves(1900, 5200), at = 0.09 + 0.42 * (k / 9) ** 1.2 + 0.03 * random();
    add(out, ring(0.14, [[hz, 0.028, 1, random() * TAU], [hz * 1.47, 0.02, 0.6, random() * TAU], [hz * 2.21, 0.012, 0.5, random() * TAU]]), at, 0.42 * (1 - 0.07 * k));
  }
  return out;
}

/** A barber's scissors: two blades slide along each other, then meet. */
function snip(random, hz) {
  const out = blank(0.09), long = 0.026;
  const blades = make(long, t => random.noise() * rise(t, 0.018) * rise(long - t, 0.003));
  add(out, filter(filter(blades, "high", 2600), "low", t => 4000 + 90000 * t), 0, 0.7);
  return add(out, ring(0.05, [[hz, 0.009, 1], [hz * 1.49, 0.006, 0.8, 1], [hz * 0.634, 0.008, 0.6, 2]]), long, 0.8);
}

/** It went by, close enough for a haircut: an arrow whistles past as in an old film, and a tuft comes off. */
function dodge(random, i) {
  const long = 0.2, near = t => (t - 0.06) / 0.034, tone = turning(), out = blank(0.34);
  add(out, make(long, t => {
    const p = tone((1900 + 90 * i) * (1 - 0.34 * Math.tanh(near(t) * 0.8)) * (1 + 0.012 * random.noise()));
    return (Math.sin(p) + 0.3 * Math.sin(2 * p + 1) + 0.18 * Math.sin(3 * p)) * (1 + 0.5 * random.noise())
      * rise(t, 0.012) * rise(long - t, 0.05) * mix(1, 0.7, Math.min(1, near(t) ** 2 / 14));
  }), 0, 0.7);
  return add(out, snip(random, 4300 + 250 * i), 0.15, 0.9);
}

/** Rock too hard to dig: a dry crack, and what's left of the shot hops off it once. */
function knock(random, i) {
  const out = blank(0.14), hz = [1240, 1080, 1420][i];
  const stone = (hz, tau) => ring(0.06, [[hz, tau, 1], [hz * 1.43, tau * 0.8, 0.8, 1], [hz * 2.17, tau * 0.6, 0.7, 2], [hz * 0.36, tau * 1.5, 0.8], [hz * 3.3, tau * 0.4, 0.5, 3]]);
  add(out, stone(hz, 0.005));
  add(out, crack(random, { low: 2000, high: 4600, tau: 0.0045, click: 0.5 }), 0, 1.3);
  add(out, stone(hz * 1.35, 0.0045), 0.045, 0.8);
  return add(out, crack(random, { low: 2200, high: 5200, tau: 0.003, click: 0.2 }), 0.045, 0.8);
}

// --- Holes ---

/** A crumb of earth. */
function crumb(random, hz) {
  const tau = random.between(0.0008, 0.0024);
  return filter(make(tau * 7, t => random.noise() * fall(t, tau)), "band", hz, 1.4);
}

/** A shovel going into gravel: so many crumbs at once that they're one crunch, thinning out as it stops. */
function crunch(random, seconds, low) {
  const out = blank(seconds + 0.02), thin = seconds / 2;
  for (let at = 0; at < seconds; at += random.wait(1 / (90 + 1700 * fall(at, thin)))) {
    const bit = crumb(random, random.octaves(low, 4200 * mix(0.6, 1, fall(at, thin * 1.5))));
    add(out, bit, at, random.between(1.1, 2.2) * mix(0.35, 1, fall(at, thin * 2)));
  }
  return out;
}

/** A lump of earth lands and falls apart. */
function lump(random, hz) {
  const out = blank(0.1), air = new Filter();
  add(out, ring(0.06, [[hz, 0.011, 1, random() * TAU], [hz * 1.62, 0.0077, 0.6, random() * TAU], [hz * 2.7, 0.0044, 0.4, random() * TAU]]));
  add(out, make(0.045, t => air.step(random.noise(), 1560 + 1040 * fall(t, 0.01), 0.9).band * rise(t, 0.0005) * fall(t, 0.0085)), 0, 1.5);
  for (let k = 0; k < 4; k++) add(out, crumb(random, random.octaves(1300, 4200)), 0.008 + 0.045 * random(), random.between(0.45, 1));
  return out;
}

// The bigger the hole, the deeper it goes off and the more comes down after it. That can be counted by ear. The big one's
// thump is pushed until it growls, or a laptop would play it quieter than the small one.
const HOLES = {
  small: { long: 0.05, floor: 120, deep: 0.25, push: 2.6, crumbs: 900, hz: [520, 900], falls: [0.085, 0.15] },
  usual: { long: 0.075, floor: 88, deep: 0.35, push: 2.6, crumbs: 900, hz: [420, 760], falls: [0.1, 0.16, 0.225, 0.3] },
  big: { long: 0.13, floor: 74, deep: 0.22, push: 9, crumbs: 420, hz: [300, 560], falls: [0.14, 0.195, 0.255, 0.32, 0.39, 0.47] },
};

/** Soft rock: the shot goes off inside it, and lumps of it come down. */
const dig = size => function (random, i) {
  const { long, floor, deep, push, crumbs, hz, falls } = HOLES[size], out = blank(falls.at(-1) + 0.12);
  add(out, thump(long * 2.2, { floor: floor + 5 * i, drop: floor * 2.6, sag: 24, hold: long * 0.1, tau: long * 0.42, push }), 0, deep);
  add(out, crunch(random, long, crumbs));
  falls.forEach((at, k) => {
    const piece = lump(random, random.octaves(...hz) * (k % 2 ? 0.8 : 1.15));
    add(out, piece, at + random.between(-0.012, 0.012), random.between(0.85, 1) * (1 - 0.06 * k));
  });
  return filter(out, "low", 9500);
};

export default [
  ...takes("guard", 3, guard, { dull: true }), ...takes("perfect", 2, perfect), ...takes("break", 2, broken), ...takes("dodge", 3, dodge),
  ...takes("knock", 3, knock), ...Object.keys(HOLES).flatMap(size => takes(`dig_${size}`, 3, dig(size), { dull: true })),
];
