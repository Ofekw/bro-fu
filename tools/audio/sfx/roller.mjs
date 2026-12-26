// The bro-ulder: a giant stone head that lies about in the canyon until somebody shoots it. Its mouth goes round with the rest
// of it, so it screams once a turn, as soon as that's out of the dirt. Rock it bites its way through, bedrock it doesn't care
// for, and it's sorry about everyone it rolls over.
import { Filter, RATE, TAU, add, blank, clamp, convolve, drive, fall, level, loudness, make, mix, ring, rise, scale, shape, turning } from "../dsp.mjs";
import { crack, lump, snaps, takes, thump } from "../parts.mjs";
import { along, shake, throat } from "../voices.mjs";
import { stone } from "./arena.mjs";

const REV = 0.4; // How long it spins on the spot before it goes, as in game/roller.gd.
const TURN = 0.54; // How long it takes to go round once: TAU * Roller.RADIUS / Roller.SPEED.

const CAVE = ring(0.3, [[172, 0.05, 1], [291, 0.045, 0.9, 1], [437, 0.035, 0.8, 2], [655, 0.028, 0.6, 3], [983, 0.02, 0.4, 4]]);
const ECHO = scale(CAVE, 1 / Math.sqrt(CAVE.reduce((all, x) => all + x * x, 0)));

/** There's nothing in its head, and you can tell. */
function hollow(sound, much) {
  const out = blank(sound.length / RATE + 0.12);
  add(add(out, sound), convolve(sound, ECHO), 0, much);
  return out.map((x, i) => x * rise((out.length - i) / RATE, 0.08));
}

/** Its voice. `mouth` is where the three resonances are at a time in seconds. */
function speak(random, long, pitch, mouth, gain, { q, l2, l3, l4 = 0.5 * l3, rough, width, jitter, breath, push, cave }) {
  const lines = [[mouth[0], q, 1.1], [mouth[1], 1.3 * q, l2], [mouth[2], 1.6 * q, l3], [3500, 9, l4]];
  return hollow(drive(throat(random, long, pitch, lines, { gain, rough: () => rough, width, jitter, breath }), push, 0.2), cave);
}

// Two ways to scream, one with a mouth full of rock, and what it says. A search found the numbers: a listening model picked the
// ones that sound most like a giant going down a hill, and a speech recogniser the ones it could read.
const SCREAMS = [
  { hz: 177, up: 1.83, sharp: 0.925, shut: 0.0532, from: [268, 657], to: [890, 1130], f3: 2240, sway: 0.012, sing: 0.0345, beat: 7.05, q: 6.92, l2: 0.607, l3: 0.978, width: 0.0469, jitter: 0.00574, breath: 0.19, push: 2.8, rough: 0.125, cave: 0.224 },
  { hz: 172, up: 1.73, sharp: 1.19, shut: 0.0793, from: [396, 751], to: [934, 950], f3: 2030, sway: 0.0109, sing: 0.0246, beat: 5.44, q: 7.33, l2: 1.41, l3: 1.04, width: 0.0558, jitter: 0.0181, breath: 0.359, push: 4.15, rough: 0.267, cave: 0.446 },
];
const GARGLE = { hz: 129, wave: 0.223, f1: 321, f2: 990, rate: 24, loose: 0.249, deep: 0.831, mud: 0.106, grit: 0.417, q: 11.2, l2: 1.28, l3: 0.131, l4: 0, width: 0.1, jitter: 0.00763, breath: 0.74, push: 4.19, rough: 0.179, cave: 0.2 };
const SORRY = {
  hz: 109, fall: 0.814, last: 0.856, s: 0.06, air: 3850, narrow: 0.465, loud: 0.309, o: 0.0877, to: 0.0702, r: 0.00577, on: 0.0612, i: 0.185,
  mouths: [[500, 1180, 2680, 1], [395, 1070, 1390, 0.715], [298, 2280, 2470, 0.695]], q: 7.96, l2: 1.92, l3: 0.705, l4: 0.144, width: 0.0975, jitter: 0.00662, breath: 0.19, push: 1.89, rough: 0.3, cave: 0.16,
};

