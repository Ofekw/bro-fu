// First Out Picks the Poison. Whoever is out first holds a switch under the score, with the next map's two guns on it, and
// everybody begs. The switch only knows taunts: "nee!" on a kazoo for the right gun, and a tongue stuck out for the left one.
// Somebody who can't make up their mind keeps going until they're out of breath.
import { Filter, TAU, add, blank, bubble, drive, fall, filter, make, mix, ring, rise } from "../dsp.mjs";
import { takes } from "../parts.mjs";
import { along, throat } from "../voices.mjs";

const FLY = 0.45; // Choice.FLY
const FLICK = 0.09; // Choice.FLICK
const HIGH = 659.26, LOW = 440; // E and A, which are at home in all three songs.
const NEE = [[along([[0, 260], [0.03, 340]]), 4, 0.5], [along([[0, 1100], [0.045, 2350]]), 5, 1.3], [along([[0, 2300], [0.045, 3150]]), 6, 1.1], [1250, 2.5, 0.35], [4500, 4, 0.5]];
const LIPS = [[900, 2.5, 1], [2300, 2.5, 1.3], [4200, 2, 1]];

/** Someone hums into it, and the skin that's stretched over it flaps along: it opens with every wave and hisses while it's open. */
function kazoo(random, long, hz, mouth, gain) {
  const skin = new Filter(), air = new Filter();
  const hum = drive(throat(random, long, hz, mouth, { gain, rough: () => 0.05, width: 0.03, jitter: 0.008, breath: 0.35 }), 5, 0.35);
  return add(hum, hum.map(x => air.step(Math.max(skin.step(x, 900, 0.7).low, 0) * random.noise(), 3400, 0.9).band), 0, 0.9);
}

/** One stone runs into another. */
function knock(random, hz, tau) {
  const out = ring(0.14, [[hz, tau, 1], [hz * 1.47, tau * 0.7, 0.8, 1], [hz * 2.09, tau * 0.55, 0.55, 2], [hz * 2.83, tau * 0.4, 0.4, 3]]);
  return add(out, make(0.004, t => random.noise() * fall(t, 0.0006)), 0, 0.7);
}

/** "Nee!" */
function nee(random, i) {
  const long = 0.2 + 0.01 * i, tune = t => HIGH * (LOW / HIGH) ** (1 - rise(t, 0.05)) * 2 ** (1.5 * (1 - rise(long - t, 0.08)) / 12);
  return kazoo(random, long, tune, NEE, t => rise(t, 0.008) * rise(long - t, 0.03));
}

/** "Pffbbbrrt." A tongue lets the air out in slaps, slower and slower, and it's wet. */
function raspberry(random, i) {
  const long = 0.3 + 0.015 * i, out = blank(long + 0.1), rooms = LIPS.map(() => new Filter()), slaps = [];
  for (let at = 0; at < long;) {
    const one = (1 + 0.12 * random.noise()) / (56 * (24 / 56) ** ((at / long) ** 1.5));
    slaps.push({ at, one, much: random.between(0.75, 1) });
    at += one;
  }
  const level = t => rise(t, 0.012) * (0.75 + 0.25 * rise(t, 0.1)) * rise(long - t, 0.05);
  let k = 0;
  add(out, drive(make(long, t => {
    while (k < slaps.length - 1 && t >= slaps[k + 1].at) k++;
    const { at, one, much } = slaps[k], x = (t - at) / (0.35 * one), air = x < 1 ? random.noise() * much * Math.sin(Math.PI * x) ** 0.7 : 0;
    return LIPS.reduce((sum, [hz, q, gain], n) => sum + gain * rooms[n].step(air, hz * (1.15 - 0.4 * t / long), q).band, 0) * level(t);
  }), 3.5, 0.2));
  // Every slap pushes a little air out in front of it.
  for (const { at, one, much } of slaps) add(out, ring(Math.min(0.03, one), [[252, 0.006, 1], [468, 0.004, 0.6, 1]]), at, 1.2 * much * level(at));
  for (let n = 0; n < 10; n++) add(out, bubble(random.between(1.1, 2.4), random.between(0.5, 2)), random.between(0.02, long), random.between(0.15, 0.4));
  return filter(filter(out, "high", 260), "high", 260);
}

// What each side says, and the stone that the knob runs into.
const SIDES = { left: { say: raspberry, stones: [520, 340] }, right: { say: nee, stones: [640, 405] } };

/** The knob leaves one side with a tick, and it's rude before it gets to the other. */
function flick(random, i, { say, stones }) {
  const out = blank(0.42);
  add(out, knock(random, 1300, 0.004), 0, 0.35);
  add(out, say(random, i), 0.004);
  stones.forEach((low, k) => add(out, knock(random, low, 0.014 + 0.006 * k), FLICK - 0.004, 0.8));
  return out;
}

/** Nothing but the knob. */
function clack(random, i) {
  const out = blank(0.24);
  add(out, knock(random, 1300, 0.004), 0, 0.35);
  SIDES.right.stones.forEach((low, k) => add(out, knock(random, low * (1 + 0.03 * i), 0.014 + 0.006 * k), FLICK - 0.004, 0.8));
  return out;
}

/** "Nee-h-h-h-hhh." There's hardly enough air left to move the skin, so it lets go more and more often while the note sinks. */
function wheeze(random, i) {
  const long = 0.46 + 0.04 * i, out = add(blank(long + 0.02), clack(random, i), 0, 0.4), tube = new Filter(), tip = new Filter();
  const left = t => rise(t, 0.012) * (1 - t / long), sinks = t => HIGH * 2 ** (-(1 + 9 * (t / long) ** 1.3) / 12);
  // It flutters 22 times a second at first, and half as often by the end.
  const flutters = t => (0.5 + 0.5 * Math.cos(TAU * (22 * t - 12 * t * t))) ** 1.5;
  add(out, kazoo(random, long, sinks, NEE, t => left(t) ** 1.5 * mix(1, flutters(t), rise(t - 0.02, 0.05))), 0.004, 0.9);
  add(out, make(long, t => {
    const air = random.noise();
    return (tube.step(air, 2500 * 2 ** (-t / long), 4).band + 0.4 * tip.step(air, 4800, 1.2).band) * left(t) ** 0.6 * rise(t, 0.06) * mix(1, flutters(t + 0.015), 0.75);
  }), 0.004, 1.3);
  return out;
}

/** "Ooooo-WEEEE!" Up it goes, turning over and over. */
function flight(random) {
  const tumble = t => 0.7 + 0.3 * Math.sin(TAU * (8 * t + 14 * t * t));
  return kazoo(random, FLY, t => mix(210, HIGH, (t / FLY) ** 1.6), [
    [along([[0, 300], [0.2, 420], [FLY, 340]]), 3.5, 0.9], [along([[0, 700], [0.15, 1000], [0.3, 1900], [FLY, 2450]]), 4.5, 1.4],
    [along([[0, 2200], [0.3, 2700], [FLY, 3250]]), 5, 1], [4500, 4, 0.4],
  ], t => (0.35 + 0.65 * rise(t, 0.3)) * rise(t, 0.02) * rise(FLY - t, 0.012) * tumble(t));
}

const dull = true;
export default [
  ...takes("remote", 1, flight, { dull }),
  ...Object.entries(SIDES).flatMap(([side, plan]) => takes(`pick_${side}`, 2, (random, i) => flick(random, i, plan), { dull })),
  ...takes("pick_wheeze", 2, wheeze, { dull }),
  ...takes("pick_clack", 2, clack, { dull }),
];
