// What two people with swords do to each other. There are eight kinds of hit, and nobody may ever mix them up, so each
// is made of something else:
//
// - The blade kills. One clean cut, a breath of nothing, and then the blow and the burst in ko.mjs. That's all wet.
// - The blade gets their sword first. That's metal: one dead clank, all at once. In swords.mjs it flies off, and nothing
//   else ever sounds like that.
// - Two blades clash. One bang, and it throws both of them back. Everybody lives.
// - A shield takes the hit. That's glass, with a lot of air in it: it holds just long enough to crack all over, and then it
//   goes in a thousand pieces. Whoever was in there lives.
// - A fist is leather, and the head it meets is hollow. It smacks, it knocks, and there's no note in it that lasts.
// - A rock that falls on a head is brass. It's one note, and a silly one. Fists and rocks only make people look silly:
//   they'll be back on their feet in a second, and it sounds like it.
// - A pair of boots on the head kills, and it's the wettest of them all. The same brass gets one last word in, and then it
//   comes out at the sides. Once the boots are gone the face pops back up out of all that.
// - Whoever flies to their hook runs people over. That's wood: a set of pins, and they all go. It's in hook.mjs.
import {
  TAU, add, blank, drive, fall, filter, Filter, hertz, make, mix, pair, place, ring, rise, shape, tape, turning,
} from "../dsp.mjs";
import { crack, mush, slap, splat, squelch, takes, thump } from "../parts.mjs";
import { along, horn, shake, throat } from "../voices.mjs";

// --- The blade ---

// No two of them go through the same way: `edge` is where its hiss starts and ends, `again` is when it comes out on the other
// side, and `cloth` is how many threads of a jacket it takes along.
const CUTS = [
  { up: 1 }, { up: 1.1 }, { up: 0.92 },
  { up: 1.18, again: 0.021 },
  { up: 0.84, edge: [9500, 2100], slow: 1.7 },
  { up: 1.04, edge: [8600, 2400], slow: 1.4, cloth: 6 },
];

/** Through, and out on the other side before anybody has noticed. It's thin and dry: everything heavy comes after it. */
function cut(random, i) {
  const { up, edge = [9500, 2600], slow = 1, again = 0, cloth = 0 } = CUTS[i], out = blank(0.16);
  for (const [at, size] of again ? [[0, 1], [again, 0.8]] : [[0, 1]]) {
    const hiss = new Filter(), [from, to] = edge;
    add(out, crack(random, { low: 2600, high: 11000, tau: 0.0022, click: 0.25 }), at, 1.6 * size);
    add(out, make(0.08, t => hiss.step(random.noise(), up * mix(to, from, fall(t, 0.011 * slow)), 2.6).band * rise(t, 0.0006) * fall(t, 0.013 * slow)), at, 2.6 * size);
  }
  for (let n = 0, at = 0.007; n < cloth; n++, at += 0.0085 * 0.9 ** n) add(out, crack(random, { low: 1900 + 260 * n, high: 8000, tau: 0.0011, click: 0.3 }), at, 0.9 ** n);
  // Whatever it went through rings for a moment, like the rim of a glass.
  return add(out, ring(0.13, [[3150, 0.022, 1], [4720, 0.018, 0.8, 1], [7180, 0.012, 0.7, 2], [9900, 0.007, 0.5, 3]].map(([hz, tau, ...rest]) => [hz * up, tau * slow, ...rest])), 0, cloth ? 0.3 : 0.32);
}

// --- Two blades ---