/** Once round: its mouth comes up out of the dirt, screams, and goes back into it. */
function whoa(random, i) {
  const who = SCREAMS[i], long = TURN + 0.1, sway = shake(random, 6), open = t => Math.sin(Math.PI * clamp(t / TURN, 0, 1)) ** who.sharp;
  const mouth = [0, 1].map(k => t => who.from[k] * (who.to[k] / who.from[k]) ** open(t));
  const pitch = t => who.hz * who.up ** open(t) * (1 + who.sway * sway()) * (1 + who.sing * Math.sin(TAU * who.beat * t));
  return speak(random, long, pitch, [...mouth, who.f3], t => mix(who.shut, 1, open(t)) * rise(t, 0.04) * rise(long - t, 0.1), who);
}

/** Once round in the rock, with a mouth full of gravel. */
function gargle(random) {
  const { hz, wave, f1, f2, rate, loose, deep, mud, grit } = GARGLE, long = 0.75, chop = [], sway = shake(random, 5), low = new Filter(), sand = new Filter();
  for (let at = 0; at < long; at += (1 + loose * (random() - 0.5)) / rate) chop.push(at);
  let k = 0;
  const lips = t => { while (chop[k + 1] <= t) k++; return Math.sin(Math.PI * clamp((t - chop[k]) / ((chop[k + 1] ?? long) - chop[k]), 0, 1)); };
  const round = t => Math.sin(TAU * t / long);
  const voice = throat(random, long, t => hz * (1 + wave * round(t) + 0.05 * sway()), [[t => f1 * (1 + 0.15 * round(t)), GARGLE.q, 1.2], [t => f2 * (1 + 0.1 * round(t)), 1.3 * GARGLE.q, GARGLE.l2], [2100, 8, GARGLE.l3]],
    { rough: () => GARGLE.rough, width: GARGLE.width, jitter: GARGLE.jitter, breath: GARGLE.breath });
  const out = hollow(shape(drive(voice, GARGLE.push, 0.2), t => 1 - deep * (1 - lips(t))), GARGLE.cave).slice(0, voice.length);
  add(out, make(long, t => { const x = random.noise(); return low.step(x, 210, 1.2).band * 1.6 + sand.step(x, 900, 0.7).band * 0.5; }), 0, mud);
  for (let at = 0; at < long - 0.05; at += random.wait(1 / 60)) {
    const pebble = random.octaves(500, 2600);
    add(out, ring(0.05, [[pebble, 0.006, 1, random() * TAU], [pebble * 1.47, 0.0045, 0.8, random() * TAU], [pebble * 2.09, 0.0033, 0.7, random() * TAU]]), at, grit * random.between(0.3, 1));
  }
  return shape(out, t => rise(t, 0.05) * rise(long - t, 0.1));
}

/** "Sorry!" */
function sorry(random) {
  const { hz, fall: lower, last, s, air, narrow, loud, o, to, r, on, i, mouths } = SORRY;
  const b = o + to, c = b + r, d = c + on, end = d + i, high = new Filter(), out = blank(s + end + 0.12);
  const line = k => along([[0, mouths[0][k]], [o, mouths[0][k]], [b, mouths[1][k]], [c, mouths[1][k]], [d, mouths[2][k]], [end, mouths[2][k]]]), level = line(3);
  const pitch = along([[0, 0.95 * hz], [0.4 * o, hz], [b, 0.97 * hz], [d, hz * lower], [end, hz * lower * last]]);
  add(out, speak(random, end, pitch, [line(0), line(1), line(2)], t => level(t) * rise(t, 0.015) * rise(end - t, 0.09), SORRY), s - 0.008);
  return add(out, make(s, t => high.step(random.noise(), air, narrow).band * rise(t, 0.3 * s) * rise(s - t, 0.015)), 0, loud);
}

