// Every gun going off, and what its shots do on their way. A gun speaks with its suit's voice, so
// whoever heard the suit being picked up knows what's coming.
//
// There are 240 guns, and the game builds each from three things a player can learn: the suit's voice,
// the rhythm its pattern plays it in, and a tag right after it for what it does to people. Shots that fly
// slower play lower and longer, and faster ones higher and shorter.
import {
  RATE, TAU, add, blank, drive, fall, Filter, fold, make, mix, ring, rise, samples, scale, shape, sum, turning,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, slap, takes, thump } from "../parts.mjs";
import {
  bell, coin, crackle, horn, hubcap, organ, pipe, ribbit, saucer, shake, tick, whistle, wings,
} from "../voices.mjs";

/** Air let go all at once, with a push behind it. It's what makes any of these a gun. */
function bang(random, { hz = 130, tau = 0.018, bright = 5200, dull = 420, air = 1, push = 1 } = {}) {
  const gate = new Filter(), long = tau * 8 + 0.03;
  const burst = make(long, t => gate.step(random.noise(), mix(dull, bright, fall(t, tau * 0.6)), 0.7).low * fall(t, tau) * rise(t, 0.0004));
  const body = thump(long, { floor: hz, drop: hz * 1.5, sag: hz * 0.25, hold: tau * 0.4, tau, push: 2.2 });
  return sum(scale(burst, 1.7 * air), scale(body, 0.6 * push), scale(crack(random, { low: 2000, high: 8000, tau: 0.0014, click: 0.5 }), 0.5));
}

/** A disc in flight, chopping the air. `rate` gives chops a second and `hz` the pitch of the air, at a time in seconds. */
function whirl(random, seconds, rate, { hz = () => 700, gain = () => 1 } = {}) {
  const low = new Filter(), high = new Filter();
  let phase = 0.4;
  return make(seconds, t => {
    const edge = 0.5 - 0.5 * Math.cos(TAU * phase), x = random.noise(), cut = hz(t) * 2.3 ** edge;
    phase += rate(t) / RATE;
    return (low.step(x, cut, 2.2).band * 2.4 + high.step(x, cut * 2.7, 3).band * 0.9) * (0.1 + edge ** 2) * gain(t);
  });
}

// --- The guns ---

/** The plain gun is the office stapler: ka-chunk, and its spring pushes it open again. */
function temp(random, i) {
  const out = blank(0.3);
  add(out, clunk(random, 980 + 70 * i, { tau: 0.006, bright: 0.9 }), 0, 0.7);
  add(out, bang(random, { hz: 155, tau: 0.013, bright: 4600, air: 0.7 }), 0.03);
  add(out, lump(random, { low: 420, high: 6200, count: 11, tau: 0.02 }), 0.03, 0.55);
  add(out, clunk(random, 1480 + 70 * i, { tau: 0.007, bright: 0.9 }), 0.085, 0.6);
  return add(out, clunk(random, 700, { tau: 0.01, bright: 0.4 }), 0.085, 0.4);
}

/** Spin Doc throws the hubcap. It rings as it leaves his hand, then chops the air. */
function spin(random, i) {
  const out = blank(0.4), rate = t => 17 + i - 12 * t, gain = t => fall(t, 0.3) * rise(0.24 - t, 0.03);
  add(out, bang(random, { hz: 140, tau: 0.01, bright: 6500, air: 0.6, push: 0.7 }), 0, 0.8);
  add(out, ring(0.3, [[1870, 0.05], [2960, 0.055], [4210, 0.045], [5930, 0.03], [7480, 0.02]].map(([hz, tau]) =>
    [hz * random.between(0.985, 1.015), tau, random.between(0.12, 0.24), random() * TAU])), 0.001);
  add(out, fold(hubcap(random, 0.3, rate, { root: 560, gain })), 0, 1.1);
  return add(out, whirl(random, 0.32, rate, { hz: () => 900, gain }), 0, 1.1);
}