/** Light doesn't give, so something else has to: an anvil and a bolt of lightning at once, and each half goes its own way. */
function clash_bang(random, i) {
  const out = pair(1.1), up = [1, 0.94, 1.07][i];
  // Not much of a thump: that's for when it's somebody and not something that gets hit.
  place(out, thump(0.3, { floor: 68, drop: 330, sag: 70, hold: 0.014, tau: 0.05, push: 5, lean: 0.6 }), 0, 0.32);
  // A bolt is a crowd of cracks that can't wait for each other.
  for (let k = 0, at = 0; k < 14; k++, at += random.wait(0.0065)) {
    place(out, crack(random, { low: 700, high: 8500, tau: random.between(0.002, 0.0055), click: 0.8 }), at, (k ? 1.15 : 2.1) * 0.88 ** k, k ? random.noise() * 0.8 : 0);
  }
  const anvil = [[790, 0.17, 0.8], [1180, 0.2, 1], [1790, 0.17, 0.95], [2840, 0.14, 1], [4110, 0.09, 0.7], [5730, 0.055, 0.5], [7900, 0.03, 0.4]];
  for (const side of [-1, 1]) {
    const half = ring(1, anvil.flatMap(([hz, tau, gain], k) => [[hz * up * (1 + side * 0.004), tau, gain, k], [hz * up * (1.007 + side * 0.003), tau * 0.8, gain * 0.6, 2 * k]]));
    // It bends down as it's thrown clear, one side a little further than the other.
    place(out, tape(half, t => 1 - (side < 0 ? 0.24 : 0.17) * rise(t, 0.4)), 0.0006 * (side + 1), 0.52, side * 0.75);
    const air = new Filter();
    place(out, make(0.42, t => air.step(random.noise(), mix(3400, 480, rise(t, 0.36)), 1.7).band * rise(t, 0.03) * fall(t, 0.11)), 0.012, 1.3, side);
  }
  return out;
}

const STILL = 0.1; // How long the picture stands still after a hit. See CUT_FREEZE in series.gd.

/** "Tock! Crrrrk..." It's as thick as the bottom of a bottle, so the blow stops dead on it. Then the cracks run all the way round, and
 *  each one is in more of a hurry than the last. */
function burst_hit(random, i) {
  const out = pair(0.2), up = [1, 1.09, 0.92][i];
  place(out, crack(random, { low: 1100, high: 9000, tau: 0.0024, click: 1 }), 0, 1.7);
  place(out, thump(0.09, { floor: 120, drop: 260, sag: 40, hold: 0.004, tau: 0.018, push: 3, lean: 0.5 }), 0, 0.6);
  place(out, ring(0.09, [[415, 0.024, 1], [968, 0.017, 0.9], [1720, 0.012, 0.8], [2910, 0.009, 0.7], [4630, 0.006, 0.5]].map(([hz, ...rest], k) => [hz * up, ...rest, k])), 0, 0.5);
  for (let at = 0.014, gap = 0.015, k = 0; at < STILL + 0.02; at += gap, gap = Math.max(gap * 0.84, 0.0026), k++) {
    const share = Math.min(1, at / STILL), side = (k % 2 ? 1 : -1) * share * 0.9, hz = up * random.octaves(1500, 2600) * mix(1, 2, share);
    place(out, crack(random, { low: mix(1500, 3200, share), high: 11000, tau: 0.0016, click: 0.3 }), at, mix(0.8, 1.5, share), side);
    place(out, ring(0.03, [[hz, 0.006, 1, k], [hz * 1.62, 0.004, 0.7, 2 * k]]), at, mix(0.22, 0.42, share), side);
  }
  return out;
}

// What the splinters land on, from the first to the last: down through E minor.
const SPLINTERS = [100, 98, 95, 93, 91, 88, 86, 83];

/** "KRRSSSH!" All the air that was in there gets out at once, and it takes the glass along. Every splinter is a small bell, and they come
 *  down on both sides, lower and lower: whatever kept somebody alive is gone. */
function burst(random, i) {
  const out = pair(1), up = [1, 1.09, 0.92][i], bowl = new Filter();
  place(out, thump(0.34, { floor: 74, drop: 280, sag: 90, hold: 0.012, tau: 0.05, push: 5, lean: 0.6 }), 0, 0.5);
  place(out, thump(0.3, { floor: 210, drop: 620, sag: 150, hold: 0.02, tau: 0.055, push: 2.5, lean: 0.4 }), 0, 0.3);
  place(out, make(0.5, t => bowl.step(random.noise(), up * mix(320, 1150, fall(t, 0.06)), 0.9).band * rise(t, 0.001) * fall(Math.max(0, t - 0.03), 0.085)), 0, 3.4);
  place(out, slap(random, { low: 600, high: 10000, tau: 0.018 }), 0, 2.1);
  for (const side of [-1, 1]) {
    const wash = new Filter();
    place(out, make(0.5, t => wash.step(random.noise(), mix(2800, 8200, fall(t, 0.12)), 0.8).band * rise(t, 0.001) * mix(0.6, 1, rise(t, 0.07)) * fall(t, 0.1)), 0, 1.2, side * 0.8);
  }
  for (let k = 0; k < 44; k++) {
    const late = random() ** 1.9, hz = hertz(SPLINTERS[Math.min(SPLINTERS.length - 1, Math.floor(late * 5 + random() * 3.2))]) * random.between(0.994, 1.006);
    const tau = random.between(0.014, 0.045) * mix(0.8, 1.6, late);
    const piece = ring(0.24, [[hz, tau, 1, random() * TAU], [hz * 2.76, tau * 0.4, 0.5, random() * TAU], [hz * 5.4, tau * 0.18, 0.3, random() * TAU]].filter(([one]) => one < 15000));
    place(out, piece, 0.012 + 0.6 * late, random.between(0.2, 0.5) * (1 - 0.7 * late) * mix(0.6, 1, rise(late, 0.12)), random.noise());
  }
  return out;
}

