// What became of a shot. Someone swallowed it, dodged it or lost a shield to it, or it hit rock. Each has
// its own material, so players know which without having to look: wood, air, gold and stone.
import { TAU, add, blank, drive, fall, filter, Filter, make, ring, rise, scale, shape, turning } from "../dsp.mjs";
import { crack, lump, snaps, takes, thump } from "../parts.mjs";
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

/** A perfect block: the staff again, sharper, and two gold notes climbing out of it. */
function perfect(random, i) {
  const out = blank(0.62);
  add(out, staff(random, 1120 + 60 * i));
  add(out, crack(random, { low: 1800, high: 9000, tau: 0.002, click: 0.6 }), 0, 0.7);
  add(out, gold(random, 0.5, 1318.51, { long: 0.13 }), 0.016, 0.32);
  return add(out, gold(random, 0.5, 1975.53, { long: 0.17 }), 0.092, 0.36);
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

/** It went by, close enough to feel it. "Nneeeow": everything about it drops as it passes. */
function dodge(random, i) {
  const long = 0.3, near = t => (t - 0.085) / 0.034, one = new Filter(), two = new Filter(), buzz = turning();
  return make(long, t => {
    const x = random.noise(), hz = (1650 + 180 * i) * (1 - 0.36 * Math.tanh(near(t) * 0.7)), p = buzz(hz / 2);
    const hum = Math.sin(p) + 0.8 * Math.sin(2 * p + 1) + 0.5 * Math.sin(3 * p) + 0.35 * Math.sin(4 * p + 2);
    return (one.step(x, hz, 4).band * 1.5 + two.step(x, hz * 2.3, 2.5).band * 0.5 + 0.34 * hum * (1 + 0.7 * x)) / (1 + near(t) ** 2) * rise(t, 0.008) * rise(long - t, 0.12);
  });
}

/** Rock too hard to dig: a dry crack, a short stony knock, and that's the end of it. */
function knock(random, i) {
  const out = blank(0.14), hz = [1240, 1080, 1420][i];
  add(out, ring(0.08, [[hz, 0.005, 1], [hz * 1.43, 0.004, 0.8, 1], [hz * 2.17, 0.003, 0.7, 2], [hz * 0.36, 0.008, 0.8], [hz * 3.3, 0.002, 0.5, 3]]));
  add(out, crack(random, { low: 2000, high: 4600, tau: 0.0045, click: 0.5 }), 0, 1.3);
  return add(out, snaps(random, { count: 4, spread: 0.05, low: 1600, high: 4200, dry: 0.002 }), 0.012, 0.35);
}

/** Soft rock: the shot goes off inside it, the earth jumps, and loose stones run down. */
function dig(random, i) {
  const out = blank(0.6), earth = new Filter();
  add(out, thump(0.2, { floor: 68 + 5 * i, drop: 260, sag: 30, hold: 0.006, tau: 0.026, push: 2.8 }), 0, 0.4);
  add(out, make(0.3, t => earth.step(random.noise(), 520 + 3400 * fall(t, 0.024) + 700 * fall(t, 0.1), 0.9).low
    * (fall(t, 0.026) + 0.4 * fall(t, 0.09)) * rise(t, 0.0008)), 0, 1.6);
  add(out, lump(random, { low: 300, high: 2400, count: 9, tau: 0.01 }), 0, 0.75);
  // Each stone knocks two or three times on its way down.
  for (let k = 0; k < 11; k++) {
    const hz = random.octaves(620, 2900), tau = random.between(0.0025, 0.005);
    const stone = add(ring(0.04, [[hz, tau, 1, random() * TAU], [hz * 1.58, tau * 0.7, 0.7, random() * TAU], [hz * 2.6, tau * 0.4, 0.5, random() * TAU]]),
      make(0.003, t => random.noise() * fall(t, 0.0006)), 0, 0.5);
    let at = 0.05 + 0.3 * (k / 11) + 0.04 * random(), loud = random.between(0.45, 0.85) * (1 - 0.05 * k);
    for (let bounce = 0, wait = random.between(0.03, 0.055); bounce < 3 && at < 0.52; bounce++, at += wait, wait *= 0.7, loud *= 0.55) add(out, stone, at, loud);
  }
  return filter(out, "low", 9000);
}

export default [
  ...takes("guard", 3, guard, { dull: true }), ...takes("perfect", 2, perfect), ...takes("break", 2, broken), ...takes("dodge", 3, dodge, { dull: true }),
  ...takes("knock", 3, knock), ...takes("dig", 4, dig, { dull: true }),
];
