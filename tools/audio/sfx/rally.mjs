// Return to Sender: dash at a shot and it goes back to whoever fired it, and from there on it's a game of tennis.
// A racket, cries that get worse the longer it lasts, and a crowd that has seen it all until somebody misses.
import { Filter, RATE, TAU, add, blank, clamp, drive, filter, fold, make, mix, ring, rise, scale } from "../dsp.mjs";
import { crack, slap, takes } from "../parts.mjs";
import { along, crackle, throat } from "../voices.mjs";

// How long a swing takes, and how long before the ball leaves somebody starts to push: SWING and LEADS in game/sound.gd.
const SWING = 0.12, LEADS = { low: 0.11, mid: 0.16, top: 0.21 };

/** A ball on strings: felt, a frame that gives, and a bed of strings that goes on singing. */
function strings(random, hz, { long, felt, ping }) {
  const out = blank(0.34);
  add(out, slap(random, { low: 700, high: 4200, tau: 0.0045 }), 0, 0.8 * felt);
  return add(out, ring(0.3, [
    [hz, long, ping, 0.3], [hz * 1.006, long * 1.3, 0.5 * ping, 1], [hz * 1.59, long * 0.6, 0.6 * ping, 1], [hz * 2.14, long * 0.45, 0.45 * ping, 2],
    [hz * 2.92, long * 0.3, 0.3 * ping, 3], [hz * 0.71, 0.014, 1.5], [hz * 0.29, 0.02, 0.7],
  ]), 0, 0.6);
}

/** Got it. */
const caught = random => strings(random, 470, { long: 0.011, felt: 0.8, ping: 0.7 });

/**
 * What they hit it with comes round, faster and faster, and holds its breath just before it meets the ball, so that the hit
 * has an edge. The air goes from `low` hertz to `high`, `thin` is how much of it whistles through the strings, and `flap` how
 * often a second something flat wobbles.
 */
function swing(random, { low, high, thin = 0, flap = 0 }) {
  const air = new Filter(), strung = new Filter();
  return make(SWING, t => {
    const near = clamp(t / (SWING - 0.004), 0, 1), x = random.noise(), hz = low * (high / low) ** near;
    const wobble = flap ? 0.62 + 0.38 * Math.sin(TAU * flap * (1 + near) * t) : 1;
    return (air.step(x, hz, 1.8).band * wobble + thin * strung.step(x, 1.9 * hz, 9).band) * near ** 1.3 * mix(0.5, 1, rise(SWING - t, 0.022)) * rise(SWING - 0.002 - t, 0.004);
  });
}

/** And back it goes. */
function hit(random, i) {
  const out = strings(random, 980 + 40 * i, { long: 0.012, felt: 0.4, ping: 1.6 });
  return add(out, crack(random, { low: 1400, high: 6500, tau: 0.002, click: 0.4 }), 0, 0.3);
}

// The other side didn't bring a racket. They brought a frying pan.

/** An iron pan with something in it, or against it: `long` is how long it rings. */
const iron = (random, hz, long) => add(ring(0.6, [1, 1.52, 2.41, 3.37, 4.6, 5.9].flatMap((ratio, k) => {
  const tau = long / (1 + 0.45 * k), gain = [0.7, 1, 0.9, 0.8, 0.5, 0.3][k];
  return [[hz * ratio, tau, gain, random() * TAU], [hz * ratio * 1.011, tau * 0.8, gain * 0.6, random() * TAU]];
})), crack(random, { low: 1300, high: 5200, tau: 0.0025, click: 0.7 }), 0, 0.8);

/** It lands in hot oil. */
function fry(random) {
  const long = 0.1, out = iron(random, 420, 0.014).map(x => 0.45 * x), fat = fold(crackle(random, long, { rate: 1100, thin: 1, low: 3000, high: 9000, wide: 0 })), steam = new Filter();
  return add(out, make(long, t => (0.55 * steam.step(random.noise(), 6500, 1).band + 1.1 * fat[Math.floor(t * RATE)]) * rise(t, 0.003) * rise(long - t, 0.07)), 0.003);
}

/** Clack, and then bong. The clack is dry and over in a blink, so nobody shouts over it. */
function pan(random, i) {
  const out = add(scale(iron(random, 610 + 24 * i, 0.055), 0.8), slap(random, { low: 500, high: 3200, tau: 0.007 }), 0, 0.6);
  add(out, ring(0.04, [[2380, 0.0042, 1, 0], [3120, 0.0038, 1, 1], [3790, 0.0034, 0.9, 2], [4730, 0.003, 0.7, 3]]), 0, 2.6);
  return add(out, crack(random, { low: 2000, high: 5200, tau: 0.0035, click: 0.6 }), 0, 2.3);
}