const TURN = 0.11; // How long a parry rings before it turns round.

/** A blade that was meant for somebody turns round in the air, and so does the sound: "ting!" and then "gnit", and it's off. */
function parry(random, i) {
  const out = blank(0.42), up = [1, 1.5, 0.75][i], away = new Filter();
  add(out, crack(random, { low: 1700, high: 9500, tau: 0.0026, click: 0.8 }), 0, 1.5);
  add(out, thump(0.14, { floor: 118, drop: 330, sag: 40, hold: 0.004, tau: 0.024, push: 3 }), 0, 0.3);
  // E and B, whichever of them is on top.
  const there = shape(ring(TURN, [[1319, 0.052, 1, 3], [1978, 0.048, 0.8, 9], [2637, 0.045, 1, 13], [3951, 0.036, 0.7, 19], [5290, 0.03, 0.6, 27], [7930, 0.022, 0.4, 39]]
    .flatMap(([hz, tau, gain, beat], k) => [[hz * up, tau, gain, k], [hz * up + beat, tau * 0.85, gain * 0.7, 2 * k + 1]])), t => rise(t, 0.0015));
  add(out, there, 0, 0.5);
  add(out, there.slice().reverse(), TURN, 0.5);
  return add(out, make(0.2, t => away.step(random.noise(), mix(5200, 1300, rise(t, 0.12)), 1.4).band * rise(t, 0.003) * fall(t, 0.035)), 2 * TURN, 1);
}

/** "Klank!" It's out of their hand. There's nobody to hold it any more, so whatever could have rung is dead before it starts. */
function disarm(random, i) {
  const out = blank(0.3), up = [1, 1.08, 0.93][i];
  const pipe = [[784, 0.04, 1], [1453, 0.038, 1], [2190, 0.032, 1], [3310, 0.022, 0.9], [4870, 0.014, 0.7]].map(([hz, ...rest], k) => [hz * up, ...rest, k]);
  // The blow, and then the handle rattles past the fingers that wanted to keep it.
  for (const [at, gain, pitch] of [[0, 1, 1], [0.036, 0.4, 1.26], [0.061, 0.22, 1.12]]) {
    add(out, crack(random, { low: 1500 * pitch, high: 8000, tau: 0.003, click: 0.9 }), at, 1.6 * gain);
    add(out, drive(ring(0.17, pipe.map(([hz, ...rest]) => [hz * pitch, ...rest])), 1.6), at, 0.75 * gain);
  }
  return add(out, thump(0.14, { floor: 130, drop: 160, sag: 30, hold: 0.004, tau: 0.02, push: 3, lean: 0.5 }), 0, 0.5);
}

// --- Fists ---

/** Something round and rubber gets it: down, and up again. `ask` is how far up the question goes. */
function rubber(random, seconds, { high = 460, low = 165, ask = 350, soft = 0.085, turn = 0.055 } = {}) {
  const wave = turning(), over = turning(), rim = turning(), shiver = turning();
  return drive(make(seconds, t => {
    const hz = t < turn ? mix(low, high, fall(t, turn * 0.3)) : mix(low, ask, rise(t - turn, seconds - turn));
    const lips = 0.72 + 0.28 * Math.sin(shiver(mix(17, 34, t / seconds)));
    return (Math.sin(wave(hz)) + 0.5 * Math.sin(over(hz * 2.02)) + 0.2 * Math.sin(rim(hz * 4.9))) * rise(t, 0.0012) * mix(1, lips, rise(t, 0.04)) * fall(Math.max(0, t - 0.02), soft);
  }), 2.4, 0.35);
}