/** One word: a vowel that slides into another. `pitch` and `gain` go from 0 to 1 over it. */
function cry(random, who, pitch, gain) {
  const { h = 0, air, long, a, b = a, at = 0 } = who, slide = t => rise(t / long - at, 1 - at), out = blank(h + long + 0.12);
  const mouth = [t => a[0] * (b[0] / a[0]) ** slide(t), t => a[1] * (b[1] / a[1]) ** slide(t), a[2]];
  if (h) { // A breath through a mouth that's already open for the vowel.
    const bands = [new Filter(), new Filter(), new Filter()];
    add(out, make(h + 0.01, t => { const x = random.noise(); return [[0.6, 2], [1, 3], [0.8, 4]].reduce((all, [level, q], k) => all + bands[k].step(x, a[k], q).band * level, 0) * rise(t, 0.4 * h) * rise(h + 0.01 - t, 0.012); }), 0, air);
  }
  return add(out, speak(random, long, t => pitch(t / long), mouth, t => gain(t / long) * rise(t, 0.012), who), h);
}

const HEY = { hz: 167, up: 1.09, top: 0.419, down: 0.683, h: 0.0909, air: 0.426, long: 0.224, a: [680, 1550, 2490], b: [336, 2300, 2490], q: 5.68, l2: 1.27, l3: 0.49, width: 0.0709, jitter: 0.0104, breath: 0.433, push: 3.18, rough: 0.251, cave: 0.417 };
const OW = { hz: 222, down: 0.588, bend: 1.53, long: 0.238, at: 0.381, a: [882, 1290, 2510], b: [394, 710, 2510], q: 10, l2: 1.01, l3: 0.981, width: 0.0583, jitter: 0.0117, breath: 0.393, push: 1.78, rough: 0.35, cave: 0.245 };
const OOF = { hz: 210, down: 0.75, long: 0.151, a: [343, 664, 2890], f: 0.127, hiss: 3780, narrow: 0.452, loud: 0.307, q: 7.47, l2: 1.35, l3: 0.781, width: 0.0931, jitter: 0.00785, breath: 0.188, push: 1.66, rough: 0.101, cave: 0.3 };

const hey = random => cry(random, HEY, s => HEY.hz * (s < HEY.top ? 1 + (HEY.up - 1) * Math.sin(Math.PI / 2 * s / HEY.top) : HEY.up * HEY.down ** ((s - HEY.top) / (1 - HEY.top))), s => rise(1 - s, 0.35));
const ow = random => cry(random, OW, s => OW.hz * OW.down ** (s ** OW.bend), s => rise(1 - s, 0.4));
function oof(random) {
  const { hz, down, long, f, hiss, narrow, loud } = OOF, air = new Filter(), out = add(blank(long + f + 0.1), cry(random, OOF, s => hz * down ** s, s => rise(1 - s, 0.15)));
  return add(out, make(f + 0.03, t => air.step(random.noise(), hiss, narrow).band * rise(t, 0.03) * rise(f + 0.03 - t, 0.6 * f)), long - 0.03, loud);
}

/** How it gets about: one side of it's flatter than the rest. */
function trundle(random) {
  const out = blank(TURN + 0.06), sand = new Filter(), mud = new Filter(), knocks = [[0, 1, 340], [0.148, 0.55, 520], [0.27, 0.7, 430], [0.405, 0.5, 580]];
  for (const [at, hard, hz] of knocks) {
    const late = at + (at && 0.012 * random.noise());
    add(out, thump(0.14, { floor: 92, drop: 130, sag: 40, hold: 0.004, tau: 0.024, push: 6 }), late, 0.6 * hard);
    add(out, hollow(stone(random, hz * random.between(0.94, 1.06), 0.02, 0.14), 0.7), late + 0.001, 0.9 * hard);
    add(out, crack(random, { low: 900, high: 4200, tau: 0.004, click: 0.5 }), late, 0.45 * hard);
  }
  const near = t => knocks.reduce((all, [at, hard]) => all + hard * Math.exp(-(((t - at - 0.03) / 0.045) ** 2)), 0);
  add(out, make(TURN, t => { const x = random.noise(); return (sand.step(x, 1300, 0.8).band * 0.8 + mud.step(x, 420, 1).band) * (0.25 + 0.75 * near(t)); }), 0, 0.5);
  for (let at = 0; at < TURN - 0.03; at += random.wait(1 / 45)) add(out, stone(random, random.octaves(700, 2600), 0.005), at, random.between(0.1, 0.4));
  return shape(out, t => rise(TURN + 0.06 - t, 0.06));
}