/** Hype Man gives one blast on the air horn, hard enough to see it coming. */
function hype(random, i) {
  const out = blank(0.4), wave = new Filter();
  add(out, bang(random, { hz: 105, tau: 0.024, bright: 3600, push: 1.2 }));
  add(out, horn(random, 0.13 + 0.012 * i, [554.37], { scoop: 2.5, sag: 4 }), 0.002);
  return add(out, make(0.35, t => wave.step(random.noise(), 240 + 900 * fall(t, 0.05), 0.8).low * rise(t, 0.01) * fall(t, 0.07)), 0.01);
}

/** Tax Comet drops a rocket down a tube: foomp, and it climbs away fizzing. */
function comet(random, i) {
  const out = blank(0.5), long = 0.27, hz = 131 * (1 - 0.06 * i);
  add(out, bang(random, { hz: 112, tau: 0.02, bright: 3400, dull: 420, push: 1.6 }), 0, 0.6);
  // A tube that's shut at one end rings at odd multiples of its lowest note.
  add(out, ring(0.25, [[hz * 1.06, 0.045, 0.7], [hz * 3, 0.04, 1, 1], [hz * 5, 0.028, 0.75, 2], [hz * 7, 0.018, 0.45, 3]]), 0, 0.8);
  const fuse = whistle(random, long, t => 1150 * 2 ** (1.2 * t / long), { rough: 0.7, burn: 44 });
  add(out, shape(fuse, t => rise(t, 0.03) * rise(long - t, 0.05)), 0.03, 0.5);
  return add(out, fold(crackle(random, 0.22, { rate: 160, low: 2500 })), 0.05, 0.6);
}

/** Skip Ad's jingle comes back in pieces, jumping away from you one blink at a time. */
function skip(random) {
  const out = blank(0.34), blink = 0.11;
  add(out, bang(random, { hz: 180, tau: 0.009, bright: 7000, air: 0.5, push: 0.8 }), 0, 0.8);
  [1318.51, 987.77, 830.61].forEach((hz, i) => {
    const at = i * blink;
    add(out, organ(0.065, [hz, hz * 0.75], { attack: 0.0012, tau: 0.06 }), at);
    add(out, ring(0.05, [[hz * 2, 0.02, 0.5], [hz * 5.4, 0.006, 0.5, 1]]), at, 0.8);
    // A little of the gap is sucked into every jump.
    if (i) add(out, make(0.022, t => random.noise() * (t / 0.022) ** 3), at - 0.022, 0.35);
  });
  return out;
}

/** Buzz CEO pulls the cork out of a jar, and a very cross bee leaves in a hurry. */
function buzz(random, i) {
  const out = blank(0.4), long = 0.34, turn = turning();
  add(out, make(0.06, t => Math.sin(turn(430 + 1050 * rise(t, 0.014))) * rise(t, 0.0006) * fall(t, 0.009)), 0, 1.3);
  add(out, bang(random, { hz: 170, tau: 0.008, bright: 5000, air: 0.4, push: 0.5 }), 0, 0.6);
  // The shot weaves at the same 17 radians a second.
  return add(out, wings(random, long, t => (312 + 12 * i) * (1 - 0.26 * rise(t, 0.4)) * (1 + 0.05 * Math.sin(17 * t)), {
    gain: t => (0.45 + 0.55 * fall(t, 0.1)) * rise(t, 0.003) * rise(long - t, 0.14),
  }), 0.012);
}

/** Cashback rings up a sale and throws you the change. */
function cash(random, i) {
  const out = blank(0.5);
  add(out, clunk(random, 330, { tau: 0.012, bright: 0.7 }));
  add(out, bang(random, { hz: 165, tau: 0.01, bright: 4500, air: 0.5, push: 0.7 }), 0, 0.7);
  add(out, bell(random, 0.36, 1975.53, { long: 0.11 }), 0.008, 0.85);
  for (const [k, size] of [1.15, 0.95, 1.05].entries()) add(out, coin(random, { size: size - 0.1 * i, bounces: 1 }), 0.09 + 0.06 * k);
  return out;
}