/**
 * What comes out of somebody who puts their whole back into it. It starts `lead` seconds before they hit the ball, holds
 * its breath as they do, and is over before the ball gets anywhere. Every line goes through points of [seconds after the hit, value].
 */
function effort(random, i, lead, { hz, mouth, loud, rough = [[0, 0], [1, 0]], push, bright, puffs = [] }) {
  const line = points => along(points.map(([t, value]) => [t + lead, value])), long = loud.at(-1)[0] + lead;
  const row = k => line(mouth.map(shape => [shape[0], shape[k]])), pitch = line(hz), out = blank(long + 0.01);
  for (const at of puffs) {
    const h = new Filter();
    add(out, make(0.04, t => h.step(random.noise(), 1500, 0.8).band * rise(t, 0.005) * rise(0.04 - t, 0.025)), at + lead, 0.5);
  }
  return add(out, drive(throat(random, long, t => pitch(t) * (1 + 0.06 * i), [[row(1), 4, 1.1], [row(2), 6, bright[0]], [row(3), 6, bright[1]], [3700, 7, bright[2]]], {
    gain: line(loud), rough: line(rough), width: 0.055, jitter: 0.012, breath: 0.4,
  }), push, 0.2));
}

// Whoever has the racket pushes harder and harder through their teeth, and then lets go: "nnnng-AH!" The one with the
// pan counts themselves in: "hup, hup, HA!" By the fifth time one is squealing and the other shouts.
const EFFORTS = {
  cry_low: {
    hz: [[-0.11, 128], [-0.02, 172], [0.03, 190], [0.11, 128]], mouth: [[-0.11, 300, 1150, 2350], [-0.015, 340, 1250, 2400], [0.025, 640, 1280, 2500], [0.11, 500, 1150, 2400]],
    loud: [[-0.11, 0], [-0.07, 0.3], [-0.012, 0.55], [0, 0.1], [0.012, 0.1], [0.03, 1], [0.065, 0.8], [0.11, 0]], push: 2.6, bright: [1.1, 0.7, 0.4],
  },
  cry_mid: {
    hz: [[-0.16, 160], [-0.02, 262], [0.03, 290], [0.13, 175]], mouth: [[-0.16, 300, 1350, 2500], [-0.015, 380, 1750, 2600], [0.025, 780, 1700, 2650], [0.13, 600, 1450, 2500]],
    loud: [[-0.16, 0], [-0.12, 0.35], [-0.012, 0.85], [0, 0.1], [0.012, 0.1], [0.03, 1], [0.08, 0.8], [0.13, 0]], rough: [[-0.16, 0], [-0.02, 0.15], [0.03, 0]], push: 3, bright: [1.3, 0.9, 0.5],
  },
  cry_top: {
    hz: [[-0.21, 225], [-0.02, 520], [0.03, 640], [0.09, 590], [0.15, 340]], mouth: [[-0.21, 330, 1950, 2900], [-0.015, 500, 2300, 3150], [0.025, 1045, 1870, 3080], [0.15, 800, 1500, 2800]],
    loud: [[-0.21, 0], [-0.17, 0.35], [-0.1, 0.65], [-0.012, 1], [0, 0.1], [0.012, 0.1], [0.03, 1], [0.09, 0.85], [0.15, 0]], rough: [[-0.21, 0], [-0.02, 0.2], [0.03, 0.12]], push: 3.8, bright: [1.3, 1, 0.6],
  },
  huff_low: {
    hz: [[-0.1, 165], [-0.05, 150], [0.022, 200], [0.045, 245], [0.118, 150]], mouth: [[-0.1, 600, 1220, 2450], [-0.05, 560, 1150, 2400], [0.02, 800, 1300, 2550], [0.11, 700, 1150, 2450]],
    loud: [[-0.1, 0], [-0.088, 0.6], [-0.06, 0.45], [-0.045, 0], [0.024, 0], [0.038, 1], [0.07, 0.8], [0.118, 0]], puffs: [-0.108], push: 2.6, bright: [1.1, 0.7, 0.4],
  },
  huff_mid: {
    hz: [[-0.16, 190], [-0.115, 180], [-0.08, 235], [-0.035, 220], [0.01, 270], [0.035, 325], [0.13, 190]], mouth: [[-0.16, 580, 1250, 2450], [-0.035, 600, 1200, 2400], [0.02, 830, 1380, 2600], [0.13, 700, 1200, 2450]],
    loud: [[-0.16, 0], [-0.149, 0.55], [-0.123, 0.45], [-0.108, 0], [-0.082, 0], [-0.071, 0.85], [-0.047, 0.7], [-0.032, 0], [0.024, 0], [0.038, 1], [0.085, 0.8], [0.138, 0]],
    puffs: [-0.16, -0.09], push: 3, bright: [1.2, 0.8, 0.5],
  },
  huff_top: {
    hz: [[-0.21, 255], [-0.135, 300], [-0.105, 360], [-0.035, 420], [0.01, 440], [0.035, 520], [0.15, 280]],
    mouth: [[-0.21, 500, 1850, 2700], [-0.135, 350, 2200, 2900], [-0.1, 520, 1950, 2800], [-0.035, 380, 2250, 3000], [0.02, 900, 1700, 2850], [0.06, 1050, 1650, 2900], [0.15, 760, 1350, 2700]],
    loud: [[-0.21, 0], [-0.195, 0.6], [-0.15, 0.55], [-0.13, 0], [-0.107, 0], [-0.092, 1], [-0.05, 0.9], [-0.03, 0], [0.024, 0], [0.038, 1], [0.1, 0.85], [0.158, 0]],
    rough: [[0, 0], [0.03, 0.12]], puffs: [-0.21, -0.115], push: 3.8, bright: [1.3, 1, 0.6],
  },
};

