// Out of shots, so it's fists and boots. All of it is slapstick: an arm winds up like old elastic, a gun
// bounces off a hollow head, and jumping on somebody sounds like a slide whistle and a jaw harp. None of it
// is wet. The knockout that follows sees to that.
import { TAU, add, blank, clamp, drive, fall, filter, Filter, make, mix, ring, rise, turning } from "../dsp.mjs";
import { clunk, crack, lump, slap, snaps, takes, thump } from "../parts.mjs";
import { along, bell, throat } from "../voices.mjs";

// --- Fists ---

const WINDUP = 0.28; // Fighter.WINDUP_TIME
const CREAK = 1 / 6, JOIN = 0.06; // STRAIN_GAP in sound.gd, and how long one creak takes to hand over to the next

/** Old elastic. It sticks and slips instead of stretching, and nobody would mistake that for a good sign. */
const elastic = (random, seconds, hz, tight, options) => drive(throat(random, seconds, hz, [
  [t => mix(620, 1250, tight(t)), 3, 1], [t => mix(1500, 2700, tight(t)), 5, 1.8], [t => mix(3100, 4600, tight(t)), 5, 1.5],
], { width: 0.045, jitter: 0.05, breath: 0.5, ...options }), 1.8, 0.2);

/** Knuckles crack and an arm goes back, further than arms go. The punch can't come before the top note does. */
function windup(random, i) {
  const long = WINDUP + 0.12, tight = t => rise(t, WINDUP), up = 1 + 0.05 * i;
  const out = elastic(random, long, t => 135 * up * 3.7 ** tight(t) ** 1.1, tight, {
    gain: t => rise(t, 0.012) * mix(0.9, 1, tight(t)) * rise(long - t, 0.09), rough: t => 0.5 * (1 - tight(t)),
  });
  // Everyone knows what somebody cracking their knuckles is about to do.
  for (const [k, at] of [0, 0.019, 0.031, 0.056].entries()) {
    add(out, snaps(random, { count: 3, spread: 0.002, low: 1250 + 130 * k, high: 2300, dry: 0.0055 }), at, [1.6, 1, 1.3, 0.8][k]);
  }
  return out;
}

/**
 * It's still back there, shaking. Each of these fades into the next, so it never lets up. The game plays them higher and
 * higher, so they start out slack and end up right where ears are sharpest.
 */
function strain(random, i) {
  const long = CREAK + JOIN, up = [1, 1.02, 0.98][i];
  return elastic(random, long, along([[0, 382 * up], [0.08, 442 * up], [long, 387 * up]]), () => 0, {
    gain: t => (rise(t, JOIN) * rise(long - t, JOIN)) ** 0.5 * (0.8 + 0.2 * Math.sin(TAU * 24 * t)), rough: () => 0.3,
  });
}

/** It lets go. The sleeve cracks at the end of the arm, the way they do in old kung-fu films. */
function punch(random, i) {
  const out = blank(0.26), arm = 0.065, air = new Filter(), band = turning(), hz = 620 + 60 * i;
  add(out, make(0.12, t => Math.sin(band(95 + 420 * fall(t, 0.02))) * rise(t, 0.001) * fall(t, 0.028)), 0, 0.7);
  add(out, make(0.24, t => air.step(random.noise(), hz * 4.5 ** clamp(t / arm, 0, 1), 1.5).band
    * (t < arm ? (t / arm) ** 1.4 : fall(t - arm, 0.032)) * rise(0.24 - t, 0.05)), 0, 1.3);
  for (const [late, gain] of [[0, 1], [0.0045, 0.6]]) add(out, crack(random, { low: 1500, high: 8000, tau: 0.0024, click: 0.15 }), arm + late, gain);
  return add(out, slap(random, { low: 600, high: 5200, tau: 0.007 }), arm, 0.8);
}

/** An empty gun leaves, end over end, with something loose inside it. */
function toss(random, i) {
  const out = blank(0.46), gap = 0.088 - 0.006 * i;
  add(out, slap(random, { low: 900, high: 5200, tau: 0.005 }), 0, 0.35);
  for (let k = 0; k < 5; k++) {
    const air = new Filter(), gone = 0.7 ** k;
    add(out, make(0.085, t => air.step(random.noise(), 1150 - 90 * k + 500 * Math.sin(Math.PI * t / 0.085), 1.6).band * Math.sin(Math.PI * t / 0.085) ** 2), k * gap, 1.5 * gone);
    add(out, clunk(random, 1750 * random.between(0.95, 1.05), { tau: 0.005, bright: 0.8 }), k * gap + 0.05, 0.3 * gone);
  }
  return out;
}

/** The gun lands like a dropped spanner: every hop is shorter and higher than the last, until it buzzes and lies still. */
function clatter(random, i) {
  const out = blank(0.42);
  for (let k = 0, at = 0, wait = 0.098 + 0.008 * i, gain = 1; k < 9; k++, at += wait, wait *= 0.66, gain *= 0.84) {
    const hz = 1950 * 1.07 ** k * random.between(0.97, 1.03), tau = mix(0.02, 0.007, k / 8);
    add(out, crack(random, { low: 1900, high: 5200, tau: 0.0042, click: 0.35 }), at, 1.3 * gain);
    add(out, ring(0.14, [[hz, tau, 1], [hz * 1.37, tau * 0.8, 0.9, 1], [hz * 1.83, tau * 0.6, 0.7, 2], [hz * 0.43, tau * 0.6, 0.5, 3]]), at, 0.5 * gain);
    if (k < 2) add(out, clunk(random, 820, { tau: 0.009, bright: 0.6 }), at, 0.55 * gain);
  }
  return out;
}

