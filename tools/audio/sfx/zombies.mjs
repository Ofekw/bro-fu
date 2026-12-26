// Night of the Living Bros. They don't want brains, they want their bro. "Brrrr-" goes one of Moon's as it rears up, with its
// lips as cold as the grave, and "-OOOH!" as it pounces. Sun's wake up as what they've always been, so a dead rooster crows on
// its way out of the ground and clucks before it pounces. What's left of everybody's hands is a xylophone.
import { Filter, TAU, add, blank, drive, fall, filter, make, mix, ring, rise, turning } from "../dsp.mjs";
import { clunk, crack, lump, snaps, takes, thump } from "../parts.mjs";
import { along, crow, howl, shake, squawk, throat } from "../voices.mjs";
import { bro, say } from "./brofu.mjs";

const REAR = 0.22; // Fighter.REAR_TIME
const FINGERS = [1318.51, 1567.98, 1864.66, 2217.46, 2637.02]; // E, G, B flat, C sharp, E: every graveyard is in this key.

// How a coyote says "bro", and what the grave has done to its voice.
const COLD = {
  size: 1, lips: 0.07, hum: 0.25, curl: 0.05, glide: 0.08, pop: 0.3, push: 2.8, r: [460, 1080, 1480, 0.85], o: [530, 950, 2480], shut: [360, 740],
  q: [6, 11, 7.5], bright: [0.8, 0.45, 0.45], width: 0.06, breath: 0.6, jitter: 0.035, rough: () => 0.45,
};
// Two beaks to cluck with. A listening model found these the most like a hen's, out of hundreds.
const HENS = [
  { f1: 883, f2: 1700, f3: 3730, q: 6.5, b1: 1.24, b2: 1.51, b3: 1.34, shut: 0.745, width: 0.04, jitter: 0.003, breath: 0.233, push: 2.6, unsteady: 0.006 },
  { f1: 881, f2: 1560, f3: 3640, q: 6.42, b1: 1.38, b2: 1.35, b3: 1.06, shut: 1, width: 0.046, jitter: 0.007, breath: 0.318, push: 2.4, unsteady: 0.047 },
];

/** One bone hit with another. */
function bone(random, hz, long = 0.055) {
  const out = ring(0.34, [[hz, long, 1], [hz * 3.02, long * 0.3, 0.6, 1], [hz * 6.4, long * 0.1, 0.5, 2], [hz * 0.51, long * 0.4, 0.35, 0.6]]);
  return add(out, make(0.01, t => random.noise() * fall(t, 0.0013)), 0, 0.8);
}

/** Someone comes up through the ground: turf tears and clods fly. */
function earth(random, size) {
  const out = blank(0.55 * size + 0.15), torn = new Filter(), low = new Filter(), rip = shake(random, 60);
  add(out, thump(0.24 * size, { floor: 84 / size, drop: 190, sag: 34, hold: 0.008 * size, tau: 0.035 * size, push: 3 }), 0, 1);
  add(out, make(0.4 * size, t => {
    const x = random.noise();
    return (low.step(x, 420, 0.8).band + 0.8 * torn.step(x, 2300 - 1200 * rise(t, 0.12), 0.9).band) * (0.6 + 0.6 * Math.abs(rip())) * rise(t, 0.002) * fall(t, 0.05 * size);
  }), 0, 2);
  for (let k = 0; k < 5 * size + 2; k++) add(out, lump(random, { low: 240, high: 2600, count: 8, tau: 0.02 }), 0.02 + 0.3 * size * random() ** 1.4, random.between(0.35, 0.7));
  return out;
}

/** Two quick strokes under the floor, and the clod they throw up. */
function scrabble(random, i) {
  const out = blank(0.16), claw = new Filter(), low = new Filter(), nails = turning(), size = [1, 1.18, 0.88, 1.06][i];
  for (const [at, loud] of [[0, 1], [0.045, 0.8]]) {
    add(out, make(0.042, t => {
      const x = random.noise(), teeth = 0.35 + 0.65 * Math.max(0, Math.sin(nails(210 * size)));
      return (claw.step(x, size * mix(800, 2300, t / 0.042), 1.7).band * teeth + 0.9 * low.step(x, 240, 1).band) * rise(t, 0.003) * rise(0.042 - t, 0.018);
    }), at, 1.8 * loud);
  }
  add(out, thump(0.1, { floor: 98 * size, drop: 60, sag: 16, hold: 0.004, tau: 0.018, push: 1.6 }), 0.004, 0.5);
  return add(out, lump(random, { low: 260, high: 1500, count: 7, tau: 0.012, long: 0.06 }), 0.085, 0.5);
}

