// The modes where a knockout isn't the point. Somebody scores twice a second in two of them, so the
// points are single notes and the game gives them their tune: it climbs with the score, and each side
// has its own part of the scale.
import { TAU, add, blank, drive, fall, Filter, make, mix, ring, rise, shape, turning } from "../dsp.mjs";
import { clunk, crack, slap, takes, thump } from "../parts.mjs";
import { along, gold, shake, throat } from "../voices.mjs";

const NOTE = 659.26; // E5, for every point.
const BAR = 440; // What a bar of gold rings at, whatever happens to it.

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

/** "HNNN-GUH!" A bar of gold is no snowball. It turns over four times, a fat whup each, and glints when the flat side comes
 * round. */
function hurl(random, i) {
  const out = blank(0.8), low = 1 - 0.06 * i;
  add(out, drive(throat(random, 0.23, along([[0, 128 * low], [0.05, 215 * low], [0.12, 300 * low], [0.23, 130 * low]]), [
    [along([[0, 330], [0.06, 420], [0.1, 820], [0.23, 560]]), 4, 1.2], [along([[0, 950], [0.06, 1050], [0.11, 1380], [0.23, 1000]]), 5, 1.1], [2500, 6, 0.8],
  ], { gain: t => (0.5 + 0.5 * rise(t - 0.06, 0.03)) * rise(t, 0.01) * rise(0.23 - t, 0.08), rough: () => 0.4, width: 0.07, jitter: 0.03, breath: 0.6 }), 2.8, 0.2), 0, 1.1);
  for (let k = 0, at = 0.17; k < 4; k++) {
    const long = 0.1 + 0.014 * k, wide = new Filter(), deep = new Filter(), fades = 0.86 ** k;
    add(out, make(long, t => {
      const face = Math.sin(Math.PI * t / long) ** 1.5, x = random.noise();
      return (wide.step(x, mix(500, 1750, face), 1.3).band + 0.8 * deep.step(x, mix(150, 420, face), 1.6).band) * face;
    }), at, 2.6 * fades);
    add(out, gold(random, 0.16, 2 * BAR, { long: 0.035 }), at + 0.45 * long, 0.55 * fades);
    at += long;
  }
  return out;
}

/** Lips and air: one line of a whistle. */
function lips(random, line, long) {
  const turn = turning(), air = new Filter();
  return make(long, t => {
    const hz = line(t), phase = turn(hz);
    return (Math.sin(phase) + 0.12 * Math.sin(2 * phase) + 0.5 * air.step(random.noise(), hz, 6).band) * rise(t, 0.018) * rise(long - t, 0.03);
  });
}

/** Two hands clap shut round it, and whoever threw it gets a wolf whistle. */
function caught(random, i) {
  const out = blank(0.62), up = 1 + 0.07 * i;
  add(out, slap(random, { low: 200, high: 2600, tau: 0.016 }), 0, 1.1);
  add(out, thump(0.16, { floor: 96, drop: 150, sag: 20, hold: 0.006, tau: 0.026, push: 2 }), 0, 0.5);
  add(out, gold(random, 0.22, BAR, { long: 0.06 }), 0.002, 0.6);
  add(out, lips(random, along([[0, 1050 * up], [0.05, 1250 * up], [0.13, 2350 * up]]), 0.13), 0.07, 0.5);
  return add(out, lips(random, along([[0, 1150 * up], [0.09, 1950 * up], [0.13, 1900 * up], [0.28, 820 * up]]), 0.28), 0.235, 0.55);
}

/** "YOINK!" A string is plucked and pulled tight with it. */
function yoink(random) {
  const out = blank(0.5), long = 0.21, turn = turning(), pitch = along([[0, 250], [0.05, 285], [0.17, 940], [long, 1010]]);
  add(out, drive(throat(random, long, pitch, [
    [along([[0, 290], [0.03, 420], [0.07, 560], [0.14, 640], [0.18, 900], [long, 960]]), 3.5, 1.2], [along([[0, 2150], [0.045, 980], [0.08, 960], [0.15, 2150], [long, 1700]]), 5, 1.3], [2900, 6, 0.8],
  ], { gain: t => rise(t, 0.008) * rise(long - t, 0.03), width: 0.08, jitter: 0.004, breath: 0.25 }), 2.2, 0.15), 0, 1.2);
  add(out, make(0.26, t => {
    const phase = turn(pitch(Math.min(t, long)));
    return (Math.sin(phase) + 0.6 * Math.sin(2 * phase + 1) + 0.4 * Math.sin(3 * phase) + 0.25 * Math.sin(5 * phase)) * rise(t, 0.001) * fall(t, 0.09) * rise(0.26 - t, 0.02);
  }), 0, 0.35);
  add(out, crack(random, { low: 1500, high: 5200, tau: 0.003, click: 0.5 }), long + 0.004, 0.8);
  add(out, slap(random, { low: 300, high: 3200, tau: 0.01 }), long + 0.004, 0.5);
  return add(out, gold(random, 0.26, 2 * BAR, { long: 0.09 }), long + 0.012, 0.8);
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
  ...takes("carry", 1, scoop, { dull }), ...takes("carry_catch", 2, caught, { dull }), ...takes("carry_snatch", 1, yoink), ...takes("hurl", 2, hurl, { dull }),
  ...takes("drop", 1, spill), ...takes("move", 1, torch, { dull }),
];
