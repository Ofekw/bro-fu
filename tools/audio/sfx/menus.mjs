// The menus are cut into the canyon wall, so everything in them is stone: pebbles for moving about, slabs
// for anything that commits you. They're all shorter than a word, because you hear them while reading.
import { add, blank, clamp, fall, Filter, make, mix, ring, rise, shape } from "../dsp.mjs";
import { slap, snaps, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";

/** A stone the size of a fist or smaller, knocked against another one. */
function stone(random, hz, { tau = 0.006, long = 0.06 } = {}) {
  const out = ring(long, [[hz, tau, 1], [hz * 1.47, tau * 0.7, 0.8, 1], [hz * 2.09, tau * 0.55, 0.55, 2], [hz * 2.83, tau * 0.4, 0.4, 3]]);
  return add(out, make(0.004, t => random.noise() * fall(t, 0.0006)), 0, 0.7);
}

/** Stone dragged over stone. `where` says how fast it's going, 0 to 1, at a time in seconds. */
function drag(random, seconds, where, { low = 420, high = 1500 } = {}) {
  const grit = shake(random, 300), body = new Filter(), edge = new Filter();
  return make(seconds, t => {
    const fast = where(t), x = random.noise() * (0.35 + Math.abs(grit()));
    return (body.step(x, mix(low, high, fast), 1.1).band + 0.5 * edge.step(x, mix(low, high, fast) * 2.7, 1.3).band) * fast ** 0.8;
  });
}

/** Tick. A pebble moves over one. */
function tap(random, i) {
  const out = blank(0.07), hz = 1750 + 140 * i;
  add(out, stone(random, hz));
  return add(out, stone(random, hz * 1.19, { tau: 0.004 }), 0.011, 0.45);
}

/** A slab goes home in its slot, and there's no taking it back. */
function press(random, i) {
  const out = blank(0.2), slide = 0.055;
  add(out, drag(random, slide, t => (t / slide) ** 0.5), 0, 0.7);
  add(out, stone(random, 395 + 18 * i, { tau: 0.02, long: 0.14 }), slide, 1);
  add(out, stone(random, 640 + 25 * i, { tau: 0.012, long: 0.1 }), slide, 0.6);
  add(out, thump(0.13, { floor: 96, drop: 90, sag: 20, hold: 0.004, tau: 0.026, push: 2.6 }), slide, 0.3);
  return add(out, snaps(random, { count: 6, spread: 0.06, low: 1600, high: 4200, dry: 0.002 }), slide + 0.01, 0.2);
}

/** The same slab, sliding back out. */
function back(random) {
  const out = blank(0.17), slide = 0.13;
  add(out, stone(random, 610, { tau: 0.009 }), 0, 0.8);
  return add(out, drag(random, slide, t => 1 - t / slide, { low: 300, high: 1100 }), 0.008, 0.9);
}

/** A stone lever goes over: click, clack. */
function flip(random) {
  const out = blank(0.12);
  add(out, stone(random, 1250, { tau: 0.004 }), 0, 0.6);
  return add(out, stone(random, 780, { tau: 0.012 }), 0.055, 1);
}

/** Two good shoves, and it hasn't moved. */
function stuck(random) {
  const out = blank(0.24);
  for (const [at, long, gain] of [[0, 0.075, 0.85], [0.115, 0.095, 1]]) {
    for (let when = 0; when < long; when += 1 / random.between(74, 92)) {
      add(out, stone(random, 265, { tau: 0.007, long: 0.04 }), at + when, gain * Math.sin(Math.PI * clamp((when + 0.008) / (long + 0.012), 0, 1)));
    }
  }
  return out;
}

/** Somebody drops into their seat, and the dust jumps. */
function join(random) {
  const out = blank(0.26), dust = new Filter();
  add(out, thump(0.2, { floor: 84, drop: 130, sag: 30, hold: 0.008, tau: 0.04, push: 2.6 }), 0, 0.35);
  add(out, slap(random, { low: 260, high: 2600, tau: 0.01 }), 0, 0.9);
  add(out, stone(random, 430, { tau: 0.026, long: 0.16 }), 0, 1.2);
  return add(out, make(0.23, t => dust.step(random.noise(), 2100 - 4200 * t, 0.8).band * rise(t, 0.03) * fall(t, 0.06) * rise(0.23 - t, 0.05)), 0.012, 0.35);
}

/** A millstone grinds to a halt. `off` is the other way round: somebody gives it a push. */
function mill(random, off) {
  const long = 0.24, out = blank(long + 0.06), pace = t => off ? rise(t, long) : 1 - rise(t, long);
  add(out, drag(random, long, t => 0.9 * pace(t), { low: 220, high: 1000 }), 0, 0.8);
  for (let at = 0.004; at < long;) {
    const now = pace(at);
    if (now > 0.06) add(out, stone(random, mix(330, 560, now), { tau: 0.008, long: 0.05 }), at, 0.25 + 0.6 * now);
    at += 1 / mix(9, 34, now);
  }
  return shape(out, t => rise(long + 0.06 - t, 0.03));
}

const dull = true;

export default [
  ...takes("menu_tap", 3, tap, { dull }), ...takes("menu_press", 2, press, { dull }), ...takes("menu_back", 1, back, { dull }), ...takes("menu_flip", 1, flip, { dull }),
  ...takes("menu_no", 1, stuck, { dull }), ...takes("menu_join", 1, join, { dull }), ...takes("menu_pause", 1, random => mill(random, false), { dull }), ...takes("menu_play", 1, random => mill(random, true), { dull }),
];