/** Up comes a hand, and opens one finger at a time. Then they drum on the ground, faster and faster, until whoever is down
 * there can't wait any longer: Grave.WAIT. */
function hand(random, i) {
  const from = 0.33, key = 2 ** (i / 6), out = add(blank(1), earth(random, 0.8), 0, 0.8);
  FINGERS.forEach((hz, k) => add(out, bone(random, hz * key, 0.05), 0.065 + 0.05 * k, 0.8 + 0.1 * k));
  for (let at = from, n = 0; at < 0.985; n++) {
    const way = (at - from) / (1 - from), hard = mix(0.8, 1.1, way);
    add(out, bone(random, FINGERS[n % 2 ? 4 : 2] * 0.85 * key * 2 ** (0.4 * way), 0.036), at, hard);
    add(out, clunk(random, mix(420, 620, way) + 60 * (n % 2), { tau: 0.007, bright: 0.9 }), at, 0.77 * hard);
    at += 1 / mix(15, 26, way);
  }
  return out;
}

/** The ground bursts open, and whoever comes out has something to say. */
function burst(random, shout, at, loud) {
  const out = add(blank(1.2), earth(random, 1.7), 0, 0.8);
  add(out, shout(), at, loud);
  // Whatever flew up with them comes down on the stones around.
  for (let k = 0; k < 7; k++) add(out, lump(random, { low: 300, high: 2800, count: 6, tau: 0.014 }), 0.5 + 0.09 * k + 0.05 * random(), 0.45 * 0.85 ** k);
  return out;
}

/** "BROO-HOO-oo-HOOOO!" It gets as far as the "oh". Then its voice breaks, twice. */
function wake(random) {
  return burst(random, () => {
    const long = 0.95, sway = shake(random, 7), chest = along([[0, 66], [0.12, 92], [0.36, 142], [0.6, 118], [long, 62]]);
    const breaks = [[0.3, 0.14, FINGERS[1], FINGERS[1]], [0.52, long - 0.52, FINGERS[2], FINGERS[0]]];
    const broken = t => Math.max(...breaks.map(([at, s]) => rise(t - at, 0.006) * rise(at + s - t, 0.006)));
    const out = bro(random, COLD, long, t => chest(t) * (1 + 0.035 * sway()), t => rise(long - t, 0.3) * (1 - broken(t)));
    for (const [at, s, from, to] of breaks) {
      const hz = t => mix(from, to, (t / s) ** 1.5) * (1 - 0.35 * fall(t, 0.007)) * (1 + 0.03 * sway());
      add(out, howl(random, s, hz, { open: () => 0.45, gain: t => rise(t, 0.004) * rise(s - t, 0.012), waver: 0.02 }), at, 0.55);
    }
    return out;
  }, 0.02, 1.7);
}

/** Through the air it comes. */
function rush(random) {
  const air = new Filter();
  return make(0.42, t => air.step(random.noise(), 2600 * 0.22 ** (t / 0.42), 1.4).band * rise(t, 0.05) * fall(Math.max(0, t - 0.08), 0.11) * rise(0.42 - t, 0.1));
}

/** "Brrrr-" Cold lips flap against each other, faster and faster. */
function rear(random, i) {
  const flap = turning(), pop = new Filter(), long = REAR;
  const voice = throat(random, long, t => mix(105, 178, t / long) * (1 + 0.05 * i), [[430, 4, 1], [980, 5, 0.8], [2400, 6, 0.6]], { width: 0.1, jitter: 0.02, breath: 0.8 });
  const lips = make(long, t => pop.step(random.noise(), 1300, 0.7).band);
  const open = make(long, t => Math.max(0, Math.sin(flap(mix(23, 34, t / long)))) ** 0.7 * mix(0.6, 1, t / long) * rise(t, 0.004) * rise(long - t, 0.008));
  return drive(voice.map((x, n) => (2 * x + 0.8 * lips[n]) * (open[n] ?? 0)), 2.2, 0.2);
}

