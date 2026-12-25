// The modes where a knockout isn't the point. Somebody scores twice a second in two of them, so the
// points are single notes and the game gives them their tune: it climbs with the score, and each side
// has its own part of the scale.
import { TAU, add, blank, fall, Filter, make, mix, ring, rise, shape } from "../dsp.mjs";
import { clunk, slap, takes } from "../parts.mjs";
import { shake } from "../voices.mjs";

const NOTE = 659.26; // E5, for every point.

/** Hot Rock: the stone's hot enough to sing when somebody stands on it, and to sizzle. */
function hot(random) {
  const out = blank(0.45), fat = new Filter();
  add(out, ring(0.42, [[NOTE, 0.085, 1], [NOTE * 1.006, 0.07, 0.5, 1], [NOTE * 2.76, 0.04, 0.55], [NOTE * 5.4, 0.015, 0.4]]));
  add(out, make(0.005, t => random.noise() * fall(t, 0.0009)), 0, 0.7);
  return add(out, make(0.36, t => fat.step(random.noise() * 0.3 + (random() < 0.012 ? random.noise() * 5 : 0), 5000, 0.8).band * rise(t, 0.03) * fall(t, 0.09)), 0.01, 0.9);
}

/** Gate Run: the bell at the end of a boxing round, hit twice. */
function bout(random) {
  const out = blank(0.6);
  for (const [at, gain] of [[0, 1], [0.1, 0.8]]) {
    add(out, ring(0.48, [
      [NOTE, 0.11, 1], [NOTE * 1.51, 0.07, 0.5, 1], [NOTE * 2.41, 0.08, 0.8, 2], [NOTE * 3.93, 0.05, 0.6], [NOTE * 5.7, 0.025, 0.4, 1], [NOTE * 7.9, 0.012, 0.3],
    ]), at, gain);
    add(out, clunk(random, 380, { tau: 0.006, bright: 0.9 }), at, 0.5 * gain);
  }
  return out;
}

/** Gold Rush: a coin flicked off a thumb, ringing on and off as it turns over. */
function flick(random) {
  const out = blank(0.5), hz = NOTE * 4, long = 0.45;
  const spin = ring(long, [[hz, 0.12, 1], [hz * 1.5, 0.08, 0.5, 1], [hz * 2.32, 0.04, 0.4, 2], [hz / 2, 0.05, 0.5]]);
  add(out, clunk(random, 900, { tau: 0.003, bright: 0.5 }), 0, 0.5);
  return add(out, shape(spin, t => (0.55 + 0.45 * Math.cos(TAU * 28 * t)) * rise(t, 0.001) * rise(long - t, 0.05)), 0.002);
}

/** One coin touching something hard, or another coin. */
const clink = random => {
  const hz = random.octaves(2300, 5600);
  return add(ring(0.08, [[hz, 0.014, 1, random() * TAU], [hz * 1.53, 0.009, 0.6, random() * TAU], [hz * 2.37, 0.005, 0.5, random() * TAU]]), make(0.002, t => random.noise() * fall(t, 0.0004)), 0, 0.5);
};

/** Three coins, each one higher than the last, and the whole sack goes over a shoulder. */
function scoop(random) {
  const out = blank(0.5), cloth = new Filter(), grit = shake(random, 260);
  for (const [k, hz] of [1318.51, 1975.53, 2637.02].entries()) {
    add(out, ring(0.26, [[hz, 0.04 + 0.014 * k, 1, k], [hz * 1.53, 0.022, 0.55, 2 * k], [hz * 2.37, 0.012, 0.4, k], [hz / 2, 0.02, 0.35]]), 0.08 * k, 0.75 + 0.12 * k);
    add(out, clink(random), 0.08 * k, 0.35);
  }
  add(out, make(0.32, t => cloth.step(random.noise(), mix(420, 1300, t / 0.32), 1).band * (0.4 + 0.8 * Math.abs(grit())) * Math.sin(Math.PI * t / 0.32) ** 1.3), 0, 0.6);
  return add(out, slap(random, { low: 160, high: 1300, tau: 0.02 }), 0.27, 0.6);
}

/** The sack rips open, and the gold goes everywhere. */
function spill(random) {
  const out = blank(0.85), cloth = new Filter(), rip = 0.17;
  let phase = 0;
  add(out, make(rip, t => {
    phase += mix(105, 210, t / rip) / 48000;
    return cloth.step(random.noise(), mix(1500, 3600, t / rip), 1.1).band * (0.25 + fall(phase % 1, 0.22)) * rise(t, 0.004) * rise(rip - t, 0.02);
  }), 0, 1.5);
  // Every coin bounces, sooner and quieter each time.
  for (let k = 0; k < 11; k++) {
    let at = 0.09 + 0.045 * k + 0.04 * random(), gap = random.between(0.07, 0.12), loud = random.between(0.5, 1);
    for (const one = clink(random); at < 0.76 && loud > 0.08; at += gap, gap *= 0.68, loud *= 0.6) add(out, one, at, loud * 0.7);
  }
  return out;
}

/** A torch catches: a breath in, a whoomp, and it flickers. */
function torch(random) {
  const long = 0.6, flame = new Filter(), flicker = shake(random, 17), body = new Filter();
  const out = make(long, t => {
    const x = random.noise(), lit = rise(t, 0.05) * (fall(Math.max(0, t - 0.06), 0.09) + 0.45 * (1 + 0.6 * flicker()) * rise(t, 0.1)) * rise(long - t, 0.35);
    return (flame.step(x, 380 + 1500 * fall(Math.abs(t - 0.05), 0.05), 0.8).band * 1.3 + body.step(x, 150, 0.9).band * 1.8) * lit;
  });
  for (let k = 0; k < 9; k++) add(out, make(0.004, t => random.noise() * fall(t, 0.0007)), 0.05 + 0.45 * random(), random.between(0.15, 0.5));
  return out;
}

const dull = true;

export default [
  ...takes("point_desk", 1, hot), ...takes("point_run", 1, bout, { dull }), ...takes("point_pay", 1, flick, { dull }),
  ...takes("carry", 1, scoop, { dull }), ...takes("drop", 1, spill), ...takes("move", 1, torch, { dull }),
];
