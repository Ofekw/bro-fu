// What the power-ups do to a sword. Nobody has time to read in a fight, so you hear what you've picked up: the disc pops
// open, and then the sound does in small what your sword is about to do. It twirls, it gets sharpened, it swells, it breaks
// in three, it bounces, it drills, or it charges up until it goes off. The one with the hook is in hook.mjs.
//
// Each is something everybody knows with their eyes shut, and no two are made of the same stuff or keep the same time.
// Out in the fight the sword uses the same voice again, only shorter.
import {
  TAU, add, blank, blend, drive, fall, filter, Filter, hertz, make, mix, pair, peak, place, ring, rise, saw, scale, shape, tilt, turning,
} from "../dsp.mjs";
import { clunk, crack, slap, snaps, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";
import { air } from "./swords.mjs";
import { pebbles } from "./worlds.mjs";

export const POP = 0.06; // The disc is open, and it's the power-up's turn.
const FOURTH = 2 ** (5 / 12); // How far the second of two swords is above the first.

/** The disc it was on pops open like a bottle. All eight begin with this, so everybody knows somebody has got something. */
export function opened(random, seconds) {
  const out = pair(seconds);
  place(out, crack(random, { low: 1800, high: 9000, tau: 0.0018, click: 0.9 }), 0, 0.9);
  place(out, ring(0.11, [[1865, 0.015, 1], [2960, 0.011, 0.8, 1], [5010, 0.006, 0.6, 2]]), 0.001, 0.6);
  return out;
}

const even = sound => scale(sound, 1 / peak(sound));

// --- Double: a baton ---

/** One end goes by, and then the other. The far end is lighter. */
function whip(random, far, fast) {
  const out = blank(0.2);
  add(out, air(random, { low: far ? 900 : 460, high: far ? 5800 : 3300, q: 1.2, fast, after: 0.012 }), 0, 1.3);
  return add(out, ring(0.14, [[far ? 1976 : 1319, 0.026, 1], [far ? 3960 : 2645, 0.018, 0.7, 1], [far ? 7940 : 5300, 0.009, 0.5, 2]]), fast - 0.004, 0.42);
}

/** A drum major's baton: this end, that end, faster and faster, and it stops dead across the palm. */
function double(random) {
  const out = opened(random, 1.05);
  let at = POP;
  for (let n = 0, gap = 0.128; n < 8; n++, at += gap, gap *= 0.87) place(out, whip(random, n % 2, 0.03 - n * 0.0014), at, 0.9 + 0.05 * n, n % 2 ? 0.85 : -0.85);
  for (const side of [-1, 1]) place(out, clunk(random, side < 0 ? 830 : 1120, { tau: 0.02 }), at + 0.012, 1.1, side * 0.85);
  return place(out, slap(random, { low: 420, high: 3600, tau: 0.007 }), at + 0.012, 0.8);
}

// How many ends go by, how far apart, how much later each time, and whether the light one is first.
const WHIRLS = [[5, 0.046, 1, 0], [5, 0.05, 1, 0], [6, 0.06, 0.84, 1], [4, 0.042, 1.3, 1]];

/** The same baton going round once, on top of a slash. */
function whirl(random, i) {
  const out = pair(0.46), [ends, gap, slower, light] = WHIRLS[i];
  for (let n = 0, at = 0; n < ends; at += gap * slower ** n++) place(out, whip(random, (n + light) % 2, 0.021), at, fall(n, 5), n % 2 ? 0.8 : -0.8);
  return out;
}

// --- Twin: two knives ---

/** One knife along the edge of another, and then it rings. */
function whet(random, up, long) {
  const out = blank(long + 0.42), lines = [2090, 3170, 4480, 6050, 7900].map(hz => [hz * up, new Filter()]), hiss = new Filter();
  const rub = make(long + 0.01, t => {
    const s = Math.min(1, t / long), x = random.noise();
    // The scrape climbs as the edge gets shorter.
    const teeth = lines.reduce((all, [hz, line], k) => all + line.step(x, hz * mix(0.9, 1.04, s), 22).band * [1, 1.1, 1.1, 1, 0.8][k], 0);
    return (teeth * 0.5 + hiss.step(x, 7600, 0.8).band * 0.7) * s ** 1.3 * rise(long + 0.01 - t, 0.006);
  });
  add(out, even(rub), 0, 0.9);
  return add(out, ring(0.42, [[2090, 0.1, 0.7], [3170, 0.13, 1, 1], [4480, 0.1, 0.9, 2], [6050, 0.07, 0.7, 3], [7900, 0.04, 0.5, 4]]
    .flatMap(([hz, tau, gain, phase = 0], k) => [[hz * up, tau, gain, phase], [hz * up + 7 + 5 * k, tau, gain * 0.7, phase + 2]])), long, 0.2);
}

/** A cook sharpens one knife on the other: left, right, left, and dinner is ready. */
function twin(random) {
  const out = opened(random, 1.05);
  [[0, 0.125], [0.17, 0.11], [0.325, 0.09]].forEach(([at, long], n) => place(out, whet(random, n % 2 ? FOURTH : 1, long), POP + at, [0.8, 0.9, 1.1][n], n % 2 ? 0.75 : -0.75));
  return out;
}

// --- Giant: brass ---

/** Trombones as long as a bus. `bite` is how far they open up. */
function brass(random, seconds, notes, { bite = 2700, lips = 26 } = {}) {
  const pipes = notes.flatMap(([midi, gain]) => [-0.09, 0.07].map(off => [hertz(midi + off), gain, saw(random())]));
  const bell = new Filter(), flutter = turning(), unsteady = shake(random, 11);
  const horn = make(seconds, t => {
    const s = t / seconds, scoop = 1 - 0.06 * fall(t, 0.03) - 0.05 * rise(t - seconds * 0.62, seconds * 0.38);
    const tone = pipes.reduce((all, [hz, gain, pipe]) => all + pipe(hz * scoop) * gain, 0);
    const lip = 0.7 + 0.3 * Math.sin(flutter(lips * (1 + 0.1 * unsteady(t))));
    return bell.step(tone, 260 + bite * rise(t, 0.09) * (1 - s) ** 1.1, 1.1).low * lip * rise(t, 0.018) * rise(seconds - t, seconds * 0.4);
  });
  // What makes it a trombone sits in the middle, where small speakers can still play it.
  return drive(even(tilt(tilt(tilt(horn, "lowshelf", 170, -7), "peak", 560, 6, 0.8), "peak", 1250, 5, 1)), 3, 0.3);
}

/** The lowest notes a brass band has got, and none of the crockery is safe. */
function giant(random) {
  const out = opened(random, 1.3);
  place(out, thump(0.3, { floor: 58, drop: 150, sag: 40, hold: 0.02, tau: 0.05, push: 3 }), POP, 0.45);
  for (const side of [-1, 1]) place(out, brass(random, 1.02, [[40, 1], [47, 0.8], [52, 0.75], [59, 0.35]]), POP, 0.6, side * 0.6);
  for (let at = POP + 0.12; at < 1.12; at += random.wait(0.03 + 0.05 * at)) {
    const hz = random.octaves(2300, 6400);
    place(out, ring(0.1, [[hz, 0.013, 1], [hz * 1.51, 0.009, 0.7, 1]]), at, random.between(0.15, 0.42) * (1.2 - at), random.between(-1, 1));
  }
  return out;
}

const LANDS = 0.03; // Sword.LANDS

const HEFTS = [
  { up: 1, notes: [40, 47, 52] }, { up: 0.9, notes: [40, 47, 52] },
  { up: 1.2, notes: [43, 50, 55], after: 0.034 }, { up: 0.76, notes: [35, 42, 47], after: 0.056 },
];

/** Something that size doesn't swish. It's there as soon as any other sword, and then it takes its time to go by. */
function heft(random, i) {
  const out = blank(0.5), { up, notes, after = 0.042 } = HEFTS[i];
  add(out, air(random, { low: 230 * up, high: 1900 * up, q: 0.9, fast: LANDS + 0.004, after }), 0, 1.9);
  add(out, brass(random, 0.34, notes.map((pitch, n) => [pitch, n ? 0.8 : 1]), { bite: 2300, lips: 34 }), 0.012, 0.6);
  return add(out, thump(0.2, { floor: 92, drop: 260, sag: 50, hold: 0.008, tau: 0.032, push: 4, lean: 0.4 }), LANDS - 0.008, 0.6);
}

// --- Split: ice ---

/** A thin glass, struck. `from` is the note it's still on when it starts, if it isn't its own. */
function chime(seconds, hz, { from = hz, tau = 0.15 } = {}) {
  const wave = turning();
  return make(seconds, t => {
    const p = wave(hz * (from / hz) ** fall(t, 0.026));
    return (Math.sin(p) * fall(t, tau) + 0.6 * Math.sin(2.76 * p) * fall(t, tau * 0.7) + 0.4 * Math.sin(5.4 * p) * fall(t, tau * 0.4)) * rise(t, 0.0015);
  });
}

/** One note. It cracks, and three of them fly off: one down, one straight on and one up. */
function split(random) {
  const out = opened(random, 1), cracks = POP + 0.15;
  place(out, chime(0.2, 740, { tau: 0.06 }), POP, 0.8);
  place(out, crack(random, { low: 1400, high: 10000, tau: 0.003, click: 0.6 }), cracks, 1.5);
  place(out, snaps(random, { count: 9, spread: 0.07, low: 1900, high: 6800, dry: 0.0024 }), cracks, 0.7);
  [[494, -0.9], [740, 0], [1109, 0.9]].forEach(([hz, pan], n) => {
    const at = cracks + 0.022 + n * 0.034;
    place(out, crack(random, { low: 2600, high: 9000, tau: 0.0016, click: 0.3 }), at, 0.6, pan);
    place(out, chime(0.62, hz, { from: 740 }), at, 0.72, pan);
  });
  return out;
}

/** Three swords out of one hand. */
function fan(random, i) {
  const out = blank(0.36);
  add(out, crack(random, { low: 1800, high: 9500, tau: 0.002, click: 0.4 }), 0, 0.9);
  [494, 740, 1109].forEach((hz, n) => {
    add(out, chime(0.28, hz, { from: 740, tau: 0.055 }), 0.012 + n * [0.03, 0.026][i], 0.62);
    add(out, crack(random, { low: 2600, high: 9000, tau: 0.0014, click: 0.2 }), 0.012 + n * [0.03, 0.026][i], 0.5);
  });
  return out;
}

// --- Bounce: a ping-pong ball ---

const pock = (random, up = 1) => add(ring(0.09, [[1240 * up, 0.0095, 1], [2010 * up, 0.007, 0.6, 1], [3390 * up, 0.0045, 0.8, 2], [6150 * up, 0.0022, 0.6, 3]]), crack(random, { low: 2200, high: 9000, tau: 0.0009, click: 0.2 }), 0, 0.5);

/** Somebody has dropped a ping-pong ball, and it gets away. */
function bounce(random) {
  const out = opened(random, 1.15);
  for (let n = 0, at = POP + 0.03, gap = 0.2; n < 17 && at < 1.08; n++, at += gap, gap *= 0.79) place(out, pock(random, 1 + 0.012 * n), at, 1.2 * 0.9 ** n, -0.8 + 0.12 * n);
  return out;
}

/** Off the rock, and off it goes. The game plays each one higher than the last. */
function ricochet(random, i) {
  const out = blank(0.42), up = [1, 1.004][i], gone = new Filter();
  add(out, pock(random, up), 0, 1.2);
  add(out, thump(0.1, { floor: 150 * up, drop: 300, sag: 30, hold: 0.002, tau: 0.018 }), 0, 0.4);
  add(out, ring(0.38, [[988, 0.07, 1], [1482, 0.06, 0.6, 1], [2970, 0.04, 0.6, 2], [4940, 0.025, 0.4, 3]].map(([hz, ...rest]) => [hz * up, ...rest])), 0.002, 0.32);
  return add(out, make(0.22, t => gone.step(random.noise(), mix(5200, 2200, rise(t, 0.2)) * up, 2.4).band * rise(t, 0.01) * fall(t, 0.05)), 0.008, 0.6);
}

// --- Pierce: a hammer drill ---

/** A drill in rock for `seconds`. `strain` is how much it slows down in there. */
function drill(random, seconds, { hz = 142, strain = 0.24, hits = 33, start = 0.05 } = {}) {
  const motor = saw(), whine = saw(), grit = new Filter(), beat = turning(), unsteady = shake(random, 14);
  let chip = 0, last = 1;
  return drive(make(seconds, t => {
    const speed = rise(t, start) * (1 - strain * rise(t - start, seconds * 0.6)) * (1 + 0.04 * unsteady(t));
    const now = (beat(hits * speed) / TAU) % 1;
    if (now < last) chip = random.between(0.8, 1.25);
    last = now;
    chip *= 0.9978;
    return (motor(hz * speed + 20) * 0.5 + whine(hz * 6.94 * speed + 40) * 0.22) * (0.55 + 0.45 * chip) + grit.step(random.noise(), 2500, 0.6).band * chip * 1.5 * rise(t, start);
  }), 2.2, 0.2);
}

/** Somebody's at the wall with a hammer drill, and then there's no more wall. */
function pierce(random) {
  const out = opened(random, 1.2), long = 0.46, through = POP + long;
  place(out, filter(shape(drill(random, long), t => 0.75 + 0.25 * t / long), "low", 6800), POP, 0.62, -0.35);
  place(out, ring(0.12, [[520, 0.016, 1], [905, 0.012, 0.7, 1], [2350, 0.005, 0.6, 2]]), through, 1.5, 0.1);
  place(out, crack(random, { low: 900, high: 7000, tau: 0.004, click: 1 }), through, 1.6, 0.1);
  // Nothing holds it back any more.
  const motor = saw(), whine = saw();
  place(out, filter(make(0.34, t => { const speed = 1.95 * fall(t, 0.2); return (motor(142 * speed) * 0.5 + whine(985 * speed) * 0.4) * rise(t, 0.01) * fall(t, 0.1); }), "low", 5200), through + 0.004, 0.55, 0.4);
  for (let at = 0.03; at < 0.42; at += random.wait(0.026)) {
    const hz = random.octaves(1500, 4800);
    place(out, ring(0.05, [[hz, 0.005, 1], [hz * 1.58, 0.003, 0.7, 1]]), through + at, random.between(0.2, 0.6) * (1 - at), random.between(0.1, 1));
  }
  return out;
}

/** The same drill going by, somewhere inside the rock. */
function bore(random, i) {
  const out = blank(0.4);
  add(out, filter(shape(drill(random, 0.24, { hz: [142, 158][i], start: 0.012 }), t => fall(Math.max(0, t - 0.1), 0.05)), "low", 5200), 0, 0.8);
  add(out, crack(random, { low: 900, high: 6500, tau: 0.004, click: 0.8 }), 0, 1.2);
  return add(out, snaps(random, { count: 12, spread: 0.22, low: 1100, high: 4200, dry: 0.003 }), 0.03, 0.55);
}

// --- Blast: a flash that charges ---

/** Faster and higher, until it can't wait any longer. */
function charge(seconds) {
  const one = turning(), two = turning(), tick = turning();
  return make(seconds, t => {
    const s = t / seconds, hz = 620 * 7 ** (s ** 0.8);
    const p = one(hz), q = two(hz * 1.5), beat = 0.5 + 0.5 * Math.cos(tick(mix(13, 46, s)));
    return (Math.sin(p) + 0.45 * Math.sin(2 * p) + 0.5 * Math.sin(q)) * mix(0.4, 1, s) * (0.25 + 0.75 * beat ** 2) * rise(t, 0.004) * rise(seconds - t, 0.004);
  });
}

/** Everything at once. A big one takes the floor with it. */
function burst(random, { big = 1, seconds = 1.05 } = {}) {
  const out = pair(seconds);
  place(out, crack(random, { low: 1100, high: 8500, tau: 0.0045, click: 1 }), 0, 2);
  place(out, thump(0.5, { floor: 62 - 12 * big, drop: 290, sag: 60, hold: 0.02 * big, tau: 0.05 + 0.035 * big, push: 4.5, lean: 0.5 }), 0, 0.62 + 0.1 * big);
  for (const side of [-1, 1]) {
    const fire = new Filter(), roar = shake(random, 24);
    place(out, drive(make(seconds, t => fire.step(random.noise(), 260 + 5200 * fall(t, 0.05 + 0.03 * big), 0.8).low * (0.75 + 0.25 * roar(t)) * rise(t, 0.001) * fall(Math.max(0, t - 0.012), 0.06 + 0.05 * big)), 2.4), 0.001, 1.15, side * 0.8);
  }
  return blend(out, pebbles(random, seconds - 0.2, Math.round(16 + 16 * big)), 0.1, 0.5);
}

/** An old camera flash charges up. It wasn't a camera. */
function blast(random) {
  const out = opened(random, 1.35);
  place(out, charge(0.36), POP, 0.42);
  return blend(out, burst(random, { big: 0.35, seconds: 0.8 }), POP + 0.39, 0.95);
}

/**
 * The lights that fly beside a sword are flash bulbs. Each goes "poff!" and its glass comes tinkling down, high and short, so
 * two of them and the sword's own bang are three sounds and not one long roar.
 */
function bulb(random, i) {
  const out = pair(0.5), up = [1, FOURTH ** 0.6][i];
  place(out, crack(random, { low: 1900, high: 9500, tau: 0.0024, click: 1 }), 0, 1.5);
  place(out, thump(0.16, { floor: 150 * up, drop: 420, sag: 70, hold: 0.003, tau: 0.024, push: 3.2, lean: 0.4 }), 0, 0.75);
  for (const side of [-1, 1]) {
    const puff = new Filter();
    place(out, drive(make(0.22, t => puff.step(random.noise(), 700 + 6200 * fall(t, 0.022), 0.9).low * rise(t, 0.001) * fall(Math.max(0, t - 0.006), 0.026)), 2), 0.001, 0.95, side * 0.7);
  }
  for (let at = 0.05; at < 0.34; at += random.wait(0.02)) {
    const hz = random.octaves(2900, 7600);
    place(out, ring(0.12, [[hz, 0.02, 1], [hz * 1.47, 0.011, 0.6, 1]]), at, random.between(0.6, 1.5) * fall(at, 0.17), random.between(-0.8, 0.8));
  }
  return out;
}

/** Get away from it. One that has only been knocked out of a hand gives you longer. */
const HUMS = { hum: 0.35, hum_lost: 0.8 };

// --- The prize itself ---

/** "Yoo-hoo!" It wants to be picked up, so it calls the way people have always called across a canyon: two notes, and down. */
function gleam(random) {
  const out = blank(0.8);
  for (const [at, hz, long, gain] of [[0, 1760, 0.05, 0.8], [0.135, 1480, 0.13, 1]]) {
    add(out, crack(random, { low: 4000, high: 12000, tau: 0.001, click: 0 }), at, 0.4 * gain);
    add(out, ring(0.66, [[hz, long, 0.7], [hz * 1.0034, long * 0.9, 0.4, 1], [hz * 2, long * 0.9, 0.8, 2], [hz * 3.01, long * 0.8, 1, 3], [hz * 4.2, long * 0.5, 0.6, 4]]), at, gain);
  }
  return out;
}

/** One too many. The oldest drops off and rolls away. */
function shed(random) {
  const out = blank(0.6);
  for (const [at, gain, up] of [[0, 1, 1], [0.13, 0.6, 0.84], [0.225, 0.38, 0.8], [0.295, 0.24, 0.78], [0.345, 0.15, 0.77]]) {
    add(out, ring(0.12, [[1175 * up, 0.024, 1], [1760 * up, 0.018, 0.7, 1], [3130 * up, 0.01, 0.6, 2]]), at, gain);
    add(out, crack(random, { low: 1800, high: 7000, tau: 0.0012, click: 0.4 }), at, 0.5 * gain);
  }
  return out;
}

const dull = true;
const perk = (name, build, options = {}) => ({ name: `perk_${name}_1`, make: random => build(random), ...options });

export default [
  perk("double", double, { dull }), perk("twin", twin), perk("giant", giant, { dull }), perk("split", split, { dull }),
  perk("bounce", bounce, { dull }), perk("pierce", pierce, { dull }), perk("blast", blast, { dull }),
  ...WHIRLS.map((_, i) => ({ name: `whirl_${i + 1}`, make: random => whirl(random, i), dull })), ...takes("heft", HEFTS.length, heft, { dull }), ...takes("fan", 2, fan, { dull }),
  ...takes("ricochet", 2, ricochet, { dull }), ...takes("bore", 2, bore, { dull }),
  ...Object.entries(HUMS).flatMap(([name, seconds]) => takes(name, 1, () => charge(seconds), { dull })),
  ...[0, 1].map(i => ({ name: `bulb_${i + 1}`, make: random => bulb(random, i) })), ...[1, 2].map(n => ({ name: `boom_${n}`, make: random => burst(random, { big: 1 }), dull })),
  ...takes("gleam", 1, gleam), ...takes("shed", 1, shed, { dull }),
];
