// The modes where a knockout isn't the point. Somebody scores twice a second in two of them, so the
// points are single notes and the game gives them their tune: it climbs with the score, and each side
// has its own part of the scale.
import { TAU, add, blank, drive, fall, Filter, make, mix, ring, rise, shape, turning } from "../dsp.mjs";
import { clunk, crack, slap, takes, thump } from "../parts.mjs";
import { along, gold, shake, throat } from "../voices.mjs";

const NOTE = 659.26; // E5, for every point.
const BAR = 440; // What the bar of gold rings at, whatever happens to it.
const HEAVE = 0.28; // Fighter.HEAVE_TIME
const CREAK = 1 / 6, JOIN = 0.06; // STRAIN_GAP in sound.gd, and how long one piece takes to hand over to the next

/** Hot Rock: a drop of water falls on it. The stone rings, and the steam spits and sings the same note. */
function hot(random) {
  const long = 0.27, out = blank(long + 0.02), reeds = [[2, 1, new Filter()], [3, 0.8, new Filter()], [5, 0.7, new Filter()], [8, 0.5, new Filter()]];
  add(out, ring(long, [[NOTE, 0.08, 1], [NOTE * 1.006, 0.065, 0.5, 1], [NOTE * 2.76, 0.04, 0.6], [NOTE * 5.4, 0.015, 0.4]]));
  add(out, make(0.005, t => random.noise() * fall(t, 0.0009)), 0, 0.7);
  return add(out, make(long, t => {
    const x = random.noise() + (random() < 0.009 ? random.noise() * 9 : 0);
    let steam = 0;
    for (const [k, gain, reed] of reeds) steam += gain * reed.step(x, NOTE * k, 5).band;
    return steam * rise(t, 0.006) * rise(long - t, 0.4 * long) ** 1.2;
  }), 0.004, 1.8);
}

/** Gate Run: the bell at the end of a boxing round. Ding! A hand on it, and ding! */
function bout(random) {
  const gap = 0.16, out = blank(gap + 0.4);
  for (const [at, long] of [[0, 0.12], [gap, 0.38]]) {
    add(out, shape(ring(long, [
      [NOTE, 0.11, 1], [NOTE * 1.51, 0.09, 0.6, 1], [NOTE * 2.41, 0.1, 0.9, 2], [NOTE * 3.93, 0.08, 0.7], [NOTE * 5.7, 0.05, 0.5, 1], [NOTE * 7.9, 0.02, 0.3],
    ]), t => rise(long - t, 0.02)), at);
    add(out, clunk(random, 380, { tau: 0.006, bright: 0.9 }), at, 0.6);
  }
  return out;
}

/** Gold Rush: a coin flicked off a thumb. It rings on and off as it turns over, and it never gets quieter. */
function flick(random) {
  const long = 0.32, out = blank(long + 0.02), hz = NOTE * 4;
  const spin = ring(long, [[hz / 2, 0.5, 1.2], [hz, 0.5, 1], [hz * 1.5, 0.4, 0.6, 1], [hz * 2.32, 0.3, 0.5, 2]]);
  let turn = 0;
  add(out, clunk(random, 900, { tau: 0.003, bright: 0.6 }), 0, 0.5);
  return add(out, shape(spin, t => {
    turn += mix(14, 22, t / long) / 48000;
    return (0.15 + 0.85 * (0.5 + 0.5 * Math.cos(TAU * turn)) ** 1.5) * rise(t, 0.001) * rise(long - t, 0.015);
  }), 0.002);
}

/** "Hup!" The gold's dragged off the stone and lands on a shoulder. */
function hup(random, i) {
  const out = blank(0.5), scrape = new Filter(), grit = shake(random, 190), long = 0.17, up = 1.3 - 0.1 * i;
  add(out, make(0.2, t => scrape.step(random.noise() * (0.3 + Math.abs(grit())), mix(1300, 3400, t / 0.2), 2.2).band * rise(t, 0.006) * rise(0.2 - t, 0.05)), 0, 2.6);
  add(out, gold(random, 0.2, BAR, { long: 0.05 }), 0.004, 0.9);
  add(out, drive(throat(random, long, along([[0, 170 * up], [0.04, 260 * up], [0.1, 330 * up], [long, 250 * up]]), [
    [along([[0, 480], [0.05, 640], [0.11, 600], [long, 420]]), 4, 1.2], [along([[0, 1300], [0.06, 1180], [long, 900]]), 5, 1.1], [2600, 6, 0.7],
  ], { gain: t => rise(t, 0.012) * rise(long - t, 0.025), rough: () => 0.2, width: 0.08, jitter: 0.012, breath: 0.5 }), 2.4, 0.2), 0.1, 1.7);
  add(out, slap(random, { low: 160, high: 1600, tau: 0.018 }), 0.27, 1);
  add(out, thump(0.14, { floor: 105, drop: 160, sag: 20, hold: 0.008, tau: 0.03, push: 2 }), 0.27, 0.7);
  return add(out, gold(random, 0.2, 2 * BAR, { long: 0.055 }), 0.275, 0.9);
}

