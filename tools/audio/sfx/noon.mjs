// Sudden death comes at high noon. The clock on the town hall counts down to it, tick, tock, tick, and strikes once. Every
// lost sword flies home, the ropes close in, and from then on one cut is the end.
//
// The bell is an E with a B on it, which fits every chord of all three songs, because the band comes back in under it.
import { add, blank, drive, fall, filter, Filter, level, make, mix, pair, place, ring, rise, samples, scale, shape, sum, turning } from "../dsp.mjs";
import { crack, outdoors, slap, takes, thump } from "../parts.mjs";

// --- The clock ---

/** An iron tooth lets go of a wheel as tall as a door, the next one catches it, and the whole tower feels it. */
function tock(random, i) {
  const out = blank(0.3), up = [1, 0.86][i], caught = 0.031;
  add(out, ring(0.06, [[2320 * up, 0.007, 1], [3710 * up, 0.005, 0.8, 1], [5900 * up, 0.003, 0.5, 2]]), 0, 0.3);
  add(out, crack(random, { low: 2200, high: 8000, tau: 0.0012, click: 0.2 }), 0, 0.5);
  add(out, crack(random, { low: 900, high: 6000, tau: 0.002, click: 0.8 }), caught, 1);
  add(out, ring(0.2, [[655 * up, 0.024, 1], [1190 * up, 0.017, 0.8, 1], [1870 * up, 0.012, 0.7, 2], [3050 * up, 0.007, 0.5, 3]]), caught, 0.5);
  // The beams it hangs on.
  add(out, ring(0.26, [[196 * up, 0.05, 1], [318 * up, 0.036, 0.9, 1], [447 * up, 0.026, 0.7, 2]]), caught, 0.5);
  add(out, thump(0.16, { floor: 88 * up, drop: 170, sag: 40, hold: 0.004, tau: 0.03, push: 3 }), caught, 0.55);
  return outdoors([out], random, { gain: 0.05, seconds: 0.6, near: 0.13, slaps: 4, wash: 0.15 })[0];
}

// --- The bell ---

const E = 164.81; // Hertz. The E below middle C.
const LONG = 2.9;

/** A ton of bronze, and somebody has put his back into it. Its notes come in pairs that slowly drift past each other. Stereo. */
function toll(random) {
  const out = pair(LONG);
  // Times the E, how long it rings, how loud it is and how many times a second its pair drifts.
  const notes = [
    [0.5, 1.4, 0.45, 0.5], [1, 1.1, 0.8, 0.7], [1.5, 0.95, 0.6, 1.1], [2, 1, 1, 1.3], [3, 0.85, 0.95, 1.9], [4, 0.7, 0.9, 2.6],
    [6, 0.45, 0.7, 3.7], [8, 0.3, 0.5, 5.1],
    // What makes it metal: these fit nothing, and they're gone first.
    [5.18, 0.2, 0.7, 4.3], [7.31, 0.15, 0.7, 6.1], [10.4, 0.11, 0.7, 8.3], [14.2, 0.075, 0.65, 11], [19.7, 0.05, 0.6, 13], [27.3, 0.03, 0.5, 17],
  ];
  for (const side of [-1, 1]) {
    const bronze = ring(LONG, notes.flatMap(([times, tau, gain, drift], k) => [
      [E * times + side * 0.17 * drift, tau, gain, k], [E * times + drift + side * 0.11 * drift, 0.9 * tau, 0.75 * gain, 2.4 * k + side],
    ]));
    place(out, bronze, 0, 0.3, 0.7 * side);
  }
  // The clapper.
  place(out, crack(random, { low: 900, high: 7000, tau: 0.004, click: 0.9 }), 0, 1.5);
  place(out, thump(0.34, { floor: 74, drop: 260, sag: 55, hold: 0.012, tau: 0.06, push: 4, lean: 0.5 }), 0, 0.75);
  return outdoors(out, random, { gain: 0.045, seconds: 1.5, near: 0.19, slaps: 5, wash: 0.4 })
    .map(side => shape(side.subarray(0, samples(LONG)), t => rise(LONG - t, 1)));
}

// --- The swords ---

const HOME = 0.55; // Seconds, about what one takes from the far side of the map.

