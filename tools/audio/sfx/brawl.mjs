// Whoever has lost their sword still has fists and boots. All of it is slapstick, and none of it is wet.
import { TAU, add, blank, clamp, fall, filter, Filter, make, ring, rise, turning } from "../dsp.mjs";
import { crack, slap, snaps, takes, thump } from "../parts.mjs";

// --- Fists ---

/** It lets go. The sleeve cracks at the end of the arm, the way they do in old kung-fu films. */
function punch(random, i) {
  const out = blank(0.26), arm = 0.065, air = new Filter(), band = turning(), hz = 620 + 60 * i;
  add(out, make(0.12, t => Math.sin(band(95 + 420 * fall(t, 0.02))) * rise(t, 0.001) * fall(t, 0.028)), 0, 0.7);
  add(out, make(0.24, t => air.step(random.noise(), hz * 4.5 ** clamp(t / arm, 0, 1), 1.5).band
    * (t < arm ? (t / arm) ** 1.4 : fall(t - arm, 0.032)) * rise(0.24 - t, 0.05)), 0, 1.3);
  for (const [late, gain] of [[0, 1], [0.0045, 0.6]]) add(out, crack(random, { low: 1500, high: 8000, tau: 0.0024, click: 0.15 }), arm + late, gain);
  return add(out, slap(random, { low: 600, high: 5200, tau: 0.007 }), arm, 0.8);
}

/** Fist meets fist and neither gives. It comes back off one wall, and then the other. */
function clash(random, i) {
  const hit = blank(0.22), hz = 262 - 16 * i;
  add(hit, ring(0.2, [[hz, 0.032, 1], [hz * 1.71, 0.024, 1, 1], [hz * 2.83, 0.016, 0.9, 2], [hz * 4.42, 0.009, 0.7, 3]]), 0, 0.7);
  add(hit, crack(random, { low: 900, high: 7500, tau: 0.0042, click: 0.9 }), 0, 1.5);
  add(hit, slap(random, { low: 500, high: 5600, tau: 0.012 }), 0, 1.2);
  add(hit, thump(0.18, { floor: 78, drop: 190, sag: 30, hold: 0.007, tau: 0.035 }), 0, 0.4);
  const out = add(blank(0.62), hit);
  for (const [k, at] of [0.115, 0.235, 0.36].entries()) add(out, filter(hit, "low", 2600 / (k + 1) ** 0.5), at, 0.42 * 0.55 ** k);
  return out;
}

// --- Boots ---

const CURL = 0.28, DROP = 0.8, PIP = 0.08; // Fighter.CURL_TIME and DIVE_TIME, and how soon the whistle turns round

/**
 * A slide whistle: up in a blink, and then down. It gives slowly while they hang there and drops when they do. The boots
 * mostly land a third of a second after it starts, and by then it's an octave lower, so whoever is under them knows.
 */
function dive(random, i) {
  const long = CURL + DROP, top = 2350 * (1 - 0.06 * i), turn = turning(), near = new Filter(), far = new Filter();
  return make(long, t => {
    const octaves = t < PIP ? 0.7 * (1 - rise(t, PIP)) : 0.5 * rise(t - PIP, CURL - PIP) + 1.9 * (1 - fall(Math.max(0, t - CURL), 0.25));
    const f = top * 0.5 ** octaves * (1 + 0.007 * Math.sin(TAU * 7.5 * t)), p = turn(f);
    const x = random.noise(), air = near.step(x, f, 9).band * 1.5 + far.step(x, f * 2.9, 3).band * 0.5;
    return (Math.sin(p) + 0.1 * Math.sin(2 * p) + 0.22 * Math.sin(3 * p) + air * (0.22 + 1.2 * fall(t, 0.015))) * rise(t, 0.01) * rise(long - t, 0.15);
  });
}

/** Spurs. The little wheels are loose, so they go on after the boots have stopped. */
function spurs(random, count = 5) {
  const out = blank(0.3);
  for (let k = 0, at = 0; k < count; k++, at += random.between(0.018, 0.034)) {
    const hz = random.between(3700, 4700);
    add(out, ring(0.12, [[hz, 0.028, 1, k], [hz * 1.47, 0.018, 0.7, 2 * k], [hz * 2.09, 0.01, 0.5, 3 * k]]), at, 0.8 ** k * random.between(0.7, 1));
  }
  return out;
}

/** Nobody there. So it's the floor that breaks, like a thick tile, and the pieces come down again and bounce. */
function thud(random, i) {
  const out = blank(0.75), dirt = new Filter();
  add(out, thump(0.24, { floor: 60 + 4 * i, drop: 140, sag: 34, hold: 0.01, tau: 0.036, push: 2.6 }), 0, 0.6);
  add(out, make(0.12, t => dirt.step(random.noise(), 600 + 2400 * fall(t, 0.014), 0.8).low * fall(t, 0.018) * rise(t, 0.0008)), 0, 1.6);
  // It goes under one heel, then under the other, and then between the two.
  for (const [at, hz, gain] of [[0, 390, 1], [0.012, 515, 0.8], [0.031, 312, 0.75]]) {
    add(out, crack(random, { low: 900, high: 5200, tau: 0.003, click: 0.6 }), at, 1.05 * gain);
    add(out, ring(0.14, [[hz, 0.024, 1, 0], [hz * 2.31, 0.018, 0.8, 1], [hz * 3.87, 0.011, 0.7, 2]]), at, 0.75 * gain);
  }
  // It crumbles, and splinters shoot up all round the boots, each one shorter and higher than the last.
  add(out, snaps(random, { count: 40, spread: 0.15, low: 900, high: 3600, dry: 0.006 }), 0.045, 0.75);
  for (let k = 0, at = 0.035; k < 13; k++, at += random.between(0.004, 0.011)) {
    const hz = 900 * 3.6 ** (k / 12) * random.between(0.92, 1.08);
    add(out, ring(0.04, [[hz, 0.006, 1, k], [hz * 1.71, 0.004, 0.6, 2 * k]]), at, 0.25 * random.between(0.6, 1));
    add(out, crack(random, { low: hz, high: hz * 2.4, tau: 0.0016, click: 0.3 }), at, 0.3);
  }
  for (const [at, pitch] of [[0.21, 1450], [0.275, 2100], [0.335, 1150], [0.39, 1700]]) {
    let t = at + random.between(-0.01, 0.01), gap = random.between(0.055, 0.07), hz = pitch * random.between(0.94, 1.06);
    for (let k = 0; k < 3; k++, t += gap, gap *= 0.62, hz *= 1.04) {
      add(out, ring(0.06, [[hz, 0.012, 1, 0], [hz * 2.6, 0.006, 0.7, 1]]), t, 0.6 * 0.7 ** k);
      add(out, crack(random, { low: hz * 0.9, high: hz * 3.2, tau: 0.009, click: 0.4 }), t, 1.15 * 0.7 ** k);
    }
  }
  return add(out, spurs(random), 0.05, 0.2);
}

const dull = true;

export default [
  ...takes("punch", 3, punch, { dull }), ...takes("clash", 2, clash, { dull }), ...takes("dive", 2, dive, { dull }), ...takes("thud", 2, thud, { dull }),
];