/** A shot gets in its way, and is a fly. */
function swat(random, i) {
  const out = blank(0.24);
  add(out, slap(random, { low: 900, high: 6000, tau: 0.014 }), 0);
  add(out, crack(random, { low: 1200, high: 7500, tau: 0.003, click: 0.8 }), 0.001, 0.9);
  add(out, ring(0.12, [[820 + 50 * i, 0.012, 1], [1390 + 70 * i, 0.008, 0.7, 1]]), 0, 0.5);
  // Its last word.
  return add(out, throat(random, 0.13, t => 255 * 0.42 ** (t / 0.13), [[900, 1.2, 1], [2700, 2, 1.4], [4300, 3, 0.8]], {
    gain: t => rise(t, 0.004) * rise(0.13 - t, 0.07), width: 0.05, jitter: 0.05, breath: 0.4,
  }), 0.05, 0.35);
}

/** Everyone in the stand, saying the same thing in their own time: `say(random, k)` is what the k-th of them says. */
function stand(random, seconds, people, say) {
  const out = blank(seconds);
  for (let k = 0; k < people; k++) {
    const small = k % 3 === 2, late = random.between(0, 0.045);
    const { long, pitch, mouth, gain, ...voice } = say(small ? random.between(260, 330) : random.between(120, 205), small ? 1.14 : random.between(0.94, 1.05), late);
    add(out, throat(random, long, pitch, mouth, { gain, width: 0.05, jitter: 0.012, breath: 0.5, ...voice }), late, random.between(0.7, 1));
  }
  return out;
}

/** Hands, `often` a second while `keen(t)` is 1. */
function applause(random, seconds, often, keen = () => 1) {
  const out = blank(seconds);
  for (let t = 0; t < seconds - 0.06; t += random.between(0.6, 1.4) / often) {
    if (random() < keen(t)) add(out, filter(slap(random, { low: 700, high: 4200, tau: 0.006 }), "band", random.between(900, 1900), 1.2), t, random.between(0.9, 1.8));
  }
  return out;
}

/** Nobody in the stand dares to breathe out. It climbs until the ball comes down or gets somebody: see `_watch` in game/sound.gd. */
function hold(random) {
  const long = 3.2;
  return drive(scale(stand(random, long, 11, (hz, size, late) => {
    const mine = long - late, top = random.between(1.7, 1.9), open = row => along([[0, row[0] * size], [1.1, row[1] * size], [mine, row[2] * size]]);
    return {
      long: mine, pitch: along([[0, 0.85 * hz], [0.12, hz], [1.2, 1.42 * hz], [mine, top * hz]]), mouth: [[open([320, 450, 760]), 5, 1.2], [open([760, 900, 1200]), 6, 1], [2450 * size, 6, 0.4]],
      gain: t => rise(t, 0.1) * (0.3 + 0.7 * rise(t, 1.6)) * rise(mine - t, 0.1), breath: 0.8, jitter: 0.016,
    };
  }), 0.4), 1.6, 0.1);
}