/** "-OOOH!" */
function pounce(random, i) {
  const long = 0.55, out = blank(long), sway = shake(random, 9), pitch = along([[0, 180], [0.07, 300 + 20 * i], [0.2, 262], [long, 112]]);
  add(out, say(random, { ...COLD, rough: () => 0.25, jitter: 0.025 }, long, t => pitch(t) * (1 + 0.03 * sway()), t => rise(t, 0.006) * rise(long - t, 0.3), [
    [0, 330, 720, 2200, 1], [0.035, 600, 1040, 2500, 1], [0.3, 560, 950, 2500, 0.9], [long, 380, 760, 2300, 0.6],
  ]), 0, 1.4);
  return add(out, rush(random), 0, 1.1);
}

/** "Buk-buk-buk." Every one of them comes with a knock. */
function cluck(random, i) {
  const out = blank(REAR + 0.02), n = 3 + i, gaps = Array.from({ length: n }, (_, k) => 0.9 ** k), all = gaps.reduce((a, b) => a + b, 0);
  let at = 0;
  for (let k = 0; k < n; k++) {
    const gap = gaps[k] / all * REAR, long = 0.88 * gap, hz = 387 * 1.42 ** (k / (n - 1));
    add(out, squawk(random, HENS[i], long, along([[0, 0.65 * hz], [0.35 * long, hz], [long, 0.87 * hz]]), { rough: () => 0.37 }), at, 0.85 + 0.25 * k / n);
    add(out, make(0.018, t => Math.sin(TAU * (260 - 2600 * t) * t) * fall(t, 0.004) * rise(t, 0.0006)), at, 0.9);
    add(out, filter(make(0.012, t => random.noise() * fall(t, 0.003)), "band", 2300, 1.6), at + long - 0.004, 0.09);
    at += gap;
  }
  return out;
}

/** "B'GAWWWK!" */
function gawk(random, i) {
  const out = blank(0.55), start = 0.1, long = 0.32, top = 887 * (1 + 0.045 * i);
  add(out, squawk(random, HENS[i], 0.08, along([[0, 0.55 * top], [0.08, 0.5 * top]])), 0, 0.7);
  add(out, squawk(random, HENS[i], long, along([[0, 0.6 * top], [0.05, top], [0.45 * long, 0.95 * top], [long, 0.83 * top]]), { rough: t => 0.67 * rise(t, 0.06), open: 0.12, off: 0.25 }), start, 1.15);
  return add(out, rush(random), 0, 0.8);
}

/** CHOMP, sluuurp. It's crisp on the outside, and what's inside goes up like a noodle. */
function bite(random, i) {
  const out = blank(0.5), long = 0.34 - 0.04 * i, at = 0.05, top = 3000 - 400 * i, suck = turning(), air = new Filter(), wet = shake(random, 45);
  add(out, clunk(random, 1240 - 90 * i, { tau: 0.007, bright: 1 }), 0, 1);
  add(out, crack(random, { low: 1100, high: 6500, tau: 0.005, click: 0.9 }), 0, 0.9);
  add(out, snaps(random, { count: 30, spread: 0.1, low: 900, high: 5200, dry: 0.006 }), 0.004, 1.5);
  add(out, filter(make(0.12, t => random.noise() * fall(t, 0.03) * rise(t, 0.002)), "band", 1700, 0.8), 0, 1);
  add(out, make(long, t => {
    const hz = mix(380, top, (t / long) ** 2.2), x = suck(hz), flap = 0.55 + 0.45 * Math.sin(TAU * (28 + 40 * t / long) * t);
    return (Math.sin(x) + 0.45 * Math.sin(2 * x) + 1.6 * air.step(random.noise(), 1.4 * hz, 5).band) * (flap + 0.4 * wet()) * rise(t, 0.01) * rise(long - t, 0.012);
  }), at, 2.4);
  return add(out, clunk(random, 0.8 * top, { tau: 0.006, bright: 0.9 }), at + long, 1.1);
}