/** All of them at once, out of the rock and home: they spin faster and faster and stop short at the hand. Stereo. */
function home(random, i) {
  const out = pair(HOME + 0.05), key = [1, 0.75][i];
  const near = t => level(-18 * (1 - t / HOME)) * rise(t, 0.006) * rise(HOME + 0.02 - t, 0.022);
  for (const side of [-1, 1]) {
    // A chord of thin glass and steel that slides up into its place.
    const chord = [[659, 0.8], [988, 0.9], [1319, 1], [1976, 1], [2637, 0.9], [3951, 0.7], [5274, 0.5]].map(([hz, gain], k) => {
      const one = turning(k), two = turning(2 * k + side), from = 0.78 + 0.03 * k;
      return make(HOME + 0.04, t => {
        const now = hz * key * mix(from, 1, rise(t, 0.86 * HOME));
        return gain * (Math.sin(one(now)) + 0.6 * Math.sin(two(now + 5 + 3 * side)));
      });
    });
    const spin = turning(side > 0 ? 1.6 : 0), air = new Filter(), thin = new Filter();
    const blade = make(HOME + 0.04, t => 0.5 + 0.5 * Math.sin(spin(mix(9, 31, (t / HOME) ** 1.5))));
    const wind = make(HOME + 0.04, t => {
      const hiss = random.noise();
      return 2.2 * air.step(hiss, mix(650, 5200, (t / HOME) ** 2), 1.5).band + 0.7 * thin.step(hiss, 8200, 1.2).band * (t / HOME) ** 3;
    });
    const turns = sum(scale(sum(...chord), 0.24), scale(wind, 0.5)).map((x, n) => x * (0.3 + 0.7 * blade[n]));
    place(out, shape(turns, near), 0, 0.8, 0.75 * side);
  }
  return out;
}

// --- The ropes ---

/**
 * Somebody runs into three ropes as thick as an arm and is sent straight back. The rope goes on swinging: six times a
 * second, and that's how the picture draws it too (see Twang in game/view/overlay.gd).
 */
function rope(random, i) {
  const long = 0.75, out = blank(long), note = [82.4, 92.5, 73.4][i], swings = t => Math.cos(38 * t) * fall(t, 0.2);
  // Hemp under strain, and then it isn't any more.
  const slip = blank(0.07);
  for (let at = 0; at < 0.06; at += random.between(0.8, 1.2) / mix(330, 170, at / 0.06)) add(slip, make(0.003, t => random.noise() * fall(t, 0.0007)), at, 1 - at / 0.08);
  add(out, filter(filter(slip, "band", 900, 1.2), "high", 300), 0, 1.6);
  add(out, slap(random, { low: 260, high: 2600, tau: 0.012 }), 0, 0.75);
  add(out, thump(0.16, { floor: 84, drop: 130, sag: 30, hold: 0.004, tau: 0.035, push: 3 }), 0, 0.5);
  // The tighter it is, the higher it hums, and at both ends of a swing it's tight.
  const strands = Array.from({ length: 9 }, (_, k) => [k + 1, turning(k * 1.7), Math.abs(Math.sin(Math.PI * (k + 1) * 0.29)) / (k + 1) ** 0.55, 0.23 / (1 + 0.16 * k)]);
  const hum = make(long, t => {
    const tight = 1 + 0.16 * Math.abs(swings(t)) + 0.35 * fall(t, 0.018);
    let x = 0;
    for (const [times, turn, gain, tau] of strands) x += gain * Math.sin(turn(note * times * (1 + 0.0011 * times * times) * tight)) * fall(t, tau);
    return x * rise(t, 0.002);
  });
  // Every time it swings out it opens up, a little less far than before: "bwowowow".
  const open = t => 0.5 - 0.5 * fall(t, 0.3) + fall(t, 0.3) * (0.5 + 0.5 * Math.cos(38 * t));
  const sung = filter(drive(scale(hum, 0.8), 4, 0.4), "low", t => mix(170, 1900, open(t) * fall(t, 0.5)), 2.2);
  add(out, shape(sung, t => 0.35 + 0.65 * open(t)), 0, 0.85);
  // The hooks in the corner posts have the last word.
  for (const [at, gain] of [[0.012, 1], [0.089, 0.5], [0.171, 0.28]]) add(out, ring(0.09, [[1730, 0.014, 1], [2590, 0.01, 0.8, 1], [4270, 0.006, 0.6, 2]].map(([hz, ...rest]) => [hz * (1 + 0.04 * i), ...rest])), at, 0.16 * gain);
  return shape(out, t => rise(long - t, 0.2));
}

const dull = true;

export default [
  ...["high", "low"].map((name, i) => ({ name: `tock_${name}_1`, make: random => [tock(random, i)], dull })),
  { name: "toll_1", make: toll, dull },
  ...[0, 1].map(i => ({ name: `home_${i + 1}`, make: random => home(random, i) })),
  ...takes("rope", 3, rope, { dull }),
];
