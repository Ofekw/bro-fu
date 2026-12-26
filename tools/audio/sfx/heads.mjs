// With Hop Home on, a knocked-out fighter's head comes off, and from then on it's a jack-in-the-box. The lid
// flies open and the spring wobbles, a crank winds up every leap, and the little tune runs down if nobody
// came. What the others do to it is sport: a rival kicks it like a football, it bowls them over like a
// strike, and whoever catches it gets two trumpets. A zombie's head has lost its spring. All it has left is teeth.
import { TAU, add, blank, clamp, drive, fall, Filter, filter, make, mix, ring, rise, saw, scale, turning } from "../dsp.mjs";
import { clunk, crack, slap, takes, thump } from "../parts.mjs";
import { bell } from "../voices.mjs";

const WINDUP = 0.45; // Head.WINDUP_TIME

/** A coil with something on the end of it: boi-oi-oing. It swings further than its own length at first. */
function coil(seconds, hz, { swing = 0.34, speed = 13, calm = 0.2, tau = 0.2 } = {}) {
  const turn = turning();
  return drive(make(seconds, t => {
    const p = turn(hz(t) * 2 ** (swing * Math.sin(TAU * speed * t) * fall(t, calm)));
    return (Math.sin(p) + 0.75 * Math.sin(2 * p) + 0.6 * Math.sin(3 * p) + 0.35 * Math.sin(5 * p) + 0.2 * Math.sin(8 * p))
      * rise(t, 0.003) * fall(t, tau) * rise(seconds - t, 0.05);
  }), 1.4);
}

/** The lid flies open. */
function lid(random, seconds) {
  const out = blank(seconds), turn = turning();
  add(out, make(0.09, t => Math.sin(turn(300 + 640 * rise(t, 0.011))) * rise(t, 0.0005) * fall(t, 0.017)), 0, 1.5);
  add(out, clunk(random, 760, { tau: 0.008, bright: 0.9 }), 0.002, 0.7);
  return add(out, crack(random, { low: 1200, high: 7000, tau: 0.002, click: 0.6 }), 0, 0.8);
}

/** Out it comes. */
function pop(random, i) {
  const out = lid(random, 0.74);
  return add(out, coil(0.7, t => (430 + 24 * i) * 2 ** (0.5 * rise(t, 0.12)), { swing: 0.42, speed: 12.5, calm: 0.26, tau: 0.22 }), 0.03, 0.85);
}

// A small set of china teeth and a big one of wood. `pace` is how many times a second they snap, at first and at the end.
const TEETH = [
  { hz: 1990, body: 0, tau: 0.0025, hard: 3.01, second: 1.27, crisp: 5100, click: 3.7, dry: 0.0011, lower: 1.41, bounce: 0.56, back: 0.018, limp: 0.17, pace: [15.7, 11.5], until: 0.42, last: 1.4 },
  { hz: 935, body: 0.9, tau: 0.0073, hard: 1.59, second: 0.36, crisp: 3530, click: 1.4, dry: 0.0029, lower: 1.42, bounce: 0.29, back: 0.008, limp: 0.16, pace: [18.6, 17.2], until: 0.36, last: 2 },
];

/** Out come wind-up teeth. They chatter for a moment, up and down with a limp, and then they snap shut. */
function chatter(random, i) {
  const { hz, body, tau, hard, second, crisp, click, dry, lower, bounce, back, limp, pace, until, last } = TEETH[i];
  const snap = (hz, much, slack = 1) => {
    const out = ring(0.06, [[hz, tau * slack, much], [hz * hard, 0.6 * tau * slack, second * much, 1], [hz * hard * 1.7, 0.35 * tau * slack, 0.7 * second * much, 2]]);
    add(out, ring(0.06, [[330, 0.009, body * much], [560, 0.006, 0.6 * body * much, 1]]));
    return add(out, filter(make(0.012, t => random.noise() * fall(t, dry * slack)), "band", crisp, 0.8), 0, click * much);
  };
  const out = lid(random, until + 0.2);
  for (let at = 0.06, up = false; at < until; up = !up) {
    add(out, snap(hz * (up ? lower : 1) * random.between(0.97, 1.03), up ? 0.85 : 1), at);
    add(out, snap(1.3 * hz, bounce), at + back);
    at += (1 + (up ? limp : -limp)) / mix(...pace, (at - 0.06) / (until - 0.06));
  }
  return drive(add(out, snap(0.8 * hz, last, 1.7), until + 0.06), 1.5, 0.1);
}

/** One little hop. They'll do three of these a second, so it's hardly there. */
function hop(random, i) {
  const out = blank(0.13), hz = [420, 470, 380][i];
  add(out, coil(0.12, t => hz * 2 ** (0.9 * t / 0.12), { swing: 0.1, speed: 26, calm: 0.05, tau: 0.035 }), 0, 0.8);
  return add(out, slap(random, { low: 500, high: 3200, tau: 0.005 }), 0, 0.3);
}

