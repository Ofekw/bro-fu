// How a round starts and ends. Wooden blocks close in on "go", the way they do before a kabuki play or a
// sumo bout, and one great drum answers them, together with the band's trumpets.
import { RATE, TAU, add, blank, clamp, drive, fall, Filter, make, mix, ring, rise, shape, sum, swing, turning } from "../dsp.mjs";
import { crack, outdoors, slap, takes } from "../parts.mjs";
import { along, throat } from "../voices.mjs";

// --- Getting started ---

/** Two blocks of hard wood clapped together. Dry, and heard from the back row. */
function clack(random) {
  const out = blank(0.13);
  for (const [at, part] of [[0, 1], [0.0009, 1.055]]) {
    add(out, ring(0.12, [[1180 * part, 0.02, 1], [2950 * part, 0.009, 0.8, 1], [5100 * part, 0.004, 0.5, 2], [640 * part, 0.007, 0.4, 3]]), at, 0.6);
  }
  return add(out, make(0.005, t => random.noise() * fall(t, 0.0007)), 0, 0.9);
}

/** One clack, with the far wall answering. */
const knock = random => outdoors([clack(random)], random, { gain: 0.3, seconds: 0.3, near: 0.06, slaps: 3, wash: 0.1 })[0];

const GO = 0.6; // How long before "go" the blocks start.

/** Clack. Clack. Clack, clack, clackclack. Each gap is shorter than the last, so you can feel "go" coming. */
function count(random, roll) {
  const out = blank(GO + 0.02);
  let at = 0;
  for (let k = 0, gap = 0.208; k < 5; k++, at += gap, gap *= 0.72) add(out, clack(random), at, mix(0.45, 1, k / 4));
  if (!roll) return out;
  // The one that could settle it gets a drum roll underneath.
  for (let when = 0, k = 0; when < GO - 0.01; k++, when += 1 / mix(19, 31, when / GO)) {
    const stick = ring(0.1, [[168, 0.03, 1], [168 * 1.59, 0.02, 0.8, 1], [168 * 2.3, 0.014, 0.6, 2], [168 * 2.92, 0.01, 0.5, 3]]);
    add(stick, slap(random, { low: 400, high: 3800, tau: 0.005 }), 0, 0.5);
    add(out, stick, when * random.between(0.99, 1.01), (k % 2 ? 0.8 : 1) * mix(0.08, 0.75, (when / GO) ** 1.6));
  }
  return drive(out, 1.4);
}

/** A drum as wide as a cart, tuned to the song's low E. Everything above 400 Hz belongs to the trumpets, so all you hear of the stick is a knock. */
function drum(random) {
  const long = 0.7, low = 82.4, skin = turning(), out = blank(long);
  const boom = make(long, t => Math.sin(skin(low + 45 * fall(t, 0.03))) * rise(t, 0.0015) * fall(t, 0.2));
  const rest = ring(0.4, [1.5, 1.99, 2.44, 2.89].map((times, k) => [low * times, 0.09 / (1 + 0.15 * k), 1.2, k]));
  add(out, drive(sum(boom, rest), 1.4, 0.15), 0, 0.8);
  add(out, slap(random, { low: 180, high: 1300, tau: 0.009 }), 0, 1.2);
  return shape(outdoors([out], random, { gain: 0.12, seconds: 0.6, near: 0.07 })[0], t => rise(long - t, 0.25));
}

// --- How it ended ---

/** Nobody's left to cheer, so somebody lets go of a balloon. It does two laps of the room and flops. Stereo. */
function balloon(random) {
  const long = 0.86, flap = turning(), out = blank(1);
  const neck = along([[0, 290], [0.05, 640], [0.18, 890], [0.33, 620], [0.45, 910], [0.6, 560], [0.75, 400], [long, 180]]);
  const slack = along([[0, 40], [0.5, 31], [long, 16]]), lips = make(long, t => 0.5 + 0.5 * Math.sin(flap(slack(t))));
  const open = t => lips[clamp(Math.floor(t * RATE), 0, lips.length - 1)];
  add(out, throat(random, long, t => neck(t) * (0.93 + 0.14 * open(t)), [[880, 1.1, 1], [2250, 1.5, 0.9], [4100, 2, 0.5]], {
    gain: t => (0.22 + 0.78 * open(t) ** 1.4) * rise(t, 0.008) * rise(long - t, 0.12), width: 0.065, jitter: 0.03, breath: 0.6,
  }));
  add(out, slap(random, { low: 260, high: 1900, tau: 0.011 }), long + 0.035, 0.32);
  return swing(drive(out, 1.8, 0.2), t => 0.8 * Math.sin(TAU * 1.9 * Math.min(t, long)));
}

/** Two hands meet, hard, with air caught between them. Somebody's side just did something very good. */
function five(random, i) {
  const out = blank(0.2), air = new Filter(), arm = 0.075;
  add(out, make(arm, t => air.step(random.noise(), 600 + 1900 * t / arm, 1.3).band * (t / arm) ** 2 * rise(arm - t, 0.004)), 0, 0.55);
  for (const [late, gain] of [[0, 1], [0.0017, 0.55], [0.0038, 0.35]]) add(out, crack(random, { low: 800, high: 7500, tau: 0.0024, click: 0.25 }), arm + late, gain);
  add(out, ring(0.08, [[930 + 45 * i, 0.008, 1], [1490 + 30 * i, 0.005, 0.7, 1], [610, 0.009, 0.6, 2]]), arm, 0.85);
  return outdoors([out], random, { gain: 0.35, seconds: 0.4, near: 0.05, slaps: 4, wash: 0.15 })[0];
}

const dull = true;
const one = (name, make) => ({ name: `${name}_1`, make: random => { const sound = make(random); return Array.isArray(sound) ? sound : [sound]; }, dull });

export default [
  ...takes("clack", 2, knock, { dull }), one("count", random => count(random, false)), one("count_last", random => count(random, true)), one("go", drum),
  one("win_none", balloon), ...takes("five", 2, five),
];