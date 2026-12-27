// How somebody died when it wasn't a blade, in half a second. A kill opens with the same blow and splatter every time, and then
// whatever did it gets the last word, a moment later and well underneath.
import { TAU, add, blank, drive, fall, Filter, filter, make, ring, rise } from "../dsp.mjs";
import { crack, snaps, thump } from "../parts.mjs";
import { throat } from "../voices.mjs";

/** Spikes: steel sliding out of steel, and the point going home. */
function spikes(random) {
  const out = blank(0.5), draw = 0.07, edge = new Filter();
  add(out, make(draw, t => edge.step(random.noise(), 2200 + 5200 * t / draw, 3).band * 2 * (t / draw) ** 1.6 * rise(draw - t, 0.002)));
  add(out, crack(random, { low: 1500, high: 8000, tau: 0.002, click: 1 }), draw, 1);
  return add(out, ring(0.4, [
    [1490, 0.05, 0.7, 1], [2210, 0.07, 1, 2], [3370, 0.06, 0.8, 3], [4730, 0.045, 0.6, 4], [6210, 0.03, 0.4, 5], [8050, 0.02, 0.3],
  ]), draw, 0.5);
}

/** The canyon walls close up: a slow crunch with rock grinding on rock. */
function walls(random) {
  const out = blank(0.6), long = 0.42, low = new Filter();
  add(out, thump(0.3, { floor: 62, drop: 150, sag: 26, hold: 0.03, tau: 0.045, push: 3 }), 0, 0.3);
  add(out, make(long, t => low.step(random.noise(), 1050 - 1100 * t, 1.2).band * (0.55 + 0.45 * Math.sin(TAU * (34 - 30 * t) * t)) * rise(t, 0.02) * rise(long - t, 0.2)), 0, 2.2);
  return drive(add(out, snaps(random, { count: 30, spread: 0.36, low: 520, high: 3000, dry: 0.004 }), 0, 1.3), 1.5, 0.15);
}

/** Blown up. What's left of them is black from head to foot, and coughs. */
function blast(random) {
  const out = blank(0.62);
  for (const [at, long, high, loud] of [[0, 0.17, 1, 1], [0.24, 0.24, 0.9, 0.8]]) {
    const burst = make(0.05, t => random.noise() * rise(t, 0.001) * fall(t, 0.012));
    const voice = throat(random, long, t => 215 * high * (1.25 - 0.5 * t / long), [[780 * high, 4, 1], [1450 * high, 5, 0.8], [2700 * high, 5, 0.5]], {
      gain: t => rise(t, 0.012) * fall(Math.max(0, t - 0.04), 0.055), width: 0.22, jitter: 0.12, breath: 1.6,
    });
    add(out, filter(burst, "band", 1700 * high, 0.6), at, 2.2 * loud);
    add(out, voice, at + 0.008, 3 * loud);
  }
  return drive(out, 1.5);
}

const clip = (name, build, options = {}) => ({ name: `how_${name}_1`, make: random => [build(random)], ...options });

export default [
  clip("spikes", spikes), clip("walls", walls, { dull: true }), clip("blast", blast, { dull: true }),
];