/** Somebody turns the crank. It gets stiffer and higher until the catch drops, and that's when to let go. Two
 * heads can start on the same tick, so the second take is a minor third lower and upside down. The same one twice would
 * add up to a peak twice as high. */
function wind(random, i) {
  const long = 1.15, out = blank(long), tight = t => clamp(t / WINDUP, 0, 1), low = 2 ** (-i / 4);
  for (let at = 0; at < WINDUP - 0.012; at += 1 / mix(17, 44, tight(at))) {
    const hz = 1150 * low * 2 ** (1.15 * tight(at));
    add(out, ring(0.03, [[hz, 0.0045, 1], [hz * 2.3, 0.0025, 0.8, 1], [hz * 3.9, 0.0015, 0.5, 2]]), at, mix(0.5, 0.95, tight(at)) * random.between(0.85, 1.1));
  }
  // The spring takes all of it, and then sits there shaking.
  const turn = turning();
  add(out, make(long, t => {
    const held = Math.max(0, t - WINDUP), p = turn(329.63 * low * 2 ** (1.585 * tight(t) ** 1.2) * (1 + 0.022 * Math.sin(TAU * 19 * t) * (held ? 1 : 0)));
    return (Math.sin(p) + 0.5 * Math.sin(2 * p) + 0.4 * Math.sin(3 * p)) * rise(t, 0.02) * mix(0.28, 0.8, tight(t)) * (held ? 0.24 + 0.76 * fall(held, 0.03) : 1) * rise(long - t, 0.4);
  }), 0, 0.5);
  add(out, clunk(random, 1500 * low, { tau: 0.005, bright: 1 }), WINDUP, 1.5);
  add(out, bell(random, 0.3, 1318.51 * low, { long: 0.09, hard: 1.4 }), WINDUP, 0.75);
  return scale(out, i ? -1 : 1);
}

/** The catch lets go. Steel slaps steel first, up where a wind-up has nothing, so there's no mistaking one for the other. */
function leap(random, i) {
  const out = blank(0.62), air = new Filter();
  add(out, clunk(random, 1100, { tau: 0.005, bright: 0.9 }), 0, 0.7);
  add(out, ring(0.08, [[2960, 0.012, 1], [3420, 0.009, 0.8, 1], [4650, 0.006, 0.6, 2]]), 0, 1.3);
  add(out, coil(0.6, t => (250 + 14 * i) * 2 ** (1.9 * rise(t, 0.07)), { swing: 0.3, speed: 15, calm: 0.2, tau: 0.22 }), 0.002);
  return add(out, make(0.34, t => air.step(random.noise(), 420 * 6 ** clamp(t / 0.2, 0, 1), 1.3).band * rise(t, 0.05) * fall(t, 0.1) * rise(0.34 - t, 0.08)), 0, 0.7);
}

/** A boot, a hollow leather ball, and a long way to go. */
function punt(random, i) {
  const out = blank(0.42), air = new Filter(), hz = [348, 326][i];
  add(out, thump(0.2, { floor: 88, drop: 210, sag: 34, hold: 0.006, tau: 0.03 }), 0, 0.7);
  add(out, slap(random, { low: 380, high: 3600, tau: 0.008 }), 0, 1.1);
  // The air inside it rings, and sags a little as the skin springs back.
  const skin = turning(), inside = turning();
  add(out, make(0.24, t => (Math.sin(skin(hz * (1 + 0.3 * fall(t, 0.016)))) + 0.7 * Math.sin(inside(hz * 2.36 * (1 + 0.2 * fall(t, 0.016)))) * fall(t, 0.03))
    * rise(t, 0.001) * fall(t, 0.05)), 0, 0.95);
  return add(out, make(0.4, t => air.step(random.noise(), 1900 * 0.35 ** (t / 0.4), 1.8).band * rise(t, 0.04) * fall(t, 0.11) * rise(0.4 - t, 0.1)), 0.02, 0.9);
}

/** One bowling pin meets another. */
function pin(random) {
  const hz = random.octaves(760, 1500);
  return ring(0.12, [[hz, 0.017, 1, random() * TAU], [hz * 1.83, 0.012, 0.8, random() * TAU], [hz * 3.17, 0.007, 0.6, random() * TAU], [hz * 0.52, 0.01, 0.5]]);
}

/** Strike. */
function strike(random, i) {
  const out = blank(0.8);
  add(out, thump(0.2, { floor: 96, drop: 190, sag: 30, hold: 0.006, tau: 0.03 }), 0, 0.6);
  add(out, crack(random, { low: 900, high: 6500, tau: 0.003, click: 0.6 }), 0, 1.1);
  for (let k = 0; k < 9; k++) add(out, pin(random), k * 0.007 * random.between(0.7, 1.3), random.between(0.6, 1));
  // They fall over each other, and the last one takes its time about it.
  for (let k = 0; k < 13; k++) add(out, pin(random), 0.07 + 0.36 * random() ** 1.3, random.between(0.45, 0.95) * (1 - 0.02 * k));
  for (const [k, at] of [0.52 + 0.03 * i, 0.61 + 0.03 * i, 0.655 + 0.03 * i].entries()) add(out, pin(random), at, 0.6 * 0.75 ** k);
  return out;
}