/** Something hits it on the head. */
function bonk(random, hz, hard) {
  const out = blank(0.4);
  add(out, hollow(stone(random, hz, 0.034, 0.25), 1), 0, 1.1);
  add(out, stone(random, hz * 1.62, 0.02), 0.001, 0.7);
  add(out, crack(random, { low: 900, high: 5200, tau: 0.005, click: 0.8 }), 0, 0.9);
  return add(out, thump(0.2, { floor: 95, drop: 190, sag: 50, tau: 0.035, push: 6 }), 0, 0.55 * hard);
}

// How loud it is, in decibels, so that a word and the bang before it can be weighed against each other.
const even = (sound, db = 0) => scale(sound, level(db - loudness([sound])));

/** Bonk! Then its feet get going before the rest of it does, as they do in cartoons: two bongos, faster and faster. */
function wake(random) {
  const out = add(blank(0.5), even(bonk(random, 470, 1))), run = blank(0.5), dirt = new Filter();
  for (let at = 0.09, gap = 0.052, k = 0; at < REV - 0.006; at += gap, gap = Math.max(0.0135, 0.86 * gap), k++) {
    const far = at / REV, hz = (k % 2 ? 375 : 240) * 1.8 ** (far * far);
    add(run, thump(0.07, { floor: hz, drop: 0.5 * hz, sag: 70, tau: 0.014, push: 3 }), at, mix(0.5, 1, far));
    add(run, stone(random, 2.6 * hz, 0.007), at, 0.6 * mix(0.5, 1, far));
  }
  add(run, make(0.5, t => dirt.step(random.noise(), mix(700, 3200, (t / REV) ** 3), 1.4).band * rise(t - 0.24, 0.15)), 0, 0.5);
  return shape(add(out, even(run, 1)), t => rise(REV + 0.03 - t, 0.03));
}

/** And it's off, with its mouth wide open and dirt flying up behind it. */
function launch(random) {
  const long = 0.32, out = blank(long + 0.14), dirt = new Filter(), who = SCREAMS[1], mouth = k => along([[0, who.from[k]], [0.045, who.to[k]], [0.6 * long, who.to[k]], [long, mix(who.from[k], who.to[k], 0.35)]]);
  add(out, thump(0.2, { floor: 95, drop: 210, sag: 40, tau: 0.035, push: 6 }), 0, 0.5);
  add(out, make(0.2, t => dirt.step(random.noise(), 1100 + 2400 * fall(t, 0.05), 0.8).band * rise(t, 0.004) * fall(t, 0.045)), 0, 1.1);
  for (let k = 0; k < 8; k++) add(out, stone(random, random.octaves(700, 2600), 0.007), 0.012 + 0.018 * k + 0.012 * random(), 0.5 * 0.85 ** k);
  const pitch = along([[0, 1.25 * who.hz], [0.05, 2.05 * who.hz], [0.5 * long, 1.9 * who.hz], [long, 1.2 * who.hz]]);
  return add(even(out, -6), even(speak(random, long, pitch, [mouth(0), mouth(1), who.f3], t => rise(t, 0.012) * rise(long - t, 0.12), who)), 0.01);
}

/** Bonk! "Hey!" */
const again = random => add(add(blank(0.6), even(bonk(random, 560, 0.7), -1)), even(hey(random)), 0.1);

