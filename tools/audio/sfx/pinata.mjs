// With Piñata on, the prize hangs from a rope and has to be hit three times. Each hit is a stick across a
// hollow paper belly full of sweets, and tears a paper band off it. The last one rips it open and the sweets go
// everywhere. What was inside flies up, and at the top its parachute snaps open. Whoever wants it can have it from
// then on, and the party horn says so.
import { TAU, add, blank, clamp, convolve, fall, Filter, make, mix, ring, rise, samples, saw, turning } from "../dsp.mjs";
import { clunk, crack, slap, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";

/** A stick across a hollow paper belly. Thin walls and a lot of air: it booms, sags and is over. */
function belly(random, up = 1) {
  const out = blank(0.3), turn = turning();
  add(out, make(0.22, t => Math.sin(turn(up * (205 + 150 * fall(t, 0.014)))) * rise(t, 0.001) * fall(t, 0.04)), 0, 1.2);
  add(out, ring(0.2, [[up * 428, 0.024, 0.8], [up * 655, 0.017, 0.6, 1], [up * 1010, 0.01, 0.5, 2]]));
  add(out, clunk(random, 1250 * up, { tau: 0.004, bright: 0.8 }), 0, 0.7);
  return add(out, slap(random, { low: 300, high: 3800, tau: 0.009 }), 0, 0.9);
}

/** Paper tearing: its fibres let go one after another, faster and higher as the tear runs. */
function tear(random, seconds, { from = 170, to = 950, low = 1300, high = 4200 } = {}) {
  const out = blank(seconds + 0.02), sheet = new Filter();
  for (let at = 0; at < seconds; at += random.wait(1 / mix(from, to, at / seconds))) {
    add(out, make(0.005, t => random.noise() * fall(t, 0.0009)), at, random.between(0.3, 1));
  }
  return out.map((x, i) => sheet.step(x, mix(low, high, clamp(i / samples(seconds), 0, 1)), 0.9).band * 2);
}

/** One boiled sweet landing on something. */
function sweet(random) {
  const hz = random.octaves(1300, 3400);
  const out = ring(0.05, [[hz, 0.0042, 1, random() * TAU], [hz * 1.71, 0.0028, 0.7, random() * TAU], [hz * 0.46, 0.006, 0.6, random() * TAU]]);
  return add(out, make(0.002, t => random.noise() * fall(t, 0.0004)), 0, 0.6);
}

/** The belly booms, a band tears off it, and everything inside jumps and lands again as it swings. */
function whack(random) {
  const out = blank(0.6), inside = blank(0.5);
  for (const [from, over, count, loud] of [[0.02, 0.08, 13, 1], [0.19, 0.15, 17, 0.7]]) {
    for (let k = 0; k < count; k++) add(inside, sweet(random), from + over * random(), loud * random.between(0.4, 1));
  }
  add(out, belly(random));
  add(out, tear(random, 0.085), 0.025, 0.8);
  add(out, crack(random, { low: 1800, high: 7000, tau: 0.0016, click: 0.4 }), 0.112, 0.7);
  add(out, convolve(inside, ring(0.06, [[470, 0.007, 0.5], [890, 0.005, 0.5, 1]])), 0, 0.05);
  return add(out, inside, 0, 0.5);
}

/** A party horn: a strip of metal buzzing in a paper tube, which unrolls and curls up again. */
function blower(random, seconds = 0.44) {
  const reed = saw(random()), nose = new Filter(), mouth = new Filter(), paper = new Filter(), flap = shake(random, 55);
  const out = make(seconds, t => {
    const left = seconds - t, hz = 493.88 * 2 ** ((5 * rise(t, 0.15) - 5 * (1 - rise(left, 0.09))) / 12) * (1 + 0.012 * flap());
    const x = Math.tanh(3 * reed(hz));
    return (nose.step(x, 1500, 2.2).band * 1.3 + mouth.step(x, 2950, 2.6).band + 0.2 * x) * rise(t, 0.016) * rise(left, 0.05)
      + paper.step(random.noise(), 3900, 0.8).band * 0.5 * rise(t, 0.02) * (fall(t, 0.09) + 0.7 * fall(left, 0.05));
  });
  return add(out, slap(random, { low: 900, high: 5200, tau: 0.004 }), seconds - 0.02, 0.4);
}

/** It comes apart, and the sweets rain down and bounce. */
function burst(random) {
  const out = blank(1.3);
  add(out, thump(0.24, { floor: 86, drop: 220, sag: 40, hold: 0.008, tau: 0.04 }), 0, 0.8);
  add(out, belly(random, 1.26));
  add(out, crack(random, { low: 900, high: 6500, tau: 0.004, click: 0.6 }), 0, 1.8);
  add(out, tear(random, 0.34, { from: 2000, to: 900, low: 3200, high: 1300 }), 0.004, 2.6);
  for (let k = 0; k < 46; k++) {
    let at = 0.07 + 0.72 * random() ** 1.25, gap = random.between(0.045, 0.1), loud = random.between(0.45, 1) * mix(1, 0.6, at);
    for (const one = sweet(random); at < 1.2 && loud > 0.1; at += gap, gap *= 0.62, loud *= 0.5) add(out, one, at, loud * 1.2);
  }
  return out;
}

/** Up at the top the cloth goes taut, flaps a few times and holds. Come and get it! */
function chute(random) {
  const out = blank(0.6);
  add(out, thump(0.16, { floor: 105, drop: 150, sag: 30, hold: 0.004, tau: 0.035 }), 0, 0.5);
  add(out, slap(random, { low: 240, high: 2400, tau: 0.022 }), 0, 1.1);
  for (let k = 0; k < 4; k++) add(out, slap(random, { low: 420, high: 3000, tau: 0.007 }), 0.06 + 0.034 * k, 0.5 * 0.7 ** k);
  return add(out, blower(random), 0.02);
}

const dull = true;

export default [...takes("whack", 2, whack, { dull }), ...takes("whack_burst", 1, burst, { dull }), ...takes("whack_chute", 1, chute, { dull })];