/** Orb Boss's saucer goes once round him and is gone. */
function orbit(random, i) {
  const once = 0.29, gone = 0.12, long = once + gone, out = blank(0.44), root = 440 * (1 + 0.04 * i);
  const hz = t => root * (t < once ? 1 + 0.2 * Math.sin(TAU * t / once) : 2.4 ** ((t - once) / gone));
  const gain = t => rise(t, 0.003) * mix(1, 0.5, Math.min(1, t / once)) * rise(long - t, 0.15);
  add(out, bang(random, { hz: 120, tau: 0.014, bright: 3800, air: 0.6, push: 0.9 }), 0, 0.8);
  add(out, shape(saucer(long, hz, { shiver: 11, depth: 0.07 }), gain), 0, 0.55);
  return add(out, shape(saucer(long, t => hz(t) * 0.667, { shiver: 9.4, depth: 0.07, late: Math.PI }), gain), 0, 0.3);
}

/** Late Fee's little door bangs open, the bird gets as far as "cuck", and the clock begins to hurry. */
function lag(random, i) {
  const out = blank(0.7);
  add(out, clunk(random, 610 + 40 * i, { tau: 0.007, bright: 0.5 }));
  add(out, bang(random, { hz: 150, tau: 0.01, bright: 4000, air: 0.5, push: 0.7 }), 0, 0.7);
  add(out, pipe(random, 0.1, 830.61), 0.006, 0.9);
  // It goes off 0.76 seconds after it left, so even the slowest gun stops ticking just before that.
  [0.16, 0.285, 0.385, 0.465, 0.525, 0.57, 0.6].forEach((at, k) => add(out, tick(random, k % 2 ? 1650 : 2300), at, 1.1));
  return out;
}

/** A gun that also fires behind itself says the start of its word backwards, too: it swells and stops dead. */
const backwards = build => (random, i) => {
  const long = 0.2, said = [build(random, i)].flat()[0].slice(0, samples(long)).toReversed();
  return shape(said, t => rise(t, 0.012) * 10 ** (1.2 * (t / long - 1)));
};

// --- What the shots do next ---

/** The hubcap on its way back, faster and louder. It's all the warning anyone behind it gets. */
function comeback(random) {
  const long = 0.34, near = t => (t / long) ** 1.4, rate = t => 10 + 16 * near(t);
  const swell = t => mix(0.25, 1, near(t)) * rise(t, 0.012) * rise(long - t, 0.02);
  const out = blank(0.6);
  add(out, fold(hubcap(random, long, rate, { root: 560, gain: swell })), 0, 1.1);
  return add(out, whirl(random, long, rate, { hz: t => 620 + 760 * near(t), gain: swell }), 0, 1.1);
}

/** And back in his hand. The rim gets to ring for the blink of an eye before the palm closes on it. */
function grab(random) {
  const out = blank(0.12), long = 0.03;
  const rim = ring(long, [1, 1.09, 1.21, 1.34, 1.47, 1.63, 2.26, 3.17].map((ratio, k) =>
    [1950 * ratio * random.between(0.99, 1.01), 0.12, k > 5 ? 0.5 : 1, random() * TAU]));
  add(out, drive(shape(rim, t => rise(t, 0.0005) * rise(long - t, 0.003)), 1.5), 0, 0.45);
  add(out, clunk(random, 676, { bright: 0.7 }), 0.028);
  return add(out, slap(random, { low: 500, high: 6500, tau: 0.007 }), 0.028, 1.2);
}

/** The rocket opens: the crack of it, then the sparks. */
function blossom(random, i) {
  const out = blank(0.62), air = new Filter();
  const burst = make(0.5, t => air.step(random.noise(), 190 + 5400 * fall(t, 0.02) + 800 * fall(t, 0.09), 0.6).low
    * (fall(t, 0.024) + 0.42 * fall(t, 0.1)) * rise(t, 0.0006));
  add(out, drive(burst, 3, 0.1), 0, 1.1);
  add(out, thump(0.25, { floor: 74 - 4 * i, drop: 190, sag: 25, hold: 0.008, tau: 0.036, push: 2.4 }), 0, 0.42);
  add(out, fold(crackle(random, 0.5, { rate: 400 })), 0.035, 1.1);
  return outdoors([out], random, { gain: 0.16, near: 0.07, slaps: 4, bright: 2600, wash: 0.3, seconds: 0.4 })[0];
}