/** Its teeth meet in the rock, and it chews. */
function chomp(random) {
  const out = blank(0.55);
  for (const [k, hz] of [1750, 2300].entries()) add(out, stone(random, hz, 0.009), 0.009 * k, 1.1);
  [0, 0.095, 0.185, 0.27].forEach((at, k) => {
    const long = 0.07, size = 0.86 ** k;
    add(out, snaps(random, { count: 26, spread: long, low: 900, high: 3600, dry: 0.004 }), at, 1.2 * size);
    add(out, drive(lump(random, { low: 420 * 1.1 ** k, high: 2400, count: 12, tau: 0.012, slope: 0.2, long: 0.09 }), 3, 0.2), at, 0.55 * size);
    add(out, thump(0.09, { floor: 105, drop: 120, sag: 20, hold: 0.004, tau: 0.018, push: 6 }), at, 0.4 * size);
  });
  for (let k = 0; k < 9; k++) add(out, stone(random, random.octaves(600, 2100), 0.009), 0.1 + 0.4 * (k / 9) ** 1.2 + 0.02 * random(), 0.6 * 0.93 ** k);
  return out;
}

/** Bedrock. "Ow!" */
function wall(random) {
  const out = blank(0.66), hit = blank(0.42);
  add(hit, hollow(stone(random, 236, 0.045, 0.3), 1), 0, 1.1);
  add(hit, stone(random, 610, 0.03, 0.2), 0.001, 0.8);
  add(hit, crack(random, { low: 1200, high: 6500, tau: 0.004, click: 1 }), 0, 0.9);
  add(hit, thump(0.26, { floor: 62, drop: 150, sag: 40, tau: 0.05, push: 3 }), 0, 0.8);
  return add(add(out, even(hit)), even(ow(random)), 0.11);
}

/** It lands on its face in the dirt. "Oof!" */
function land(random) {
  const out = blank(0.7), whump = blank(0.4), dust = new Filter(), grit = new Filter();
  add(whump, thump(0.3, { floor: 70, drop: 110, sag: 40, hold: 0.02, tau: 0.06, push: 7 }), 0, 0.8);
  add(whump, make(0.34, t => { const x = random.noise(); return (dust.step(x, 300 + 900 * fall(t, 0.04), 0.7).band + grit.step(x, 2400, 0.6).band * 0.5 * fall(t, 0.03)) * rise(t, 0.003) * fall(t, 0.075); }), 0, 2);
  add(whump, lump(random, { low: 300, high: 1600, count: 20, tau: 0.018, slope: 0.3, long: 0.16 }), 0.004, 0.8);
  add(add(out, even(whump)), even(oof(random)), 0.09);
  for (let k = 0; k < 9; k++) add(out, stone(random, random.octaves(700, 2300), 0.008), 0.2 + 0.04 * k + 0.02 * random(), 0.15 * 0.88 ** k);
  return out;
}

