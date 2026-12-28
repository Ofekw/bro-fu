// HOOK is a fishing rod, and you're the fish. You cast, something bites, and off you go along your own line: zip, and the bell
// at the end of it rings like the one at the fair. Or the line snaps, and you have nothing but a story about how big it was.
// Whoever stands in your way is a set of pins.
import { add, blank, fall, Filter, make, mix, place, ring, rise, saw, turning } from "../dsp.mjs";
import { crack, slap, takes, thump } from "../parts.mjs";
import { along } from "../voices.mjs";
import { opened, POP } from "./perks.mjs";
import { air } from "./swords.mjs";

/** A reel clicks past its teeth, this many a second. The faster it spins, the higher they sound, and `climb` says by how much. */
function reel(random, seconds, speed, loud = () => 1, climb = 0.35) {
  const out = blank(seconds + 0.03);
  for (let at = 0; at < seconds; at += random.between(0.94, 1.06) / speed(at)) {
    const up = (speed(at) / 60) ** climb;
    add(out, ring(0.022, [[1480 * up, 0.0034, 1], [2790 * up, 0.0024, 0.8, 1], [5170 * up, 0.0012, 0.6, 2]]), at, loud(at) * random.between(0.75, 1));
    add(out, crack(random, { low: 2600, high: 9000, tau: 0.0006, click: 0.2 }), at, loud(at) * 0.5);
  }
  return out;
}

/** The little bell on the tip of the rod, when something tugs at the line. */
function jingle(random, strikes) {
  const out = blank(0.5);
  for (const [at, gain, up = 1] of strikes) {
    add(out, ring(0.3, [[2349 * up, 0.075, 0.7], [2368 * up, 0.06, 0.4, 1], [5050 * up, 0.045, 1, 2], [8100 * up, 0.02, 0.6, 3]]), at, gain);
    add(out, crack(random, { low: 4200, high: 12000, tau: 0.0007, click: 0 }), at, 0.6 * gain);
  }
  return out;
}

/** A line under strain is plucked, and its note goes where the strain goes. */
function pluck(seconds, hz, tau) {
  const wave = turning();
  return make(seconds, t => {
    const p = wave(hz(t));
    return (Math.sin(p) + 0.7 * Math.sin(2 * p) * fall(t, tau * 0.7) + 0.6 * Math.sin(3 * p) * fall(t, tau * 0.45) + 0.4 * Math.sin(5 * p) * fall(t, tau * 0.25)) * fall(t, tau) * rise(t, 0.0012);
  });
}

/** Out goes the line, the float plops into the water, and there: a bite. */
function cast(random) {
  const out = opened(random, 1.15);
  const runs = 0.4, lands = POP + 0.13 + runs;
  place(out, air(random, { low: 500, high: 5200, q: 1.3, fast: 0.045, after: 0.03 }), POP, 1.3, -0.5);
  place(out, reel(random, runs, t => mix(150, 38, rise(t, runs)), t => 0.35 + 0.65 * fall(t, 0.2)), POP + 0.11, 0.9, 0.1);
  place(out, plop(random), lands, 1.5, 0.45);
  place(out, jingle(random, [[0, 0.8], [0.075, 1], [0.19, 0.7], [0.255, 0.9]]), lands + 0.2, 0.75, -0.2);
  return out;
}

/** Something small and round goes into deep water. */
function plop(random) {
  const out = blank(0.24), wave = turning();
  add(out, slap(random, { low: 500, high: 3600, tau: 0.004 }), 0, 0.35);
  add(out, make(0.2, t => Math.sin(wave(mix(270, 980, rise(t, 0.085) ** 1.6))) * rise(t, 0.012) * fall(Math.max(0, t - 0.03), 0.034)), 0.012, 1);
  return add(out, make(0.09, t => Math.sin(turning2(t)) * rise(t, 0.004) * fall(t, 0.016)), 0.115, 0.4);
}
const turning2 = t => 2 * Math.PI * (900 * t + 5200 * t * t);

/** Yoink! A string is plucked and pulled up two octaves, through a mouth that goes the way the word does. */
function yoink(up) {
  const wave = saw(), one = new Filter(), two = new Filter();
  const hz = along([[0, 165], [0.01, 180], [0.06, 560], [0.13, 640]]);
  const low = along([[0, 320], [0.016, 540], [0.055, 400], [0.13, 340]]), high = along([[0, 2000], [0.016, 860], [0.06, 2050], [0.13, 2400]]);
  return make(0.13, t => {
    const x = wave(up * hz(t));
    return (one.step(x, low(t), 3.5).band * 1.2 + two.step(x, high(t), 5).band * 1.3 + 0.16 * x)
      * rise(t, 0.002) * fall(Math.max(0, t - 0.05), 0.024) * rise(0.13 - t, 0.02);
  });
}

/** Clank! Two claws of iron snap shut on something hard, one right after the other. */
function claws(random, up) {
  const out = blank(0.2);
  for (const [at, gain, high] of [[0, 1, 1], [0.021, 0.8, 1.26]]) {
    const hz = up * high;
    add(out, ring(0.15, [[640 * hz, 0.042, 1], [1090 * hz, 0.038, 1, 1], [1730 * hz, 0.032, 1, 2], [2870 * hz, 0.024, 0.9, 1], [4390 * hz, 0.014, 0.7]]), at, gain);
    add(out, crack(random, { low: 1200, high: 7600, tau: 0.0022, click: 0.9 }), at, 1.3 * gain);
  }
  return out;
}