/** It lands on an edge and goes round and round on it like a dropped lid, quicker and quicker, until it lies still. */
function roll(random) {
  const long = 0.85, out = blank(long + 0.05), sides = [BAR, 1.12 * BAR].map(hz => gold(random, long, hz, { long: 2 })), stone = new Filter(), knocks = [];
  let turn = 0;
  add(out, gold(random, 0.3, BAR, { long: 0.08 }), 0, 0.9);
  add(out, clunk(random, 330, { tau: 0.016, bright: 0.8 }), 0, 0.9);
  add(out, crack(random, { low: 900, high: 4200, tau: 0.004, click: 0.6 }), 0, 0.63);
  add(out, make(long, t => {
    const before = Math.floor(turn), n = Math.round(t * 48000);
    turn += mix(8, 26, (t / long) ** 2) / 48000;
    if (Math.floor(turn) > before) knocks.push(t);
    const near = 0.5 + 0.5 * Math.cos(TAU * turn), [one, other] = [near, 1 - near].map(x => 0.25 + 0.75 * x ** 1.5);
    return (one * (sides[0][n] ?? 0) + 0.7 * other * (sides[1][n] ?? 0) + 1.2 * stone.step(random.noise(), 2600, 1.5).band * (0.3 + near)) * rise(t, 0.05) * rise(long - t, 0.03);
  }));
  for (const at of knocks) add(out, clunk(random, 420, { tau: 0.007, bright: 0.8 }), at);
  return out;
}

/** A strongman with his mouth shut. */
const groan = (random, long, hz, formants, gain) => drive(throat(random, long, hz, [
  [formants[0], 3.5, 1.2], [formants[1], 4.5, 1], [2500, 5, 0.8],
], { gain, rough: () => 0.38, width: 0.07, jitter: 0.03, breath: 0.5 }), 2.4, 0.2);

/** Steam through the two holes of a kettle's spout. They're a minor third apart, because it isn't happy. */
function kettle(random, long, hz, gain) {
  const holes = [[1, 1], [1.2, 0.75]].map(([k, level]) => [k, level, turning(), shake(random, 45), new Filter()]), steam = new Filter(), spit = shake(random, 30);
  return make(long, t => {
    const x = random.noise();
    let y = 0.56 * steam.step(x, 5200, 0.8).band * (1 + 0.5 * spit());
    for (const [k, level, turn, sway, blow] of holes) {
      const now = hz(t) * k * (1 + 0.02 * sway()), p = turn(now);
      y += level * (Math.sin(p) + 0.35 * Math.sin(2 * p + 0.6) + 0.16 * Math.sin(3 * p + 1.1) + 1.2 * blow.step(x, now, 5).band);
    }
    return y * gain(t);
  });
}

/** The gold goes back over somebody's head. They go red, and steam comes out of their ears. By the time the gold's
 * white-hot they whistle like a kettle. */
function heave(random, i) {
  const long = HEAVE + 0.12, out = blank(long + 0.02), back = t => Math.min(1, t / HEAVE), [low, high] = [112 + 6 * i, 190 + 8 * i];
  const swell = start => t => rise(t, 0.012) * mix(start, 1, back(t)) * rise(long - t, 0.09);
  add(out, kettle(random, long, t => 2 * BAR * 3 ** back(t) ** 0.7, swell(0.85)), 0, 0.5);
  add(out, groan(random, long, along([[0, low], [0.08, mix(low, high, 0.55)], [HEAVE, high], [long, 0.98 * high]]), [
    along([[0, 300], [HEAVE, 430]]), along([[0, 1000], [HEAVE, 1450]]),
  ], swell(0.75)), 0, 0.8);
  return add(out, gold(random, 0.2, 2 * BAR, { long: 0.05 }), 0, 0.7);
}

/** It's still up there, and the lid's rattling. Each of these fades into the next, and the game plays them higher and
 * higher. */
function boil(random, i) {
  const long = CREAK + JOIN, out = blank(long), up = [1, 1.012, 0.99][i], fade = t => (rise(t, JOIN) * rise(long - t, JOIN)) ** 0.5;
  const shaking = (hz, deep) => along([[0, hz * (1 - deep)], [0.08, hz * (1 + deep)], [long, hz * (1 - deep)]]);
  add(out, kettle(random, long, shaking(6 * BAR * up, 0.04), t => fade(t) * (0.8 + 0.2 * Math.sin(TAU * 24 * t))), 0, 0.5);
  add(out, groan(random, long, shaking(196, 0.04), [430, 1450], fade), 0, 0.8);
  for (let k = 0; k < 4; k++) add(out, clunk(random, 900 * up * (k % 2 ? 1.15 : 1), { tau: 0.007, bright: 0.9 }), JOIN / 2 + k * CREAK / 4, 0.8);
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

/** A torch catches: one puff, like lighting the gas. */
function torch(random) {
  const long = 0.12, flame = new Filter(), body = new Filter(), hz = along([[0, 420], [0.03, 2300], [0.07, 1500], [long, 700]]);
  return make(long, t => {
    const x = random.noise();
    return (1.6 * flame.step(x, hz(t), 1.1).band + 1.4 * body.step(x, 160, 0.9).band) * rise(t, 0.02) * rise(long - t, 0.07);
  });
}

const dull = true;

export default [
  ...takes("point_desk", 1, hot), ...takes("point_run", 1, bout, { dull }), ...takes("point_pay", 1, flick, { dull }),
  ...takes("carry", 2, hup, { dull }), ...takes("carry_catch", 2, caught, { dull }), ...takes("carry_snatch", 1, yoink),
  ...takes("heave", 2, heave, { dull }), ...takes("boil", 3, boil, { dull }), ...takes("hurl", 2, hurl, { dull }),
  ...takes("drop", 1, roll), ...takes("move", 1, torch, { dull }),
];