/** Cracks run through it, and then there's gravel, and a pair of sunglasses. */
function burst(random) {
  const out = blank(1.55), snap = blank(0.5), dust = new Filter();
  [900, 740, 560].forEach((hz, k) => {
    add(out, crack(random, { low: 900, high: 7000, tau: 0.005, click: 0.8 }), [0, 0.085, 0.148][k], 0.7 + 0.1 * k);
    add(out, stone(random, hz, 0.012), [0, 0.085, 0.148][k], 0.8);
  });
  // It goes like a walnut, dry and all at once. A boom belongs to a knockout.
  for (const [late, hz, loud] of [[0, 262, 1], [0.017, 395, 0.8], [0.029, 610, 0.7]]) {
    add(snap, hollow(stone(random, hz, 0.022, 0.12), 0.4), late, 1.2 * loud);
    add(snap, crack(random, { low: 500, high: 6500, tau: 0.009, click: 1 }), late, 1.3 * loud);
  }
  add(snap, thump(0.12, { floor: 120, drop: 240, sag: 30, tau: 0.022, push: 6 }), 0, 0.4);
  add(snap, drive(lump(random, { low: 420, high: 3800, count: 30, tau: 0.03, slope: 0.25, long: 0.26 }), 2.8, 0.2), 0.02, 0.45);
  add(snap, make(0.5, t => dust.step(random.noise(), 900 + 1900 * fall(t, 0.06), 0.7).band * fall(t, 0.07) * rise(t, 0.004)), 0, 0.7);
  add(out, snap, 0.2, 0.6);
  for (let k = 0; k < 11; k++) {
    const piece = stone(random, random.octaves(330, 1500), 0.017), gap = random.between(0.07, 0.11);
    for (let n = 0, at = 0.26 + 0.045 * k + 0.03 * random(); n < 3; n++, at += gap * 0.6 ** (n - 1)) add(out, piece, at, 1.8 * 0.92 ** k * 0.55 ** n);
  }
  const clink = hz => add(ring(0.12, [[hz, 0.014, 1], [hz * 1.51, 0.011, 0.8, 1], [hz * 2.37, 0.007, 0.6, 2]]), make(0.003, t => random.noise() * fall(t, 0.0006)), 0, 0.9);
  for (let n = 0, at = 1, gap = 0.15; n < 9; n++, at += gap, gap *= 0.68) add(out, clink([1720, 2050][n % 2]), at, 2 * 0.88 ** n);
  return out;
}

/** Whoever lands on top finds out that it squeaks. */
function squeak(random) {
  const long = 0.3, turn = turning(), low = turning(), air = new Filter(), pitch = along([[0, 780], [0.05, 1250], [0.15, 1720], [0.17, 900], [0.2, 1130], [long, 760]]);
  const gain = t => t < 0.158 ? rise(t, 0.008) * (0.75 + 0.25 * t / 0.158) * rise(0.158 - t, 0.01) : 0.6 * rise(t - 0.172, 0.01) * rise(long - t, 0.08);
  return drive(make(long, t => {
    const hz = pitch(t), p = turn(hz), q = low(0.5 * hz);
    let x = 0;
    for (let k = 1; k < 7; k++) x += Math.sin(k * p + k * k) / k ** 0.8;
    return (x * (1 + 0.35 * Math.sin(q)) + 1.5 * air.step(random.noise(), 2 * hz, 1.5).band) * gain(t);
  }), 1.6);
}

/** What's left of whoever it rolled over is bubble wrap. There's always one more. */
function wrap(random) {
  const out = blank(0.78), pops = [0, 0.012, 0.03, 0.085, 0.13, 0.19, 0.232, 0.29, 0.355, 0.4, 0.47, 0.69];
  pops.forEach((at, k) => {
    const last = k === pops.length - 1, hz = random.octaves(900, 1900) * (last ? 1.2 : 1);
    const pop = add(ring(0.05, [[hz, 0.0042, 1, 0.5], [hz * 1.8, 0.0025, 0.7, 1], [hz * 0.45, 0.006, 0.8, 0]]), make(0.004, t => random.noise() * fall(t, 0.0006)), 0, 1.1);
    add(out, pop, at, k > 2 && !last ? random.between(0.7, 1) : 1);
  });
  return out;
}

const dull = true;

export default [
  ...takes("roller_whoa", 2, whoa, { dull }), ...takes("roller_gargle", 2, gargle, { dull }), ...takes("roller_trundle", 3, trundle, { dull }), ...takes("roller_sorry", 1, sorry, { dull }),
  ...takes("rev", 1, wake, { dull }), ...takes("roll", 1, launch, { dull }), ...takes("roll_again", 1, again, { dull }), ...takes("ram", 2, chomp, { dull }), ...takes("ram_hard", 1, wall, { dull }), ...takes("slam", 1, land, { dull }),
  ...takes("smash", 1, burst), ...takes("boing", 1, squeak, { dull }), ...takes("how_roll", 1, wrap),
];