/** A mariachi trumpet. The harder it's blown the brighter it gets. */
function trumpet(random, seconds, hz, { shake = 0, hard = 1 } = {}) {
  const reed = saw(random()), low = new Filter(), lip = new Filter(), drift = random.between(-0.0015, 0.0015);
  return make(seconds, t => {
    const blown = rise(t, 0.012) * (0.72 + 0.28 * fall(t, 0.05)) * rise(seconds - t, 0.035);
    const f = hz * (1 + drift - 0.03 * fall(t, 0.011) + shake * Math.sin(TAU * 6.6 * t) * rise(t - 0.12, 0.12));
    const x = low.step(reed(f), Math.min(9000, f * (1.2 + 7.5 * hard * blown ** 1.6)), 0.9).low;
    return (x + 0.6 * lip.step(x, 1450, 1.3).band) * blown;
  });
}

/** Two of them in thirds, the way they come in the pictures. Each note is when it starts, how long it lasts, and what both play. */
function trumpets(random, seconds, notes) {
  const out = blank(seconds);
  for (const [at, long, upper, lower] of notes) {
    const last = long > 0.3;
    add(out, trumpet(random, long, upper, { shake: last ? 0.012 : 0 }), at, 0.6);
    add(out, trumpet(random, long, lower, { shake: last ? 0.011 : 0, hard: 0.85 }), at + 0.004, 0.52);
  }
  return out;
}

/** Back on its shoulders: a cork going in instead of out. */
function plug(random) {
  const out = blank(0.16), turn = turning();
  add(out, make(0.06, t => Math.sin(turn(1250 * 0.3 ** (t / 0.06))) * (t / 0.06) ** 1.6 * rise(0.06 - t, 0.004)), 0, 0.9);
  add(out, clunk(random, 520, { tau: 0.011, bright: 0.7 }), 0.056, 1.3);
  return add(out, slap(random, { low: 400, high: 4200, tau: 0.007 }), 0.056, 0.7);
}

/** They're back. Ta-ta-taaa! */
function rescue(random) {
  const out = blank(1.02);
  add(out, plug(random));
  return add(out, trumpets(random, 0.9, [[0, 0.075, 659.26, 493.88], [0.09, 0.075, 659.26, 493.88], [0.18, 0.6, 830.61, 659.26]]), 0.07);
}

/** They're back, and somebody took them out of the air. That's worth a run up to the high one, and the crowd stamps. */
function catches(random) {
  const out = blank(1.36);
  add(out, plug(random));
  add(out, trumpets(random, 1.24, [
    [0, 0.07, 493.88, 415.3], [0.08, 0.07, 554.37, 440], [0.16, 0.07, 659.26, 493.88], [0.24, 0.07, 739.99, 554.37], [0.32, 0.075, 830.61, 659.26], [0.42, 0.72, 987.77, 830.61],
  ]), 0.07);
  for (const at of [0.49, 0.72, 0.86]) {
    add(out, slap(random, { low: 700, high: 5200, tau: 0.01 }), at, 0.55);
    add(out, slap(random, { low: 600, high: 4600, tau: 0.011 }), at + 0.011, 0.4);
  }
  return out;
}

/** One tooth of a music box's comb. */
const tooth = (hz, long = 0.17) => ring(0.6, [[hz, long, 1], [hz * 2.01, long * 0.4, 0.22, 1], [hz * 6.27, 0.018, 0.3, 2]]);

/** Nobody came. Its little tune runs down, and so does the spring. */
function fizzle(random) {
  const out = blank(1.5);
  for (const [k, [at, hz]] of [[0, 1318.51], [0.13, 987.77], [0.3, 1108.73], [0.54, 830.61], [0.88, 622]].entries()) {
    add(out, tooth(hz, 0.14 + 0.02 * k), at, 0.9);
    add(out, clunk(random, 2100, { tau: 0.002, bright: 0.8 }), at, 0.22);
  }
  return add(out, coil(0.5, t => 270 * 0.45 ** (t / 0.5), { swing: 0.16, speed: 9, calm: 0.4, tau: 0.13 }), 0.98, 0.42);
}

const dull = true;

export default [
  ...takes("pop", 2, pop, { dull }), ...takes("pop_lost", 2, chatter, { dull }),
  ...takes("hop", 3, hop, { dull }), ...takes("coil", 2, wind, { dull }), ...takes("leap", 2, leap, { dull }),
  ...takes("punt", 2, punt, { dull }), ...takes("butt", 2, strike, { dull }), ...takes("rescue", 1, rescue, { dull }), ...takes("rescue_air", 1, catches, { dull }),
  ...takes("fizzle", 1, fizzle, { dull }),
];