/** "Paff-tock!" A glove the size of a pillow meets a head, and there's nothing in it. */
function sock(random, i) {
  const out = blank(0.3), up = [1, 1.14, 0.88][i], glove = new Filter(), skull = turning(), brow = turning();
  add(out, slap(random, { low: 620 * up, high: 5600, tau: 0.016 }), 0, 3.4);
  add(out, crack(random, { low: 1100, high: 4800, tau: 0.0032, click: 0.4 }), 0, 1.2);
  // All the air goes out of the glove.
  add(out, make(0.2, t => glove.step(random.noise(), up * mix(420, 2400, fall(t, 0.022)), 0.8).band * rise(t, 0.0012) * fall(t, 0.034)), 0, 3.2);
  add(out, thump(0.16, { floor: 96 * up, drop: 140, sag: 20, hold: 0.008, tau: 0.026, push: 2.6 }), 0, 0.6);
  // The head nods back. Nobody has moved anything in there for years.
  const hollow = t => {
    const hz = up * mix(220, 350, fall(t, 0.016));
    return (Math.sin(skull(hz)) + 0.55 * Math.sin(brow(hz * 2.76)) * fall(t, 0.012)) * rise(t, 0.0014) * fall(Math.max(0, t - 0.012), 0.015);
  };
  return add(out, drive(make(0.12, hollow), 2, 0.3), 0.085, 0.62);
}

/** They land on their backside, which has a bounce left in it: "bup, bup". */
function flop(random, i) {
  const out = blank(0.3), up = [1, 1.12][i];
  for (const [at, gain, note] of [[0, 1, 235], [0.105, 0.5, 300]]) {
    add(out, slap(random, { low: 380, high: 2600, tau: 0.007 }), at, 0.8 * gain);
    add(out, rubber(random, 0.1, { high: note * 1.5 * up, low: note * up, ask: note * 1.3 * up, soft: 0.022, turn: 0.022 }), at, 0.9 * gain);
  }
  return out;
}

const SHAKE = 0.3; // How long somebody shakes their head before they're up.

/** "Blblblblb-hup!" They shake their head, and are back on their feet right at the end. */
function up(random, i) {
  const out = blank(SHAKE + 0.12), higher = [1, 1.1][i];
  const cheeks = throat(random, SHAKE, along([[0, 205 * higher], [SHAKE, 330 * higher]]), [
    [along([[0, 420], [SHAKE, 760]]), 3, 1.2], [along([[0, 1050], [SHAKE, 1750]]), 4, 1], [2800, 4, 0.4],
  ], { width: 0.09, breath: 0.3, gain: t => mix(0.55, 1, t / SHAKE) * (0.5 - 0.5 * Math.cos(TAU * 23 * t)) ** 0.7 * rise(SHAKE - t, 0.02) });
  add(out, cheeks, 0, 1);
  const wave = turning();
  add(out, make(0.09, t => Math.sin(wave(mix(420, 1150, rise(t, 0.05)) * higher)) * rise(t, 0.003) * fall(Math.max(0, t - 0.03), 0.016)), SHAKE, 0.95);
  return add(out, slap(random, { low: 700, high: 4200, tau: 0.005 }), SHAKE, 0.4);
}

// --- What comes down on a head ---

const reed = (random, seconds, hz, bright, options) =>
  filter(horn(random, seconds, [hz], { width: 0.075, air: 0.25, scoop: 1.6, sag: 5, ...options }), "low", bright);

/** "Honk!" A rock falls on somebody's head, and it turns out to be a horn. */
function boop(random, i) {
  const out = blank(0.2);
  add(out, slap(random, { low: 500, high: 3800, tau: 0.004 }), 0, 0.3);
  return add(out, reed(random, 0.155, [466, 523, 415][i], 5200), 0.004, 0.55);
}

const POPS = 0.08; // How long they take to get their shape back. See fighter_model.gd.

/** The horn breathes in again, and its rubber jumps back into shape. The note goes with all three above. */
function boop_up(random) {
  const out = blank(0.18), rubber = turning();
  add(out, reed(random, POPS + 0.015, 699, 2400, { air: 1.2, scoop: 0.6, sag: -4 }), 0, 0.5);
  return add(out, make(0.09, t => Math.sin(rubber(mix(330, 740, rise(t, 0.03)))) * rise(t, 0.003) * fall(Math.max(0, t - 0.02), 0.014)), POPS, 0.6);
}