/** Time's up. The bird finishes its word, the hour strikes, and the clock blows up. */
function hour(random, i) {
  const out = blank(0.9), hz = 164.81;
  add(out, bang(random, { hz: 96, tau: 0.03, bright: 3400 - 400 * i, dull: 320, push: 0.8 }), 0, 0.7);
  add(out, clunk(random, 420, { tau: 0.01, bright: 0.6 }), 0, 0.6);
  add(out, ring(0.85, [[1, 0.34, 0.8], [2.01, 0.28, 1], [2.98, 0.23, 0.95], [4.17, 0.17, 0.85], [5.43, 0.12, 0.7], [6.79, 0.08, 0.55], [9.2, 0.04, 0.4]].flatMap(
    ([ratio, tau, gain]) => [[hz * ratio, tau, gain, random() * TAU], [hz * ratio * 1.004, tau * 0.8, gain * 0.6, random() * TAU]])), 0.002, 0.5);
  return add(out, pipe(random, 0.2, 659.26), 0.004, 1.3);
}

/** Cashback's shot is a frog with a coin in its mouth, and it says so on every hop. */
function hop(random, i) {
  const out = blank(0.2), croak = ribbit(random, { size: 0.82, pitch: 78 + 6 * i }).slice(0, samples(0.122));
  add(out, coin(random, { size: 0.9 + 0.12 * i, bounces: 1 }), 0, 0.8);
  return add(out, shape(croak, t => rise(0.122 - t, 0.02)), 0.004, 0.9);
}

// --- Laid over a gun, or right after it ---

/** Under a heavy shot: a push, over long before a kill's would be. */
function weight(random) {
  const air = new Filter();
  return sum(
    thump(0.26, { floor: 66, drop: 200, sag: 24, hold: 0.01, tau: 0.034, push: 2.8 }),
    scale(thump(0.12, { floor: 210, drop: 520, sag: 50, hold: 0.005, tau: 0.017, push: 3 }), 0.4), // The part of it a laptop can play.
    make(0.2, t => air.step(random.noise(), 260 + 1500 * fall(t, 0.02), 0.8).low * fall(t, 0.035) * rise(t, 0.0006)),
  );
}

/** Shoves people away: a lorry's brakes let off air twice, short and dry. */
function brakes(random) {
  const out = blank(0.13), long = 0.03;
  for (const [at, hz] of [[0, 3600], [0.09, 2700]]) {
    const air = new Filter();
    add(out, make(long, t => air.step(random.noise(), mix(hz, hz * 1.5, fall(t, 0.012)), 1.1).band * rise(t, 0.0012) * rise(long - t, 0.006)), at);
  }
  return out;
}

/** Drags them in: a fishing reel. */
function reel(random) {
  const out = blank(0.26), clicks = 7;
  for (let k = 0, at = 0, gap = 0.027; k < clicks; k++, at += gap, gap *= 0.96) {
    const hz = 1250 * 0.9 ** k * random.between(0.985, 1.015);
    add(out, ring(0.04, [[hz, 0.006, 1, 0], [hz * 1.62, 0.004, 0.8, 1], [hz * 2.4, 0.003, 0.6, 2], [hz * 0.37, 0.008, 0.5, 3]]), at, k === clicks - 1 ? 1.3 : 0.85);
    add(out, make(0.004, t => random.noise() * fall(t, 0.0007)), at, 0.5);
  }
  return out;
}

/** Throws them up: a spring let go. */
function spring() {
  const turn = turning(), long = 0.2;
  return make(long, t => {
    const p = turn(420 * 2 ** (1.3 * t / long) * (1 + 0.14 * Math.sin(TAU * 27 * t)));
    return (Math.sin(p) + 0.7 * Math.sin(2 * p) + 0.6 * Math.sin(3 * p) + 0.4 * Math.sin(4 * p)) * rise(t, 0.002) * (0.55 + 0.45 * fall(t, 0.06)) * rise(long - t, 0.03);
  });
}

