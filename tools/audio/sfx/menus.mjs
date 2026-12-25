// The menus are cut into the canyon wall, so everything in them is stone: pebbles for moving about, slabs
// for anything that commits you. They're all shorter than a word, because you hear them while reading.
import { add, blank, clamp, drive, fall, Filter, hertz, make, mix, pair, pink, place, ring, rise, shape } from "../dsp.mjs";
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

/** A block of the wall shifts and settles. A page is a dozen of these, so each is hardly anything. */
function block(random, i) {
  const out = blank(0.12), slide = 0.035, hz = [410, 355, 470, 320, 530][i];
  add(out, drag(random, slide, t => Math.sin(Math.PI * t / slide), { low: 380, high: 1300 }), 0, 0.5);
  add(out, stone(random, hz, { tau: 0.012, long: 0.09 }), slide * 0.7, 1);
  return add(out, snaps(random, { count: 4, spread: 0.05, low: 1500, high: 3800, dry: 0.002 }), slide, 0.16);
}

// How the columns on the results page come up: see STEP and _height() in game/ui/podium.gd.
const STEP = 0.17, SHOVE = 0.7 * STEP;

/**
 * Columns of rock grind up out of the ledge. The caps come first, then a band at a time, each a little higher:
 * they climb the chord the fanfare is about to land on. Only the last one locks with a knock. The others would
 * be a hair off the fanfare's beat. Stereo.
 */
function columns(random) {
  const out = pair(5 * STEP + 0.12), chord = [64, 68, 71, 76];
  for (let i = 0; i < 5; i++) {
    const at = i * STEP, near = mix(0.55, 1, i / 4), grit = pink(random), deep = new Filter();
    const shove = t => Math.sin(Math.PI * clamp(t / SHOVE, 0, 1)) ** 0.7;
    for (const side of [-1, 1]) place(out, drag(random, SHOVE, t => shove(t) * mix(0.5, 0.8, i / 4), { low: 300, high: 1250 }), at, 0.9 * near, side * 0.6);
    place(out, make(SHOVE, t => deep.step(grit(), 95 + 14 * i, 1.2).band * shove(t)), at, 2.2 * near, 0);
    if (!i) continue;
    const last = i === 4, side = i % 2 ? -1 : 1;
    // A band that isn't the last sings while it slides and is already fading when it stops.
    const sings = ring(SHOVE * 1.5, [[hertz(chord[i - 1]), 1, 0.5], [2 * hertz(chord[i - 1]), 1, 0.2]]);
    place(out, shape(sings, t => Math.sin(Math.PI * clamp(t / (SHOVE * 1.5), 0, 1)) ** 2), at, 0.36 * near, side * 0.35);
    if (!last) continue;
    place(out, stone(random, hertz(chord[3]), { tau: 0.03, long: 0.2 }), at + SHOVE, 0.55, side * 0.35);
    place(out, thump(0.12, { floor: 74, drop: 80, sag: 16, hold: 0.004, tau: 0.03, push: 2.4 }), at + SHOVE, 0.32, 0);
    place(out, snaps(random, { count: 7, spread: 0.08, low: 1500, high: 4600, dry: 0.002 }), at + SHOVE + 0.004, 0.22, side * -0.5);
  }
  return out.map(side => drive(side, 1.6));
}

const dull = true;

export default [
  ...takes("menu_tap", 3, tap, { dull }), ...takes("menu_press", 2, press, { dull }), ...takes("menu_back", 1, back, { dull }), ...takes("menu_flip", 1, flip, { dull }),
  ...takes("stone", 5, block, { dull }), { name: "columns_1", make: columns, dull },
  ...takes("menu_no", 1, stuck, { dull }), ...takes("menu_join", 1, join, { dull }), ...takes("menu_pause", 1, random => mill(random, false), { dull }), ...takes("menu_play", 1, random => mill(random, true), { dull }),
];