/** One bird. It says tweet. */
function tweet(up) {
  const long = 0.07, turn = turning(), hz = along([[0, 2700 * up], [0.022, 4100 * up], [long, 3000 * up]]);
  return make(long, t => Math.sin(turn(hz(t))) * Math.sin(Math.PI * t / long) ** 0.8);
}

/** The gun meets a head. The head is hollow, the gun falls off it, and three birds start going round. */
function clonk(random, i) {
  const out = blank(0.82), skull = turning(), bone = turning(), hz = [540, 590, 500][i];
  add(out, drive(make(0.3, t => {
    const f = hz * (1 + 0.4 * fall(t, 0.011));
    return (Math.sin(skull(f)) + 0.4 * Math.sin(bone(f * 2.71)) * fall(t, 0.02)) * rise(t, 0.0007) * fall(t, 0.055);
  }), 1.8, 0.25));
  add(out, lump(random, { low: 1300, high: 6500, count: 16, tau: 0.03, slope: 0.4 }), 0, 0.16);
  add(out, clatter(random, i), 0.21, 0.4);
  // They fly in a circle, so they come closer and go away again.
  for (let k = 0; k < 6; k++) add(out, tweet([1, 0.84, 1.12][k % 3]), 0.13 + 0.1 * k, 0.6 * (0.75 + 0.25 * Math.cos(TAU * k / 3)) * (1 - 0.11 * k));
  return out;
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

/** They won't be needing what's in their pockets. */
function loot(random, i) {
  const long = 0.15, out = blank(0.2);
  for (let at = 0, k = 0; at < long; k++) {
    const s = at / long, hz = mix(2100, 4300, s) * (1 + 0.06 * i) * random.between(0.95, 1.05);
    add(out, ring(0.012, [[hz, 0.0016, 1, k], [hz * 1.62, 0.001, 0.8, 2 * k]]), at, mix(0.5, 1, s) * random.between(0.8, 1.1));
    at += 1 / mix(120, 290, s);
  }
  return add(out, clunk(random, 1500, { tau: 0.004, bright: 0.8 }), long, 0.9);
}

/** Ringside, for a knockout: ding-ding-ding. */
function bout(random) {
  const out = blank(0.8);
  for (let k = 0; k < 3; k++) {
    add(out, bell(random, 0.6, 987.77, { long: 0.2, hard: 1.5 }), k * 0.105, 0.8);
    add(out, clunk(random, 1900, { tau: 0.003, bright: 0.9 }), k * 0.105, 0.5);
  }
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

/** Two heels go through somebody's hat, and what was in it breaks like a walnut. */
function stomp(random, i) {
  const out = blank(0.38);
  add(out, thump(0.2, { floor: 74, drop: 170, sag: 30, hold: 0.006, tau: 0.032 }), 0, 0.65);
  add(out, slap(random, { low: 300, high: 4200, tau: 0.009 }), 0, 0.8);
  // It cracks as they land, and again as their weight comes down on it.
  add(out, snaps(random, { count: 24, spread: 0.05, low: 620 - 40 * i, high: 3400, dry: 0.005 }), 0, 0.9);
  add(out, snaps(random, { count: 26, spread: 0.11, low: 900, high: 4400, dry: 0.0035 }), 0.05, 0.8);
  return add(out, spurs(random), 0.06, 0.22);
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

/** A jaw harp. They've just bounced off somebody's head, and that is the noise it makes. */
function boing(random) {
  const long = 0.66, says = along([[0, 460], [0.05, 1750], [0.14, 640], [0.22, 1850], [0.31, 680], [0.4, 1600], [0.5, 620], [long, 520]]);
  const reed = throat(random, long, t => 110 * (1 + 0.09 * fall(t, 0.03)), [[says, 8, 2.2], [t => says(t) * 2.3, 7, 1.1], [240, 1.6, 0.8], [3900, 4, 0.35]], {
    gain: t => rise(t, 0.003) * fall(t, 0.24) * rise(long - t, 0.12), width: 0.028, jitter: 0.002, breath: 0.08,
  });
  return add(reed, clunk(random, 820, { tau: 0.005, bright: 0.5 }), 0, 0.12);
}

const dull = true;

export default [
  ...takes("windup", 2, windup, { dull }), ...takes("strain", 3, strain, { dull }), ...takes("punch", 3, punch, { dull }),
  ...takes("throw", 2, toss, { dull }), ...takes("clatter", 2, clatter, { dull }), ...takes("clonk", 3, clonk, { dull }), ...takes("clash", 2, clash, { dull }), ...takes("loot", 2, loot, { dull }),
  ...takes("dive", 2, dive, { dull }), ...takes("stomp", 2, stomp, { dull }), ...takes("thud", 2, thud, { dull }),
  ...takes("how_punch", 1, bout, { dull }), ...takes("how_stomp", 1, boing, { dull }),
];
