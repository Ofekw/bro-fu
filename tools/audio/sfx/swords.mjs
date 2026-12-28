// Swords of light. Everybody expects those to hum, so these don't: they're silent in the hand, and each one rings on a single
// note that never bends. What a blade is made of tells you whose it is: thick strings under a palm, glass, steel, or sparks
// that are all in tune. Their notes are E, B, F sharp and A, which all three songs have, so a fight never argues with the band.
//
// They all speak the same way. A slash is air that gets sharper until the blade is through it, and then the blade rings. In
// flight each has a beat of its own. Stuck in rock it trembles, and when you call it, it rings twice. Having it back is two
// beats on the way up, and the second is the brightest thing a sword ever says. Losing it goes down the same stairs.
//
// One on top of the other, their four notes are nothing but fifths, and that's what the golden sword is made of: it rings
// like all of theirs at once.
import {
  RATE, TAU, add, blank, drive, fall, filter, Filter, hertz, make, mix, peak, ring, rise, scale, shape, tilt, turning,
} from "../dsp.mjs";
import { crack, slap, snaps, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";

export const even = sound => scale(sound, 1 / peak(sound));

// --- The blades ---
// Each is struck once. `up` is how far above its own note, and `long` is how long it rings.

/** Strings as thick as a thumb: a root, its fifth and its octave, pushed until they growl. */
export function deep(random, seconds, { up = 1, long = 1 } = {}) {
  const root = hertz(52) * up, modes = [];
  for (const [note, loud] of [[root, 1], [root * 1.5, 0.75], [root * 2, 0.6]]) {
    for (let k = 1; k * note < 5200; k++) modes.push([k * note * (1 + 0.0002 * k * k), long * 0.2 / (1 + 0.3 * k), loud * k ** -0.75, random() * TAU]);
  }
  return even(filter(tilt(drive(even(ring(seconds, modes)), 3.4, 0.35), "peak", 1300, 5, 0.8), "low", 5200));
}

/** A wet finger on the rim of a glass. It takes a moment to speak, and nothing in it rubs. */
export function glass(random, seconds, { up = 1, long = 1 } = {}) {
  const root = hertz(83) * up;
  return even(shape(ring(seconds, [
    [0.5, 0.16, 0.4], [1, 0.3, 1], [1.0035, 0.3, 0.55, 1], [1.5, 0.22, 0.4, 2], [2, 0.2, 0.5, 1], [3, 0.13, 0.3, 3], [4.01, 0.1, 0.25, 2], [6, 0.05, 0.15],
  ].map(([ratio, tau, ...rest]) => [root * ratio, tau * long, ...rest])), t => rise(t, 0.008)));
}

/** A long bar of good steel. Its overtones don't fit each other, and every one of them is a pair that can't agree. */
export function steel(random, seconds, { up = 1, long = 1 } = {}) {
  const root = hertz(66) * up;
  return even(ring(seconds, [[1, 0.1, 0.6, 5], [2.756, 0.2, 0.8, 11], [5.404, 0.24, 1, 17], [8.933, 0.2, 0.9, 23], [13.345, 0.13, 0.7, 31], [18.64, 0.07, 0.5, 37]]
    .flatMap(([ratio, tau, gain, beat], k) => [[root * ratio, tau * long, gain, k], [root * ratio + beat, tau * long * 0.9, gain * 0.8, 2 * k + 1]])));
}

/** A shower of sparks off a grindstone, and each of them is a note out of one chord. `rate` is how many a second. */
export function hot(random, seconds, { up = 1, long = 1, rate = t => 520 * fall(t, 0.07 * long) + 25 } = {}) {
  const out = blank(seconds), sizzle = new Filter();
  for (let at = 0.0005; at < seconds; at += random.wait(1 / rate(at))) {
    const hz = hertz(69 + random.pick([0, 4, 7, 12, 12, 16, 19, 24])) * up, tau = random.between(0.004, 0.015);
    add(out, ring(0.05, [[hz, tau, 1, random() * TAU], [hz * 2.01, tau * 0.6, 0.7, random() * TAU], [hz * 5.1, tau * 0.3, 0.8, random() * TAU]]), at, random.between(0.35, 1) ** 2 * Math.min(1, rate(at) / 260 + 0.25));
  }
  let glow = 0;
  add(out, make(seconds, t => {
    if (random() < rate(t) * 1.4 / RATE) glow = random.between(0.4, 1.3);
    glow *= 0.9945;
    return sizzle.step(random.noise(), 6400, 0.7).band * glow;
  }), 0, 1.1);
  return even(drive(even(out), 2.2));
}

const FOUR = [57, 64, 71, 78].map(hertz); // A, E, B and F sharp.

/** A tine of gold. It's struck like a bell, and what's left of it shimmers. */
function tine(random, seconds, hz, long) {
  return ring(seconds, [[1, 0.3, 1], [2, 0.22, 0.7], [3.01, 0.15, 0.55], [4.2, 0.09, 0.5], [6.3, 0.045, 0.5], [9.6, 0.015, 0.4]].flatMap(
    ([ratio, tau, gain]) => [[hz * ratio, tau * long, gain, random() * TAU], [hz * ratio * 1.0035, tau * long * 0.9, gain * 0.7, random() * TAU]]));
}

/** All four notes, one right after the other. `order` is how a hand goes over them, `gap` seconds apart. */
export function gold(random, seconds, { up = 1, long = 1, order = [0, 1, 2, 3], gap = 0.014 } = {}) {
  const out = blank(seconds);
  order.forEach((note, n) => add(out, tine(random, seconds, FOUR[note] * up, long), n * gap, [1, 0.9, 0.85, 0.8][note]));
  return even(out);
}

// --- What they do to the rest of the world ---

/** Air in front of a blade. It gets sharper until the blade is through, `fast` seconds in, and closes behind it. */
export function air(random, { low = 800, high = 5200, q = 1.1, fast = 0.045, after = 0.018 } = {}) {
  const near = new Filter(), far = new Filter();
  return make(fast + after * 7, t => {
    const open = t < fast ? (t / fast) ** 1.5 : fall(t - fast, after), x = random.noise();
    return (near.step(x, mix(low, high, open), q).band + 0.6 * far.step(x, 8600, 0.8).band * open) * (0.14 + 0.86 * open) * rise(t, 0.0015);
  });
}

/** It goes into rock up to the handle, and the rock spits. */
function bite(random, { hz = 410, deep: heavy = 0.6, spit = 0.4 } = {}) {
  const out = blank(0.34), hiss = new Filter();
  add(out, crack(random, { low: 1300, high: 7500, tau: 0.0034, click: 0.8 }), 0, 1.5);
  add(out, ring(0.12, [[hz, 0.017, 1], [hz * 2.13, 0.013, 0.9, 1], [hz * 3.7, 0.008, 0.8, 2], [hz * 5.9, 0.004, 0.6, 3]]), 0, 0.8);
  add(out, thump(0.16, { floor: 84, drop: 190, sag: 30, hold: 0.006, tau: 0.026, push: 2.6 }), 0, heavy);
  let glow = 0;
  add(out, make(0.3, t => {
    if (random() < 520 * fall(t, 0.07) / RATE) glow = random.between(0.4, 1.4);
    glow *= 0.994;
    return hiss.step(random.noise(), 6200, 0.7).band * glow * rise(t, 0.01);
  }), 0.004, spit);
  return add(out, snaps(random, { count: 7, spread: 0.09, low: 900, high: 3600, dry: 0.003 }), 0.02, 0.4);
}

// --- What each of them says ---

const FAST = 0.045; // How long the air in front of a blade takes to get sharp.
const SNAP = 0.008; // And in a slash. If it gets to somebody, the cut comes right after it and has to be the sharper of the two: Sword.LANDS.

/** A blade going past. It's there the moment you ask for it, sharpest after SNAP, and from then on it only falls. */
function sweep(random, { low, high, after }) {
  const near = new Filter(), again = new Filter(), edge = new Filter(), over = 0.24;
  return make(over, t => {
    const open = t < SNAP ? mix(0.62, 1, (t / SNAP) ** 1.4) : fall(t - SNAP, after), hz = low * (high / low) ** open, x = random.noise();
    const band = again.step(near.step(x, hz, 1.6).band, hz, 1.6).band;
    return (1.6 * band + 0.35 * edge.step(x, Math.min(15000, hz * 2.2), 1.2).band * open ** 2) * open ** 0.75 * rise(t, 0.0006) * rise(over - t, 0.05);
  });
}

/** It snaps out of the hand, goes past, and rings as it stops. It weighs nothing: whatever is heavy has hit somebody, or it's
 *  the third in a row. */
const slash = (blade, { low, high, wind = 1, loud = 1, long = 0.5 }) => (random, i) => {
  const out = blank(0.42);
  add(out, filter(crack(random, { low: 1600, high: 8000, tau: 0.0024, click: 0 }), "high", 1200), 0, 1.5);
  add(out, shape(blade(random, 0.06, { long: 0.12 }), t => fall(t, 0.012)), 0, 0.45);
  add(out, sweep(random, { low: low * [1, 1.25, 0.8][i], high: high * [1, 1.12, 0.9][i], after: [0.055, 0.046, 0.066][i] }), 0, 3.4 * wind);
  return add(out, shape(blade(random, 0.39, { long }), t => rise(t, 0.012) * rise(0.39 - t, 0.05)), SNAP - 0.004, 0.45 * loud);
};

/** In up to the handle, and it's still trembling. `shiver` is how many times a second. */
const stick = (blade, { rock, shiver, loud = 0.9, long = 1 }) => random => {
  const out = blank(0.62), quiver = turning();
  add(out, bite(random, { hz: rock }), 0, 1);
  const ringing = blade(random, 0.58, { long });
  return add(out, shape(ringing, t => 0.5 + 0.5 * Math.cos(quiver(shiver * mix(1, 0.6, rise(t, 0.4))))), 0.008, loud);
};

/** Twice, the second time an octave higher, and the canyon says it again. */
const here = blade => random => {
  const call = blank(0.36), out = blank(0.75);
  add(call, crack(random, { low: 2400, high: 8000, tau: 0.0014, click: 0.3 }), 0, 0.5);
  add(call, blade(random, 0.24, { long: 0.45 }), 0, 0.8);
  add(call, crack(random, { low: 2800, high: 9000, tau: 0.0014, click: 0.3 }), 0.115, 0.5);
  add(call, blade(random, 0.24, { up: 2, long: 0.45 }), 0.115, 1);
  return add(add(out, call), filter(call, "low", 2600), 0.23, 0.3);
};

/** Whoever is out can only whisper, and so can the sword they're pointing at: "psst, psst!" It's all breath, and a little of the blade. */
const ping = blade => random => {
  const out = blank(0.44);
  for (const at of [0, 0.16]) { // As far apart as the two rings that run away from it. See Blades.
    const lips = new Filter(), teeth = new Filter();
    add(out, make(0.012, t => lips.step(random.noise(), 1100, 0.9).band * fall(t, 0.0025)), at, 1.6);
    add(out, make(0.09, t => teeth.step(random.noise(), mix(5200, 7400, t / 0.09), 1.5).band * rise(t, 0.012) * rise(0.075 - t, 0.006)), at + 0.004, 0.9);
    add(out, crack(random, { low: 3600, high: 9000, tau: 0.0016, click: 0.2 }), at + 0.088, 0.35);
    add(out, shape(blade(random, 0.26, { up: 2, long: 0.4 }), t => rise(t, 0.025)), at, 0.5);
  }
  return out;
};

const DRAWN = 0.08; // Between the hand closing round it and the light coming out.

/** The hand has it, and it's out again. `climb` is what the light sings on its way out. */
const fetch = (blade, climb, { long = 1 } = {}) => random => {
  const out = blank(0.8);
  add(out, slap(random, { low: 480, high: 4600, tau: 0.007 }), 0, 0.9);
  add(out, thump(0.1, { floor: 112, drop: 160, sag: 20, hold: 0.003, tau: 0.017 }), 0, 0.45);
  add(out, blade(random, 0.12, { long: 0.25 }), 0, 0.45);
  add(out, air(random, { low: 1300, high: 7800, fast: DRAWN - 0.012, after: 0.024 }), 0.012, 1.1);
  add(out, crack(random, { low: 2600, high: 9500, tau: 0.002, click: 0.3 }), DRAWN, 0.8);
  climb.forEach((up, n) => add(out, blade(random, 0.62, { up, long }), DRAWN + n * 0.03, [0.6, 0.75, 1][n]));
  return out;
};

const FREE = 0.15; // How long the rock holds on to the golden one.
const HALF = Math.PI / 28; // Half a turn of one that has been knocked away. See Sword.WHIRL.

/** End over end and out of reach, once for every time the blade comes round. */
const lost = (blade, down, { long = 1 } = {}) => random => {
  const out = blank(0.9);
  down.forEach((up, n) => {
    const at = HALF * (n + 0.5);
    add(out, air(random, { low: 460, high: 3900 - 600 * n, q: 0.9, fast: FAST, after: 0.02 }), at - FAST, 1.3 * 0.86 ** n);
    add(out, blade(random, 0.3, { up, long: 0.42 * long }), at, 0.9 * 0.86 ** n);
  });
  return out;
};

// --- In flight ---

const AWAY = 2.4; // Longer than any of them flies.

/** The same thing over and over, `rate` times a second, and every other one is softer. */
function strokes(random, rate, build) {
  const out = blank(AWAY);
  for (let n = 0; (n + 1) / rate < AWAY; n++) add(out, build(n), n / rate + (n ? 0.004 * random() : 0), (n % 2 ? 0.62 : 1) * random.between(0.9, 1.05));
  return out;
}

/** Air going past something that's coming your way. */
const past = (random, low, high, q = 0.9) => {
  const wind = new Filter(), gust = shake(random, 9);
  return make(AWAY, t => wind.step(random.noise(), mix(low, high, 0.5 + 0.5 * gust(t)), q).band * rise(t, 0.02));
};

/** A gallop on muted strings. */
const fly_deep = random => add(strokes(random, 9.5, () => deep(random, 0.13, { long: 0.33 })), past(random, 700, 1900), 0, 0.2);

/** It just sings. */
function fly_glass(random) {
  const root = hertz(83), out = blank(AWAY);
  for (const [ratio, gain] of [[0.5, 0.35], [1, 1], [1.0035, 0.6], [1.5, 0.45], [2, 0.5], [3.01, 0.25], [4.02, 0.16]]) {
    const wave = turning(random() * TAU), breath = shake(random, 6);
    add(out, make(AWAY, t => Math.sin(wave(root * ratio)) * (0.75 + 0.25 * breath(t)) * rise(t, 0.022)), 0, gain);
  }
  return add(even(out), past(random, 3600, 7000), 0, 0.16);
}

/** It turns in the air, and every turn catches the light. */
const fly_steel = random => add(strokes(random, 14, n => shape(steel(random, 0.17, { up: n % 2 ? 1.5 : 1, long: 0.28 }), t => rise(t, 0.012))), past(random, 2600, 5600), 0, 0.22);

/** It spits all the way. */
function fly_hot(random) {
  const gust = shake(random, 13);
  return hot(random, AWAY, { rate: t => 60 + 190 * Math.max(0, gust(t)) ** 1.5 + 240 * fall(t, 0.05) });
}

/** A hand closes round the grip, and the leather gives a little. */
function draw(random, i) {
  const grip = new Filter(), rub = shake(random, 90), [from, to, slow] = [[900, 2700, 1], [900, 3100, 1], [900, 1900, 0.7], [1500, 4000, 0.8]][i];
  const out = make(0.11, t => grip.step(random.noise(), mix(from, to, rise(t, 0.03)), 2).band * (0.6 + 0.4 * rub(t)) * rise(t, 0.0015) * fall(t, 0.026 * slow));
  return add(out, slap(random, { low: 520, high: 3600, tau: 0.004 }), 0, 0.7);
}

const NOTCH = { low: 1400, high: 5200, tau: 0.0012, click: 0.4 };

/** One notch further back: a click, and the blade under the palm of a hand. Each one is played higher than the last. */
const wind = (blade, up) => random => {
  const out = blank(0.13);
  add(out, crack(random, NOTCH), 0, 0.8);
  return add(out, shape(blade(random, 0.12, { up, long: 0.2 }), t => fall(t, 0.024)), 0.001, 1);
};

/** As far as it goes. It locks, and the blade can't wait. */
const full = (blade, up) => random => {
  const out = blank(0.5);
  add(out, crack(random, NOTCH), 0, 0.7);
  add(out, crack(random, { low: 2600, high: 9000, tau: 0.0018, click: 0.5 }), 0.03, 1.1);
  return add(out, shape(blade(random, 0.45, { up, long: 0.6 }), t => fall(t, 0.15)), 0.03, 0.9);
};

const wind_gold = random => wind((random, seconds, { up, long }) => even(tine(random, seconds, FOUR[1] * up, long)), 1)(random);

// How fast and how bright the arm is, where the shoulder's weight comes from and goes to, and how high it flies off and for how long.
const SLINGS = [[0.032, 3000, 240, 84, 3600, 1], [0.024, 4300, 190, 104, 5200, 0.75], [0.042, 2300, 290, 68, 2500, 1.3], [0.036, 3400, 150, 92, 3900, 1.15]];

/** An arm goes all the way round, and lets go. */
function sling(random, i) {
  const out = blank(0.46), gone = new Filter(), sleeve = shake(random, 34), [fast, high, drop, floor, away, long] = SLINGS[i];
  add(out, crack(random, { low: 1200, high: 5600, tau: 0.0022, click: 0.6 }), 0, 0.8);
  add(out, air(random, { low: 420, high, q: 0.9, fast, after: 0.02 }), 0, 1.5);
  add(out, thump(0.2, { floor, drop, sag: 50, hold: 0.006, tau: 0.03, push: 3, lean: 0.5 }), 0.001, 0.38);
  // The last one's sleeve flaps.
  return add(out, make(0.42, t => gone.step(random.noise(), mix(away, away / 4, rise(t, 0.3)), 1.4).band * rise(t, 0.02) * fall(t, 0.075 * long) * (i === 3 ? 0.4 + 0.9 * Math.abs(sleeve(t)) : 1)), 0.03, 1.1);
}

/** The whole body is behind this one, and the air it leaves behind falls shut. It goes on top of a sling. */
function whoosh(random, i) {
  const out = blank(0.6), body = new Filter(), gone = new Filter();
  add(out, make(0.55, t => body.step(random.noise(), mix(260, [980, 860][i], rise(t, 0.022) * fall(t, 0.15)), 1.3).band * rise(t, 0.01) * fall(t, 0.085)), 0, 2.4);
  add(out, air(random, { low: 420, high: [2600, 2300][i], q: 0.9, fast: 0.04, after: 0.03 }), 0, 1.1);
  add(out, make(0.5, t => gone.step(random.noise(), mix(4800, 1200, rise(t, 0.13)), 1.2).band * rise(t, 0.03) * fall(t, 0.08)), 0.03, 0.7);
  return add(out, thump(0.2, { floor: 72, drop: 150, sag: 30, hold: 0.01, tau: 0.04, push: 2, lean: 0 }), 0.002, 0.3);
}

// --- When there's no beam for a moment ---

const STAIR = 0.058; // From one step of the stairs to the next. The beam goes down them when it goes out, and back up when it's back.

/** The light runs back into the handle, down the stairs, and with every step it's darker and there's less of it. The handle clicks
 *  shut, and that's all. */
const snuff = (blade, steps) => random => {
  const out = blank(0.3), shut = steps.length * STAIR;
  steps.forEach((up, n) => {
    const step = shape(blade(random, STAIR + 0.01, { up, long: 0.6 }), t => rise(STAIR - 0.004 - t, 0.006));
    add(out, filter(step, "low", [9000, 3800, 1700][n]), n * STAIR, [0.95, 0.75, 0.6][n]);
    add(out, crack(random, { low: 1800, high: 6400, tau: 0.0012, click: 0.4 }), n * STAIR, 0.75 * 0.6 ** n);
  });
  add(out, crack(random, { low: 900, high: 4200, tau: 0.0026, click: 0.9 }), shut, 0.5);
  return add(out, thump(0.1, { floor: 118, drop: 170, sag: 30, hold: 0.003, tau: 0.016, push: 2.4, lean: 0.4 }), shut, 0.36);
};

/** Flint. Whoever presses while there's no beam gets that far and no further. */
const FLINT = { low: 2300, high: 8200, tau: 0.0024, click: 0.5 };

function flint(random, i) {
  const out = blank(0.1), wheel = new Filter();
  add(out, make(0.03, t => wheel.step(random.noise(), [4300, 3900, 4700][i], 1.6).band * rise(t, 0.001) * fall(t, 0.007)), 0, 1);
  return add(out, crack(random, FLINT), 0.012, 0.8);
}

/** Flint, and it catches: the blade runs back up the stairs and brighter with every step. At the top the light is out, with a
 *  soft whoomp, and it stays. */
const relight = (blade, steps, { long = 1 } = {}) => random => {
  const out = blank(0.52), flame = new Filter(), top = 2 * STAIR;
  add(out, crack(random, FLINT), 0, 1.4);
  steps.slice(0, 2).forEach((up, n) => {
    const step = shape(blade(random, STAIR + 0.01, { up, long: 0.6 }), t => rise(STAIR - 0.004 - t, 0.006));
    add(out, filter(step, "low", [2200, 5200][n]), n * STAIR, [0.85, 0.95][n]);
    if (n) add(out, crack(random, { low: 1800, high: 6400, tau: 0.0012, click: 0.4 }), n * STAIR, 0.5);
  });
  add(out, shape(blade(random, 0.38, { up: steps[2], long: long * 0.7 }), t => rise(0.36 - t, 0.12)), top, 1.15);
  add(out, make(0.2, t => flame.step(random.noise(), mix(320, 5200, rise(t, 0.012) * fall(t, 0.045)), 0.9).band * rise(t, 0.003) * fall(t, 0.04)), top, 1.2);
  return add(out, thump(0.16, { floor: 92, drop: 130, sag: 30, hold: 0.006, tau: 0.028, push: 2, lean: 0.4 }), top, 0.35);
};

/** One, two, and this. It goes on top of the third slash: the air of a door slammed shut, and a floor under it. */
function third(random, i) {
  const out = blank(0.5), door = new Filter();
  add(out, air(random, { low: 420, high: [3400, 3000][i], q: 0.8, fast: 0.03, after: 0.042 }), 0, 4.2);
  add(out, thump(0.3, { floor: 62, drop: 260, sag: 60, hold: 0.012, tau: 0.055, push: 3.4, lean: 0.5 }), 0.002, 0.75);
  return add(out, make(0.42, t => door.step(random.noise(), mix(520, 3000, fall(t, 0.09)), 1).band * rise(t, 0.022) * fall(t, 0.085)), 0.015, 2.4);
}

/** Four notes in one stroke, and every slash goes over them another way: up, down, and from the inside out. */
const slash_gold = (random, i) => slash((random, seconds, how) => gold(random, seconds, { ...how, up: 2, order: [[0, 1, 2, 3], [3, 2, 1, 0], [1, 0, 2, 3]][i], gap: 0.03 }),
  { low: 720, high: 4000, loud: 1.2, long: 0.8 })(random, i);

/** Up the four notes, over and over. */
const fly_gold = random => add(strokes(random, 11, n => tine(random, 0.3, FOUR[n % 4] * (n % 8 < 4 ? 1 : 2), 0.4)), past(random, 1500, 4200), 0, 0.2);

/** End over end, and every turn takes one of its notes away. */
const lost_gold = random => lost((random, seconds, { up, long }) => even(tine(random, seconds, FOUR[up], long)), [3, 2, 1, 0], { long: 1.6 })(random);

/** The rock doesn't want to let go of it, and then it does: all four notes, from the bottom up, and they stay. */
function take_gold(random) {
  const out = blank(1.5), grit = new Filter(), edge = new Filter();
  add(out, slap(random, { low: 420, high: 4200, tau: 0.008 }), 0, 0.8);
  add(out, thump(0.12, { floor: 96, drop: 170, sag: 20, hold: 0.004, tau: 0.022 }), 0, 0.6);
  // Rock on steel, and the further out it gets, the higher.
  let catches = 0;
  add(out, make(FREE + 0.03, t => {
    if (random() < 260 / RATE) catches = random.between(0.5, 1.3);
    catches *= 0.9965;
    const out = t / FREE, x = random.noise();
    return (grit.step(x, mix(900, 2600, out), 2.4).band * 0.8 + edge.step(x, mix(3200, 6800, out), 5).band) * (0.3 + catches) * rise(t, 0.012) * rise(FREE + 0.03 - t, 0.028);
  }), 0.01, 1.2);
  add(out, snaps(random, { count: 9, spread: 0.16, low: 700, high: 3200, dry: 0.003 }), 0.03, 0.5);
  add(out, crack(random, { low: 2400, high: 9000, tau: 0.002, click: 0.4 }), FREE, 0.8);
  add(out, thump(0.2, { floor: 73, drop: 220, sag: 30, hold: 0.008, tau: 0.045, push: 2.6 }), FREE, 0.7);
  [0, 1, 2, 3].forEach(n => add(out, tine(random, 1.2, FOUR[n], 1.5), FREE + n * 0.055, 0.34));
  return add(out, tine(random, 1.1, FOUR[1] * 4, 1.2), FREE + 4 * 0.055, 0.22);
}

const dull = true;

export default [
  ...takes("slash_deep", 3, slash(deep, { low: 265, high: 2560, loud: 1.1 }), { dull }),
  ...takes("slash_glass", 3, slash(glass, { low: 1040, high: 6080, wind: 0.8, loud: 0.9 })),
  ...takes("slash_steel", 3, slash(steel, { low: 480, high: 3840, long: 0.4 })),
  ...takes("slash_hot", 3, slash(hot, { low: 415, high: 3520, loud: 1.2, long: 0.8 })),
  ...takes("draw", 4, draw, { dull }), ...takes("sling", 4, sling, { dull }), ...takes("whoosh", 2, whoosh, { dull }),
  ...takes("wind_deep", 1, wind(deep, 1), { dull }), ...takes("wind_glass", 1, wind(glass, 0.5), { dull }),
  ...takes("wind_steel", 1, wind(steel, 0.5), { dull }), ...takes("wind_hot", 1, wind(hot, 0.5), { dull }), ...takes("wind_gold", 1, wind_gold, { dull }),
  ...takes("full_deep", 1, full(deep, 4), { dull }), ...takes("full_glass", 1, full(glass, 2)),
  ...takes("full_steel", 1, full(steel, 2)), ...takes("full_hot", 1, full(hot, 2)), ...takes("full_gold", 1, full(gold, 2)),
  ...takes("fly_deep", 1, fly_deep, { dull }), ...takes("fly_glass", 1, fly_glass, { dull }), ...takes("fly_steel", 1, fly_steel), ...takes("fly_hot", 1, fly_hot),
  ...takes("stick_deep", 1, stick(deep, { rock: 330, shiver: 17, long: 1.3 }), { dull }), ...takes("stick_glass", 1, stick(glass, { rock: 520, shiver: 13, loud: 0.8 })),
  ...takes("stick_steel", 1, stick(steel, { rock: 440, shiver: 25 })), ...takes("stick_hot", 1, stick(hot, { rock: 380, shiver: 9, long: 2.2 })),
  ...takes("here_deep", 1, here(deep), { dull }), ...takes("here_glass", 1, here(glass)), ...takes("here_steel", 1, here(steel)), ...takes("here_hot", 1, here(hot)),
  ...takes("ping_deep", 1, ping(deep)), ...takes("ping_glass", 1, ping(glass)), ...takes("ping_steel", 1, ping(steel)), ...takes("ping_hot", 1, ping(hot)),
  ...takes("fetch_deep", 1, fetch(deep, [1, 1.5, 2], { long: 1.7 }), { dull }), ...takes("fetch_glass", 1, fetch(glass, [0.75, 1, 1.5])),
  ...takes("fetch_steel", 1, fetch(steel, [1, 1.5, 2])), ...takes("fetch_hot", 1, fetch(hot, [1, 1.5, 2], { long: 1.6 })),
  ...takes("lost_deep", 1, lost(deep, [2, 1.5, 1, 0.75], { long: 1.7 }), { dull }), ...takes("lost_glass", 1, lost(glass, [1.5, 1, 0.75, 0.5])),
  ...takes("lost_steel", 1, lost(steel, [2, 1.5, 1, 0.75])), ...takes("lost_hot", 1, lost(hot, [2, 1.5, 1, 0.75], { long: 1.6 })),
  ...takes("snuff_deep", 1, snuff(deep, [3, 2, 1]), { dull }), ...takes("snuff_glass", 1, snuff(glass, [1, 0.6674, 0.5]), { dull }),
  ...takes("snuff_steel", 1, snuff(steel, [1, 0.6674, 0.5]), { dull }), ...takes("snuff_hot", 1, snuff(hot, [2, 1.4983, 1]), { dull }), ...takes("snuff_gold", 1, snuff(gold, [2, 1, 0.5]), { dull }),
  ...takes("relight_deep", 1, relight(deep, [1, 2, 3], { long: 1.5 }), { dull }), ...takes("relight_glass", 1, relight(glass, [0.5, 0.6674, 1])),
  ...takes("relight_steel", 1, relight(steel, [0.5, 0.6674, 1])), ...takes("relight_hot", 1, relight(hot, [1, 1.4983, 2], { long: 1.4 })), ...takes("relight_gold", 1, relight(gold, [0.5, 1, 2])),
  ...takes("flint", 3, flint), ...takes("third", 2, third, { dull }),
  ...takes("slash_gold", 3, slash_gold), ...takes("fly_gold", 1, fly_gold),
  ...takes("stick_gold", 1, stick(gold, { rock: 470, shiver: 11, long: 1.2 })), ...takes("here_gold", 1, here(gold)),
  ...takes("lost_gold", 1, lost_gold), ...takes("take_gold", 1, take_gold),
];
