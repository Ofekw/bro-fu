// The gong that a prize for the whole arena waits in. Notes come from E F# G# A B C#, which the soundtrack always has room for.
import { TAU, add, blank, drive, fall, make, mix, ring, rise, samples, shape, tape } from "../dsp.mjs";

/** A Beijing opera gong, struck with the edge of a slat. A small one slides up as it rings and a big one slides down. */
function gong(random, hz, { slide, settle, long, tau, splash }) {
  const out = blank(long + 0.1), modes = [[hz, tau, 1], [hz * 1.004, tau * 0.8, 0.5]];
  for (const [i, ratio] of [1.53, 2.02, 2.47, 2.71, 3.16, 3.58, 4.21, 4.9, 5.7].entries()) {
    modes.push([hz * ratio * random.between(0.99, 1.01), tau / (1 + 0.5 * (ratio - 1)), random.between(0.5, 0.8) * 0.88 ** i, random() * TAU]);
  }
  add(out, ring(long, modes));
  // The blow spreads up into a splash of high notes a moment after it lands.
  const high = [];
  for (let k = 0; k < 60; k++) high.push([random.octaves(2300, 8200), tau * random.between(0.12, 0.4), random.between(0.03, 0.12), random() * TAU]);
  add(out, shape(ring(long, high), t => rise(t, 0.012)), 0, splash);
  const slid = tape(drive(out, 1.4), t => 1 + slide * fall(t, settle), long);
  add(slid, make(0.006, t => random.noise() * fall(t, 0.0011)), 0, 0.8);
  return [shape(slid, t => rise(long - t, long * 0.4))];
}

/** The roll that brings a fighter on stage: a hand on the gong, quicker and louder until the prize is ready. */
function swell(random) {
  const long = 1.2, out = blank(long + 0.1), hz = 493.88;
  for (let at = 0.02, gap = 0.17; at < long - 0.03; at += gap, gap = Math.max(0.036, gap * 0.87)) {
    const tap = ring(0.09, [[hz, 0.022, 1], [hz * 1.53, 0.016, 0.8, 1], [hz * 2.47, 0.011, 0.8, 2], [hz * 3.58, 0.008, 0.7, 3], [hz * 5.7, 0.005, 0.6, 4]]);
    add(tap, make(0.004, t => random.noise() * fall(t, 0.0008)), 0, 0.7);
    add(out, tap, at, mix(0.16, 1, (at / long) ** 1.7) * random.between(0.85, 1.1));
  }
  return [out.slice(0, samples(long))];
}

// `dull` clips have nothing much above 10 kHz, so half the sample rate, and half the download, will do.
const clip = (name, make, extra) => ({ name: `${name}_1`, make, ...extra });
const dull = true;

export default [
  clip("gong_world", random => gong(random, 493.88, { slide: 0.19, settle: 0.17, long: 1.5, tau: 0.42, splash: 1.5 })),
  clip("swell", swell, { dull }),
];