/** Freezes them: ice cubes drop into a glass. */
function ice(random) {
  const out = blank(0.3);
  for (const [at, hz, gain] of [[0, 2350, 1], [0.055, 2796.5, 0.9], [0.115, 2209, 1]]) {
    add(out, ring(0.12, [[hz, 0.03, 1, 0], [hz * 1.007, 0.028, 0.7, 1], [hz * 2.3, 0.014, 0.6, 2], [hz * 3.9, 0.007, 0.4, 3]]), at, gain);
    add(out, crack(random, { low: 2500, high: 9000, tau: 0.0016, click: 0.4 }), at, 0.5);
  }
  return out;
}

/** Speeds the shooter up: tyres leave rubber on the road. */
function skid(random) {
  const long = 0.16, turn = turning(), air = new Filter(), drift = shake(random, 70);
  return make(long, t => {
    const sway = drift(), hz = 1050 * (1 + 0.16 * Math.sin(Math.PI * Math.min(1, t / long * 1.2))) * (1 + 0.02 * sway), p = turn(hz);
    const slip = 0.55 + 0.45 * Math.sin(TAU * 115 * t + 1.4 * sway);
    return (Math.sin(p) + 0.6 * Math.sin(2 * p + 0.5) + 0.4 * Math.sin(3 * p + 1) + 1.1 * air.step(random.noise(), 2.1 * hz, 4).band) * slip * rise(t, 0.004) * rise(long - t, 0.03);
  });
}

// --- Running out ---

/** The last round goes, and the empty clip jumps out after it. */
function ping(random) {
  const out = blank(0.5);
  add(out, clunk(random, 1250, { tau: 0.004, bright: 1 }), 0, 0.5);
  return add(out, ring(0.46, [
    [2959.96, 0.11, 1], [2974, 0.1, 0.6, 1], [4490, 0.07, 0.5, 2], [6980, 0.04, 0.45, 3], [9650, 0.02, 0.3, 4],
  ]), 0.012, 0.6);
}

/** Nothing left. The hammer falls on an empty chamber. */
function dry(random, i) {
  const out = blank(0.09);
  add(out, clunk(random, 1750 + 160 * i, { tau: 0.003, bright: 0.9 }), 0, 1);
  return add(out, clunk(random, 640, { tau: 0.005, bright: 0.3 }), 0.013, 0.7);
}

export default [
  ...takes("shot_temp", 2, temp), ...takes("shot_spin", 2, spin), ...takes("shot_hype", 2, hype), ...takes("shot_comet", 2, comet),
  ...takes("shot_skip", 1, skip), ...takes("shot_buzz", 2, buzz), ...takes("shot_cash", 2, cash), ...takes("shot_orbit", 2, orbit, { dull: true }),
  ...takes("shot_lag", 2, lag, { dull: true }),
  ...takes("back_spin", 1, backwards(spin)), ...takes("back_hype", 1, backwards(hype)), ...takes("back_comet", 1, backwards(comet)),
  ...takes("back_skip", 1, backwards(skip)), ...takes("back_buzz", 1, backwards(buzz)), ...takes("back_cash", 1, backwards(cash)),
  ...takes("back_orbit", 1, backwards(orbit), { dull: true }), ...takes("back_lag", 1, backwards(lag), { dull: true }),
  ...takes("comeback_spin", 1, comeback), ...takes("catch_spin", 1, grab), ...takes("burst_comet", 2, blossom), ...takes("burst_lag", 2, hour, { dull: true }),
  ...takes("bounce_cash", 3, hop),
  ...takes("shot_heavy", 1, weight, { dull: true }),
  ...takes("tag_push", 1, brakes, { dull: true }), ...takes("tag_pull", 1, reel, { dull: true }), ...takes("tag_lift", 1, spring, { dull: true }),
  ...takes("tag_frost", 1, ice), ...takes("tag_haste", 1, skid, { dull: true }),
  ...takes("shot_last", 1, ping), ...takes("shot_empty", 2, dry),
];
