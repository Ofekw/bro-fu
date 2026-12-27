// HOOK is a fishing rod. You cast, something bites, you reel it in, and it flops down at your feet. Or the line snaps, and you
// have nothing but a story about how big it was.
import { add, blank, fall, Filter, make, mix, place, ring, rise, saw, shape, turning } from "../dsp.mjs";
import { crack, slap, splat, takes, thump } from "../parts.mjs";
import { along } from "../voices.mjs";
import { opened, POP } from "./perks.mjs";
import { air } from "./swords.mjs";

/** A reel clicks past its teeth, this many a second. The faster it spins, the higher they sound. */
function reel(random, seconds, speed, loud = () => 1) {
  const out = blank(seconds + 0.03);
  for (let at = 0; at < seconds; at += random.between(0.94, 1.06) / speed(at)) {
    const up = (speed(at) / 60) ** 0.35;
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
  const hz = along([[0, 158], [0.03, 166], [0.15, 560], [0.27, 640]]);
  const low = along([[0, 320], [0.045, 540], [0.13, 400], [0.27, 340]]), high = along([[0, 2000], [0.045, 860], [0.14, 2050], [0.27, 2400]]);
  return make(0.27, t => {
    const x = wave(up * hz(t));
    return (one.step(x, low(t), 3.5).band * 1.2 + two.step(x, high(t), 5).band * 1.3 + 0.16 * x)
      * rise(t, 0.003) * fall(Math.max(0, t - 0.12), 0.045) * rise(0.27 - t, 0.03);
  });
}

/** It bites! They're yanked off their feet, and the bell on the rod goes mad. */
function bites(random, i) {
  const out = blank(0.5);
  add(out, yoink([1, 1.12][i]), 0, 1);
  add(out, crack(random, { low: 1200, high: 5200, tau: 0.002, click: 0.5 }), 0, 0.5);
  return add(out, jingle(random, [[0, 0.9], [0.055, 0.6, 1.02], [0.105, 0.75], [0.165, 0.45, 1.02], [0.215, 0.5]]), 0.02, 0.42);
}

const STILL = 0.05; // The picture stands still for that long when somebody loses their sword.

/** Reeled in, faster and faster, for as long as they hang on the line. That's a quarter of a second as a rule. */
function reels(random) {
  const long = 0.62;
  return add(blank(STILL + long), shape(reel(random, long - 0.03, t => mix(52, 150, rise(t, 0.24))), t => rise(long - t, 0.06)), STILL);
}

/** A fish on the planks: it flops down in front of them, and it flaps once more. */
function lands(random, i) {
  const out = blank(0.5);
  for (const [at, gain, up] of [[0, 1, 1], [0.115 + 0.02 * i, 0.5, 1.25], [0.19 + 0.03 * i, 0.36, 1.4]]) {
    add(out, slap(random, { low: 520 * up, high: 6400, tau: 0.011 }), at, 1.9 * gain);
    add(out, splat(random, { seconds: 0.13, bright: 2600 * up, dull: 900 * up, close: 0.03, tau: 0.03 }), at + 0.002, 1.3 * gain);
    add(out, thump(0.12, { floor: 96 * up, drop: 190, sag: 30, hold: 0.004, tau: 0.02 }), at, 0.42 * gain);
  }
  return add(out, jingle(random, [[0, 1]]), 0.012, 0.28);
}

/** Pling! The line snaps and whips away, and the reel spins out. */
function snapped(random, i) {
  const out = blank(0.5), up = [1, 1.08][i];
  add(out, crack(random, { low: 2600, high: 12000, tau: 0.0014, click: 0.5 }), 0, 1.1);
  add(out, pluck(0.34, t => up * 392 * (1 + 1.6 * rise(t, 0.03) + 0.07 * Math.sin(2 * Math.PI * 17 * t) * fall(t, 0.1)), 0.075), 0.001, 1);
  add(out, air(random, { low: 1300, high: 7800, q: 2, fast: 0.03, after: 0.025 }), 0.01, 0.7);
  return add(out, reel(random, 0.36, t => mix(95, 9, rise(t, 0.36)), t => fall(t, 0.16)), 0.05, 0.55);
}

export default [
  { name: "perk_hook_1", make: cast, dull: true },
  ...takes("hook", 2, bites, { dull: true }), ...takes("reel", 1, reels, { dull: true }),
  ...takes("hook_home", 2, lands, { dull: true }), ...takes("hook_lost", 2, snapped, { dull: true }),
];