/** It bites! They're yanked off their feet, and that's over in no time: some are there after a tenth of a second. */
function bites(random, i) {
  const out = blank(0.3), up = [1, 1.12][i];
  add(out, claws(random, up), 0, 1.1);
  return add(out, yoink(up), 0.045, 0.6);
}

/** Zip! That's how fast they go: from less than half to full speed in a fifth of a second. See PULLS in perks.gd. */
const pace = t => Math.min(1, 0.41 + 3 * t);

/** The reel winds them in, tooth by tooth and faster and faster, and the air goes past their ears. It leaves the bite the first
 *  moment to itself. */
function reels(random) {
  const long = 0.62, wind = new Filter(), deep = new Filter();
  const out = blank(long), comes = t => mix(0.2, 1, Math.min(1, t / 0.1) ** 1.5);
  add(out, reel(random, long - 0.03, t => mix(34, 120, rise(t, 0.4)), t => mix(0.5, 1, comes(t)) * rise(long - 0.03 - t, 0.05), 0.5), 0, 1.6);
  return add(out, make(long, t => {
    const s = pace(t), x = random.noise();
    return (wind.step(x, mix(380, 1700, s ** 1.6), 1.6).band + 0.9 * deep.step(x, mix(190, 520, s), 1.2).band) * mix(0.7, 1, s) * comes(t) * rise(t, 0.004) * rise(long - t, 0.05);
  }), 0, 0.7);
}

/** Ding! The bell at the end of the line, as when somebody hits the thing at the fair hard enough. The end of the line flicks
 *  round behind them. */
function arrives(random, i) {
  const out = blank(0.42), up = [1.1225, 1.0][i];
  add(out, ring(0.4, [[2349 * up, 0.095, 0.9], [2371 * up, 0.075, 0.5, 1], [5050 * up, 0.05, 1, 2], [8100 * up, 0.02, 0.6, 3], [1175 * up, 0.03, 0.5, 1]]), 0, 1);
  add(out, crack(random, { low: 2200, high: 9000, tau: 0.0012, click: 0.4 }), 0, 0.9);
  return add(out, air(random, { low: 1400, high: 7600, q: 1.8, fast: 0.022, after: 0.018 }), 0.045, 0.5);
}

/** One pin: hollow wood with a hard skin. */
const pin = up => ring(0.09, [[590 * up, 0.013, 1], [1140 * up, 0.010, 0.9, 1], [1870 * up, 0.007, 0.8, 2], [3020 * up, 0.004, 0.6, 1], [4650 * up, 0.002, 0.4]]);

/** Strike! All of them at once, and then they knock each other over. */
function strike(random, i) {
  const out = blank(0.55);
  add(out, thump(0.16, { floor: 92, drop: 210, sag: 40, hold: 0.006, tau: 0.026 }), 0, 0.7);
  add(out, crack(random, { low: 900, high: 6800, tau: 0.003, click: 0.8 }), 0, 1.5);
  for (const [at, up] of [[0, 1], [0.0025, 1.17], [0.006, 0.88], [0.011, 1.34]]) add(out, pin(up * [1, 1.06][i]), at, 1);
  for (let at = 0.03, gap = 0.011; at < 0.42; at += gap * random.between(0.6, 1.4), gap *= 1.17) {
    const loud = fall(at, 0.17) * random.between(0.5, 1);
    add(out, pin(random.between(0.84, 1.5)), at, 0.75 * loud);
    add(out, crack(random, { low: 1500, high: 6000, tau: 0.001, click: 0.2 }), at, 0.5 * loud);
  }
  return out;
}

/** Snap! The line lets go with a crack, what's left of it twangs and flaps, and the reel spins out. */
function snapped(random, i) {
  const out = blank(0.5), up = [1, 1.08][i];
  add(out, crack(random, { low: 1100, high: 9500, tau: 0.0036, click: 1 }), 0, 2.4);
  add(out, crack(random, { low: 1700, high: 12000, tau: 0.0018, click: 0.6 }), 0.006, 1.3);
  add(out, pluck(0.2, t => up * 330 * (1 + 1.3 * fall(t, 0.028) + 0.16 * Math.sin(2 * Math.PI * 23 * t)), 0.05), 0.002, 0.9);
  for (let n = 0, at = 0.06; n < 4; at += 0.042 * 1.25 ** n++) add(out, slap(random, { low: 420, high: 3200, tau: 0.006 }), at, 0.75 * 0.72 ** n);
  return add(out, reel(random, 0.36, t => mix(95, 9, rise(t, 0.36)), t => fall(t, 0.16)), 0.05, 0.55);
}

export default [
  { name: "perk_hook_1", make: cast, dull: true },
  ...takes("hook", 2, bites, { dull: true }), ...takes("reel", 1, reels, { dull: true }),
  ...takes("hook_home", 2, arrives, { dull: true }), ...takes("hook_lost", 2, snapped, { dull: true }),
  ...takes("strike", 2, strike, { dull: true }),
];