/** "Hwonk-splutch!" The same horn, but these are somebody's boots, and nothing in it stays in it. */
function stomp(random, i) {
  const out = blank(0.42), up = [1, 1.14, 0.88][i];
  // Flat, wet and right away. There's not much of a thump, because the blow is still to come.
  add(out, slap(random, { low: 380, high: 5200, tau: 0.009 }), 0, 3.4);
  add(out, thump(0.12, { floor: 90, drop: 240, sag: 45, hold: 0.006, tau: 0.02, push: 3, lean: 0.5 }), 0, 0.25);
  // It goes all the way down with the boots, until there's nothing left of it to honk.
  const honk = tape(reed(random, 0.14, 520 * up, 4600, { scoop: 0, sag: 0 }), t => mix(1.15, 0.4, rise(t, 0.04)));
  add(out, shape(honk, t => fall(Math.max(0, t - 0.03), 0.013)), 0.002, 0.6);
  // And it all comes out at the sides.
  add(out, splat(random, { seconds: 0.3, bright: 3000 * up, dull: 700, close: 0.07, gap: 0.013, slow: 1.22, tau: 0.09, q: 2 }), 0.002, 5.5);
  add(out, mush(random, { seconds: 0.24, from: 1900, to: 80, thin: 0.06, low: 500, high: 4400 }), 0.004, 2.4);
  return add(out, squelch(random, { seconds: 0.18, slip: 130, start: 420 * up, end: 1700 * up, q: 5 }), 0.06, 3.6);
}

const FLAPS = Math.PI / 27; // How long a pancake's edges take from one flap to the next. See SLAPS in pancake.gd.

/** "Pop! Flub-flub-flub." The boots are gone, so the face comes back up, and the rest of him flaps until it lies still. */
function stomp_pop(random, i) {
  const out = blank(0.44), cheeks = turning(), up = [1, 1.2, 0.85][i];
  add(out, crack(random, { low: 900, high: 4200, tau: 0.0012, click: 0.4 }), 0, 0.5);
  add(out, make(0.09, t => Math.sin(cheeks(up * mix(480, 1300, rise(t, 0.016)))) * rise(t, 0.001) * fall(Math.max(0, t - 0.012), 0.013)), 0, 1);
  add(out, make(0.1, t => random.noise() * rise(t, 0.004) * fall(t, 0.012)), 0.012, 0.12);
  // Each flap is weaker than the last, and there's less and less left to flap.
  for (let k = 1; k <= 3; k++) {
    const loud = 1.5 * 0.6 ** k;
    add(out, slap(random, { low: 420, high: 3600, tau: 0.006 }), FLAPS * k, 1.5 * loud);
    add(out, squelch(random, { seconds: 0.055, slip: 240, start: 1000 * up * 0.86 ** k, end: 420 * up, q: 3 }), FLAPS * k, 1.6 * loud);
  }
  return out;
}

/** "Ooooo." The shells swell around whoever is far behind: three glasses with a finger on the rim, each higher than the last. Nobody
 *  has to look up for it. */
function shield() {
  const out = blank(0.62);
  for (const [k, note] of [76, 83, 88].entries()) {
    const hz = hertz(note), rim = t => Math.sin(TAU * hz * t) + 0.5 * Math.sin(TAU * hz * 1.004 * t) + 0.12 * Math.sin(TAU * hz * 2 * t);
    add(out, make(0.44, t => rim(t) * rise(t, 0.08) * fall(Math.max(0, t - 0.1), 0.075) * rise(0.44 - t, 0.05)), 0.09 * k, 1 - 0.22 * k);
  }
  return out;
}

const dull = true;

export default [
  ...takes("cut", CUTS.length, cut),
  ...[0, 1, 2].map(i => ({ name: `clash_bang_${i + 1}`, make: random => clash_bang(random, i) })),
  ...[burst_hit, burst].flatMap(build => [0, 1, 2].map(i => ({ name: `${build.name}_${i + 1}`, make: random => build(random, i) }))),
  { name: "shield_1", make: () => [shield()] },
  ...takes("parry", 3, parry), ...takes("disarm", 3, disarm),
  ...takes("sock", 3, sock, { dull }), ...takes("flop", 2, flop, { dull }), ...takes("up", 2, up, { dull }),
  ...takes("boop", 3, boop, { dull }), ...takes("boop_up", 2, boop_up, { dull }),
  ...takes("stomp", 3, stomp, { dull }), ...takes("stomp_pop", 3, stomp_pop, { dull }),
];