/** Ohhh. So close. */
function pity(random) {
  return drive(scale(stand(random, 0.62, 9, (hz, size, late) => {
    const long = random.between(0.46, 0.56) - late, open = row => along([[0, row[0] * size], [0.12, row[1] * size], [long, row[2] * size]]);
    return {
      long, pitch: along([[0, 1.25 * hz], [0.1, 1.32 * hz], [long, 0.62 * hz]]), mouth: [[open([560, 640, 400]), 5, 1.2], [open([900, 960, 760]), 6, 1], [2400 * size, 6, 0.35]],
      gain: t => rise(t, 0.05) * rise(long - t, 0.3), breath: 0.6,
    };
  }), 0.4), 1.6, 0.1);
}

/** Their own shot. The whole stand goes "ohhh!" and claps. */
function crowd(random) {
  const out = stand(random, 0.9, 9, (hz, size, late) => {
    const long = 0.66 - late, peak = random.between(0.16, 0.24), top = random.between(1.3, 1.53), open = row => along([[0, row[0] * size], [peak, row[1] * size], [long, row[2] * size]]);
    return {
      long, pitch: along([[0, hz], [peak, top * hz], [0.5 * long, 0.94 * top * hz], [long, 0.72 * hz]]),
      mouth: [[open([480, 610, 430]), 5, 1.1], [open([860, 980, 800]), 6, 1], [2500 * size, 6, 0.35]], gain: t => rise(t, 0.05) * rise(long - t, 0.32),
    };
  });
  const claps = blank(0.9);
  for (let k = 0; k < 16; k++) {
    add(claps, filter(slap(random, { low: 700, high: 4200, tau: 0.006 }), "band", random.between(900, 1900), 1.2), 0.08 + 0.74 * (k / 16) + random.between(-0.02, 0.02), random.between(0.9, 1.8));
  }
  return add(drive(scale(out, 0.35), 1.6, 0.1), claps);
}

/** The point of the match. They're on their feet, and somebody up there can whistle with two fingers. */
function roar(random) {
  const long = 1.5, out = stand(random, long, 14, (hz, size, late) => {
    const mine = random.between(1.05, 1.3) - late, top = random.between(1.6, 2.1), open = row => along([[0, row[0] * size], [0.12, row[1] * size], [mine, row[2] * size]]);
    return {
      long: mine, pitch: along([[0, 1.1 * hz], [0.14, top * hz], [0.6 * mine, 0.97 * top * hz], [mine, 0.8 * hz]]),
      mouth: [[open([420, 830, 640]), 5, 1.2], [open([1500, 1380, 1100]), 6, 1.1], [open([2500, 2650, 2400]), 6, 0.7]],
      gain: t => rise(t, 0.05) * rise(mine - t, 0.55), rough: () => 0.16, breath: 0.7,
    };
  });
  const whistle = (seconds, line) => {
    let turned = 0;
    const air = new Filter();
    return make(seconds, t => {
      turned += line(t) / RATE;
      return (Math.sin(TAU * turned) + 0.5 * air.step(random.noise(), line(t), 6).band) * rise(t, 0.02) * rise(seconds - t, 0.05);
    });
  };
  add(out, whistle(0.2, along([[0, 1500], [0.2, 2850]])), 0.3, 0.9);
  add(out, whistle(0.36, along([[0, 1650], [0.12, 2950], [0.36, 1350]])), 0.55, 0.9);
  return add(drive(scale(out, 0.3), 1.8, 0.1), scale(applause(random, long, 75, t => rise(t, 0.2) * rise(long - t, 0.7)), 1.5));
}

export default [
  ...takes("rally", 2, caught, { dull: true }), ...takes("rally_hit", 2, hit),
  ...takes("rally_fry", 2, fry), ...takes("rally_pan", 2, pan),
  ...takes("swing_strings", 2, random => swing(random, { low: 1100, high: 5200, thin: 0.8 })),
  ...takes("swing_pan", 2, random => swing(random, { low: 600, high: 2700, flap: 22 }), { dull: true }),
  ...Object.entries(EFFORTS).flatMap(([name, said]) => takes(name, 2, (random, i) => effort(random, i, LEADS[name.split("_")[1]], said), { dull: true })),
  ...takes("swat", 2, swat), { name: "breath_1", make: random => [hold(random)], dull: true }, { name: "pity_1", make: random => [pity(random)], dull: true },
  { name: "how_rally_1", make: random => [crowd(random)], dull: true }, { name: "how_match_1", make: random => [roar(random)], dull: true },
];
