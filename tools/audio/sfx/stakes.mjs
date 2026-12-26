// What keeps everyone watching to the end. Whoever is out backs one of the others with a few chips. The last seconds of a
// map can pay double, on the drum that opened it. If it's level after that, somebody blows up a balloon until a point
// bursts it.
import { Filter, TAU, add, blank, drive, fall, filter, make, mix, ring, rise, scale, shape, sum, turning } from "../dsp.mjs";
import { slap, takes } from "../parts.mjs";
import { shake } from "../voices.mjs";

// --- Bets ---

/** A clay chip lands on another one. */
function chip(random, size = 1, long = 1, hard = 0.8) {
  const hz = 2350 / size * random.between(0.97, 1.03);
  const out = ring(0.16, [[hz, 0.013 * long, 1], [hz * 1.52, 0.009 * long, 0.8, 1], [hz * 2.27, 0.006 * long, 0.6, 2], [hz * 0.43, 0.006, 0.7, 3]]);
  return add(out, make(0.004, t => random.noise() * fall(t, 0.0007)), 0, hard);
}

/** One chip after another goes down on the felt, slowly enough to count them. */
function bet(random, count) {
  const gap = 0.09, out = blank(0.16 + gap * count);
  for (let k = 0; k < count; k++) add(out, chip(random, 1.06 - 0.06 * k, k === count - 1 ? 2.6 : 2, 1.2), gap * k, 1);
  return add(out, filter(make(0.05, t => random.noise() * rise(t, 0.002) * fall(t, 0.012)), "band", 320, 0.9), gap * (count - 1), 0.8);
}

/** Two stacks are riffled into each other and tapped square. */
function paid(random) {
  const out = blank(0.8), count = 20;
  let at = 0;
  for (let k = 0; k < count; k++) {
    add(out, chip(random, mix(1.2, 0.72, k / count), 0.8), at, mix(0.8, 1, k / count));
    at += 1 / mix(50, 74, k / count) * random.between(0.9, 1.1);
  }
  return add(out, chip(random, 1.3, 2.4), at + 0.02, 1);
}

// --- The last five seconds ---

/** One stroke on the great drum. It's driven until it growls, so that small speakers have something to play. */
function stroke(random, hz, tau) {
  const long = tau * 4, skin = turning();
  const body = make(long, t => Math.sin(skin(hz * (1 + 0.45 * fall(t, 0.03)))) * rise(t, 0.0015) * fall(t, tau));
  const rest = ring(long, [1.59, 2.14, 2.65, 2.92, 3.5, 4.06, 4.9].map((times, k) => [hz * 1.15 * times, tau * 0.7 / (1 + 0.15 * k), 0.8, k]));
  const out = drive(sum(scale(body, 0.7), rest), 5, 0.4);
  add(out, slap(random, { low: 300, high: 4600, tau: 0.013 }), 0, 1.7);
  return add(out, ring(0.06, [[1180, 0.012, 1], [2950, 0.006, 0.8, 1], [5100, 0.003, 0.5, 2]]), 0, 0.5);
}

const SECONDS = ["five", "four", "three", "two", "one"];

/** Points pay double, and so does the drum: 1, 2, 4, 8 and then 16 strokes a second, a tone higher each time. */
function double(random, gone) {
  const long = 1.12, strokes = 2 ** gone, hz = 88 * 2 ** (gone / 6), out = blank(long);
  for (let k = 0; k < strokes; k++) {
    add(out, stroke(random, k ? hz * 1.12 : hz, Math.min(0.13, 0.42 / strokes)), k / strokes, (k ? 0.85 : 1) * mix(0.92, 1.08, k / strokes));
  }
  return shape(out, t => rise(long - t, 0.05));
}

// --- Overtime ---

/** Somebody takes a deep breath. */
function breath(random) {
  const long = 0.5, nose = new Filter(), high = new Filter();
  return make(long, t => {
    const s = t / long, air = random.noise();
    return (nose.step(air, mix(700, 1500, s), 2).band + 0.5 * high.step(air, mix(2600, 4300, s), 1.5).band) * rise(t, 0.2) * rise(long - t, 0.03);
  });
}

/** Creak-eek. Two hands hold on to the balloon while the next puff goes in, and the rubber slips and sticks. */
function puff(random) {
  const long = 0.4, out = blank(long + 0.02), air = new Filter();
  for (const [at, span, from, to] of [[0, 0.17, 760, 1250], [0.2, 0.19, 980, 1750]]) {
    const turn = turning(), wobble = shake(random, 30), grip = turning();
    add(out, make(span, t => {
      const s = t / span, p = turn(mix(from, to, s) * (1 + 0.025 * wobble())), jerk = 0.5 + 0.5 * Math.sin(grip(mix(34, 78, s)));
      return (Math.sin(p) + 0.7 * Math.sin(2 * p + 0.5) + 0.5 * Math.sin(3 * p + 1) + 0.3 * Math.sin(4 * p + 2)) * jerk ** 0.7 * rise(t, 0.008) * rise(span - t, 0.015);
    }), at, 0.6);
  }
  return add(out, make(long, t => air.step(random.noise(), mix(500, 1300, t / long), 2).band * rise(t, 0.03) * rise(long - t, 0.06)), 0, 0.5);
}

/** Bang! The neck whizzes off with what's left of the air, "pyeww", and slaps against a rock. */
function burst(random) {
  const out = blank(0.5), turn = turning(), whizz = 0.24;
  const scrap = (hz, gain) => add(ring(0.05, [[hz, 0.007, gain], [hz * 1.9, 0.004, gain * 0.7, 1]]), slap(random, { low: hz * 0.8, high: hz * 4, tau: 0.004 }), 0, gain);
  // The skin lets go all at once, so it's nothing but edge.
  add(out, make(0.004, t => t < 0.0004 ? 1 : -0.85 * fall(t - 0.0004, 0.0009)), 0, 2.2);
  add(out, slap(random, { low: 900, high: 9000, tau: 0.007 }), 0, 1.8);
  add(out, ring(0.05, [[1350, 0.006, 1], [2280, 0.005, 1, 1], [3700, 0.003, 0.8, 2]]), 0, 0.7);
  add(out, make(whizz, t => {
    const p = turn(mix(2300, 620, (t / whizz) ** 0.7)), flaps = 0.5 + 0.5 * Math.sin(TAU * 62 * t);
    return (Math.sin(p) + 0.6 * Math.sin(2 * p) + 0.4 * Math.sin(3 * p)) * flaps * rise(t, 0.01) * rise(whizz - t, 0.03);
  }), 0.05, 0.42);
  return add(add(out, scrap(640, 1.2), 0.32, 0.9), scrap(980, 1), 0.325, 0.6);
}

const dull = true;
export default [
  ...["left", "middle", "right"].flatMap((side, k) => takes(`bet_${side}`, 1, random => bet(random, k + 1), { dull })),
  ...takes("paid", 1, paid, { dull }),
  ...SECONDS.flatMap((left, gone) => takes(`double_${left}`, 1, random => double(random, gone), { dull })),
  ...takes("overtime", 1, breath, { dull }),
  ...takes("overtime_puff", 3, puff, { dull }),
  ...takes("overtime_bang", 1, burst),
];
