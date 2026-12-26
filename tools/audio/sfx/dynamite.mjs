// Dynamite. The rock it's stuck to is about to sneeze, and then the whole canyon hears it.
import { Filter, RATE, TAU, add, blank, drive, fall, filter, make, mix, pair, place, rise, scale, sum } from "../dsp.mjs";
import { crack, lump, takes, thump } from "../parts.mjs";
import { shake, throat } from "../voices.mjs";

// How long a cord burns, and how often it beats on the way: Blast in game/blast.gd and the ring that's drawn round it.
const FUSE = 0.76, BEATS = 5;
const low = k => FUSE * Math.sqrt(k / BEATS), high = k => FUSE * Math.sqrt((k + 0.5) / BEATS);

/** The cord spits, and the rock it's stuck to is about to sneeze: aah, ah, ah, ah, ah... */
function fuse(random, i) {
  const out = blank(FUSE), spit = new Filter(), flare = new Filter(), wobble = shake(random, 45);
  add(out, make(0.09, t => flare.step(random.noise(), mix(2400, 6200, t / 0.09), 0.9).band * (0.55 + 0.45 * Math.sin(TAU * 130 * t)) * rise(t, 0.002) * rise(0.09 - t, 0.05)), 0, 1.1);
  add(out, make(FUSE, t => spit.step(random.noise(), mix(5200, 7400, t / FUSE), 0.8).band * mix(0.3, 0.5, t / FUSE) * (0.6 + 0.7 * Math.abs(wobble())) * rise(t, 0.03) * rise(FUSE - t, 0.004)), 0, 0.7);
  for (let k = 0; k < BEATS; k++) {
    // Drawn in, so it swells and stops short, and every breath starts higher than the last one ended.
    const from = low(k) + 0.004, long = low(k + 1) - from - 0.004, top = high(k) - from, up = 1.13 ** k * (1 + 0.03 * i);
    const swell = t => (t < top ? (t / top) ** 1.6 : fall(t - top, 0.02)) * rise(long - t, 0.006), open = t => mix(0.8, 1.15, Math.min(1, t / top)) * up;
    const lips = [1, 2, 3].map(() => new Filter());
    add(out, make(long, t => {
      const x = random.noise();
      return (lips[0].step(x, 820 * open(t), 5).band + 0.95 * lips[1].step(x, 1560 * open(t), 6).band + 0.7 * lips[2].step(x, 2900 * open(t), 6).band) * swell(t);
    }), from, mix(1.5, 2.6, k / 4));
    add(out, throat(random, long, t => 310 * open(t) ** 1.5, [[820 * up, 5, 1], [1560 * up, 6, 0.9], [2900 * up, 6, 0.5]], { gain: swell, width: 0.3, jitter: 0.05, breath: 0.8 }), from, mix(0.9, 1.7, k / 4));
  }
  return out;
}

/** TCH-CHOO! The ground jumps, everything that was in the way comes out, and the far walls catch it too. */
function blast(random, i) {
  const both = pair(1.5), roll = new Filter(), belly = new Filter(), hole = new Filter(), spray = new Filter(), rocks = new Filter(), churn = shake(random, 24), tumble = shake(random, 17), long = 0.8;
  const drop = t => fall(t, 0.08);
  const boom = drive(make(long, t => {
    const x = random.noise();
    return (roll.step(x, 260 + 5200 * fall(t, 0.035) + 3200 * fall(t, 0.2), 0.7).low + 0.8 * belly.step(x, 170, 0.8).band) * (0.8 + 0.55 * churn()) * rise(t, 0.0015) * (t < 0.07 ? 1 : fall(t - 0.07, 0.24)) * rise(long - t, 0.1);
  }), 3.2, 0.35);
  // The bang leaves a hole where the nose is, or nobody would hear that it's a sneeze.
  const bang = sum(
    boom.map((x, n) => { const t = n / RATE; return x - 1.3 * (1 - 0.6 * rise(t - 0.12, 0.15)) * hole.step(x, 860 + 1200 * drop(t), 1.1).band; }),
    // It has a mouth, and a chest as big as the hill.
    scale(throat(random, 0.7, t => 150 * (1 - 0.55 * rise(t, 0.5)), [[430, 3, 1], [860, 4, 0.8], [2400, 5, 0.25]], { gain: t => rise(t - 0.02, 0.03) * fall(Math.max(0, t - 0.1), 0.26) * rise(0.7 - t, 0.1), rough: () => 0.4, width: 0.16, jitter: 0.09, breath: 0.6 }), 3.3),
  );
  place(both, crack(random, { low: 700, high: 9500, tau: 0.007, click: 1 }), 0, 1.25);
  place(both, thump(0.4, { floor: 41 + 2 * i, drop: 250, sag: 52, hold: 0.045, tau: 0.085, push: 3.4, lean: 0.5 }), 0, 0.75);
  place(both, make(0.16, t => spray.step(random.noise(), mix(4600, 2300, t / 0.16), 0.7).band * rise(t, 0.004) * (t < 0.045 ? 1 : fall(t - 0.045, 0.022))), 0.004, 1.5);
  place(both, bang, 0, 0.8);
  // A nose as long as a tunnel, and what comes down it falls from 2400 Hz to 740.
  const nose = t => 740 + 1660 * drop(t);
  place(both, drive(throat(random, 0.6, t => 440 * (0.5 + 0.5 * fall(t, 0.16)) * (1 + 0.04 * i), [[t => 0.42 * nose(t), 4, 0.7], [nose, 6, 2.2], [t => 1.95 * nose(t), 8, 0.7]], {
    gain: t => rise(t, 0.006) * (t < 0.07 ? 1 : fall(t - 0.07, 0.22)) * rise(0.6 - t, 0.12), rough: () => 0.1, jitter: 0.03, breath: 0.6,
  }), 2.2, 0.2), 0.004, 6);
  // Whatever it threw out rolls down the slope, while the walls pass it on.
  place(both, make(0.75, t => rocks.step(random.noise(), mix(1500, 700, rise(t, 0.6)), 0.9).band * Math.max(0, 0.45 + 0.9 * tumble()) * rise(t - 0.06, 0.08) * fall(Math.max(0, t - 0.16), 0.24) * rise(0.75 - t, 0.1)), 0, 1.6);
  for (const [k, at] of [0.25, 0.5, 0.75].entries()) {
    place(both, filter(filter(bang.slice(0, Math.round(0.4 * RATE)), "low", 3300 * 0.6 ** k, 0.7), "high", 150), at + 0.012 * i, 0.82 * 0.6 ** k, [-0.75, 0.8, -0.5][k]);
  }
  // Clods come down when it's nearly over.
  for (let k = 0; k < 5; k++) place(both, lump(random, { low: 220, high: 1900, count: 7, tau: 0.02 }), 0.56 + 0.12 * k + 0.05 * random(), 0.4 * 0.86 ** k, random.noise() * 0.8);
  return both;
}

export default [
  ...takes("fuse", 2, fuse, { dull: true }),
  ...[0, 1].map(i => ({ name: `blast_${i + 1}`, make: random => blast(random, i), dull: true })),
];