/** Gulp. "Urp!" The mouth opens wide and pops shut on it, before anything else can happen. */
function burp(random) {
  const out = blank(0.5), gulp = turning(), at = 0.12, long = 0.26, wet = shake(random, 22);
  add(out, make(0.09, t => Math.sin(gulp(mix(210, 520, (t / 0.09) ** 2))) * rise(t, 0.008) * rise(0.09 - t, 0.02)), 0, 0.9);
  add(out, clunk(random, 300, { tau: 0.012, bright: 0.3 }), 0.085, 0.6);
  const pitch = along([[0, 100], [0.04, 150], [0.16, 135], [long, 80]]), mouth = along([[0, 0.55], [0.06, 1.1], [0.18, 1], [long, 0.6]]);
  const said = throat(random, long, t => pitch(t) * (1 + 0.1 * wet()), [[t => 780 * mouth(t), 4, 1.1], [t => 1510 * mouth(t), 6, 1.2], [2550, 7, 1.6]], {
    gain: t => rise(t, 0.01) * (0.8 + 0.3 * wet()) * rise(long - t, 0.03), rough: () => 0.15, width: 0.06, jitter: 0.08, breath: 0.3,
  });
  add(out, drive(said, 4, 0.25), at, 1.8);
  return add(out, clunk(random, 760, { tau: 0.008, bright: 0.8 }), at + long, 0.8);
}

/** Without a grudge to hold it together, a skeleton is a heap. The skull is the last to hear about it. */
function heap(random) {
  const out = blank(1.1);
  for (let k = 0; k < 14; k++) add(out, bone(random, 2350 * 2 ** (-k / 7.5 + 0.1 * random.noise()), 0.04), 0.004 + 0.03 * k + 0.008 * random(), random.between(0.7, 1));
  for (const [k, at] of [0.5, 0.66, 0.76, 0.82, 0.855].entries()) {
    add(out, bone(random, 640 * (1 + 0.05 * k), 0.05), at, 1.1 * 0.76 ** k);
    add(out, clunk(random, 330, { tau: 0.014, bright: 0.5 }), at, 0.8 * 0.76 ** k);
  }
  return out;
}

/** The walls went over somebody. The fingers fold up again, and the lid goes back on like a pan's, round and round on its rim. */
function lid(random) {
  const out = blank(1.3), hz = FINGERS[0] / 2, shut = 0.325;
  FINGERS.toReversed().forEach((tone, k) => add(out, bone(random, tone, 0.05), 0.055 * k, 0.9 * 0.96 ** k));
  add(out, thump(0.3, { floor: 60, drop: 140, sag: 40, hold: 0.01, tau: 0.06, push: 3 }), shut, 0.9);
  add(out, clunk(random, 210, { tau: 0.03, bright: 0.5 }), shut, 0.8);
  add(out, crack(random, { low: 700, high: 3800, tau: 0.008, click: 0.7 }), shut, 0.65);
  let at = shut + 0.07, gap = 0.13;
  for (let k = 0; gap > 0.018; k++) {
    const side = k % 2 ? 1.12 : 1, loud = 1.4 * mix(1, 0.75, Math.min(1, k / 12));
    add(out, ring(0.12, [[hz * side, 0.05, 1], [2.31 * hz * side, 0.03, 0.8, 1], [4.1 * hz * side, 0.015, 0.5, 2]]), at, loud);
    add(out, clunk(random, 1.45 * hz * side, { tau: 0.007, bright: 0.8 }), at, 0.7 * loud);
    at += gap; gap *= 0.84;
  }
  return add(out, clunk(random, 330, { tau: 0.014, bright: 0.7 }), at, 1.1);
}

const dull = true;

export default [
  ...takes("burrow", 4, scrabble, { dull }), ...takes("hand", 2, hand, { dull }),
  ...takes("rise_coyote", 1, wake, { dull }), ...takes("rear_coyote", 2, rear, { dull }), ...takes("pounce_coyote", 2, pounce, { dull }),
  ...takes("rise_rooster", 1, random => burst(random, () => crow(random, 0.66), 0.03, 1.5), { dull }), ...takes("rear_rooster", 2, cluck, { dull }), ...takes("pounce_rooster", 2, gawk, { dull }),
  ...takes("bite", 2, bite, { dull }), ...takes("how_bite", 1, burp, { dull }), ...takes("how_undead", 1, heap, { dull }), ...takes("lid", 1, lid, { dull }),
];
