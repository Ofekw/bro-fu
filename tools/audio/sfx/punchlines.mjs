// How somebody died, in half a second. A kill opens with the same blow and splatter every time, and then
// whatever did it gets the last word, a moment later and well underneath.
import { RATE, TAU, add, blank, drive, fall, Filter, filter, fold, make, mix, ring, rise, scale, shape, sum, turning } from "../dsp.mjs";
import { clunk, crack, lump, snaps, thump } from "../parts.mjs";
import { bell, coin, crackle, horn, hubcap, organ, pipe, saucer, throat, wings } from "../voices.mjs";

/** Stapled to the wall, twice. */
function temp(random) {
  const out = blank(0.32);
  for (const [at, hz] of [[0, 980], [0.115, 1060]]) {
    add(out, clunk(random, hz, { tau: 0.006, bright: 0.9 }), at, 0.6);
    add(out, lump(random, { low: 420, high: 5600, count: 10, tau: 0.018 }), at + 0.028, 0.6);
    add(out, clunk(random, 190, { tau: 0.014, bright: 0.4 }), at + 0.028, 0.8);
  }
  return out;
}

/** The hubcap runs down on the floor, the way they do when nobody picks them up. */
function spin(random) {
  const long = 0.6, rate = t => 9 + 34 * (t / long) ** 2;
  return fold(hubcap(random, long, rate, { root: 500, long: 0.03, gain: t => mix(1, 0.4, t / long) * rise(long - t, 0.05) }));
}

/** The horn, for the winner: ba-baaa. */
function hype(random) {
  const out = blank(0.6);
  add(out, horn(random, 0.09, [554.37]));
  return add(out, horn(random, 0.36, [739.99, 554.37], { sag: 3.5 }), 0.12, 0.8);
}

/** The last of the sparks. */
function comet(random) {
  const out = fold(crackle(random, 0.5, { rate: 260, thin: 0.9, low: 2200 }));
  return add(out, make(0.4, t => random.noise() * fall(t, 0.09) * rise(t, 0.004)), 0, 0.12);
}

/** The jingle sticks on its last note, and somebody pulls the plug. */
function skip() {
  const out = blank(0.5), slice = 0.045;
  const note = organ(0.1, [1318.51, 987.77]).slice(Math.round(0.01 * RATE), Math.round((0.01 + slice) * RATE));
  for (let k = 0; k < 5; k++) add(out, shape(note, t => rise(t, 0.0015) * rise(slice - t, 0.0015)), k * slice, 0.8);
  const turn = turning(), at = 5 * slice, down = 0.2;
  return add(out, make(down, t => {
    const p = turn(1318.51 * 0.06 ** (t / down));
    return (Math.sin(p) + 0.5 * Math.sin(2 * p) + 0.3 * Math.sin(3 * p)) * rise(t, 0.002) * rise(down - t, 0.05);
  }), at, 0.7);
}

/** The bee takes one turn round the body and leaves. */
function buzz(random) {
  const long = 0.6, round = t => Math.sin(TAU * 3.1 * t);
  return wings(random, long, t => 240 * (1 + 0.09 * round(t)) * (1 + 0.25 * (t / long) ** 3), {
    gain: t => (0.55 + 0.45 * round(t + 0.05)) * rise(t, 0.03) * rise(long - t, 0.25),
  });
}

/** Ka-ching. */
function cash(random) {
  const out = blank(0.7);
  add(out, clunk(random, 330, { tau: 0.012, bright: 0.6 }), 0, 0.9);
  add(out, clunk(random, 212, { tau: 0.02, bright: 0.6 }), 0.07, 1);
  add(out, bell(random, 0.6, 1975.53, { long: 0.26 }), 0.075, 0.9);
  for (let k = 0; k < 4; k++) add(out, coin(random, { size: random.between(0.9, 1.3), bounces: 2 }), 0.12 + 0.05 * k, 0.4);
  return out;
}

/** Beamed up. */
function orbit() {
  const long = 0.58, hz = t => 330 * 2 ** (1.9 * (t / long) ** 1.4);
  const beam = sum(saucer(long, hz, { shiver: 15, depth: 0.09 }), scale(saucer(long, t => hz(t) * 1.5, { shiver: 13, depth: 0.09, late: 2 }), 0.5));
  return shape(beam, t => rise(t, 0.03) * rise(long - t, 0.3));
}

/** Cuck-oo. */
function lag(random) {
  const out = blank(0.5);
  add(out, clunk(random, 610, { tau: 0.007, bright: 0.3 }), 0, 0.6);
  add(out, pipe(random, 0.12, 830.61), 0.02, 0.9);
  return add(out, pipe(random, 0.24, 659.26), 0.19, 1);
}

/** Spikes: steel sliding out of steel, and the point going home. */
function spikes(random) {
  const out = blank(0.5), draw = 0.07, edge = new Filter();
  add(out, make(draw, t => edge.step(random.noise(), 2200 + 5200 * t / draw, 3).band * 2 * (t / draw) ** 1.6 * rise(draw - t, 0.002)));
  add(out, crack(random, { low: 1500, high: 8000, tau: 0.002, click: 1 }), draw, 1);
  return add(out, ring(0.4, [
    [1490, 0.05, 0.7, 1], [2210, 0.07, 1, 2], [3370, 0.06, 0.8, 3], [4730, 0.045, 0.6, 4], [6210, 0.03, 0.4, 5], [8050, 0.02, 0.3],
  ]), draw, 0.5);
}

/** The canyon walls close up: a slow crunch with rock grinding on rock. */
function walls(random) {
  const out = blank(0.6), long = 0.42, low = new Filter();
  add(out, thump(0.3, { floor: 62, drop: 150, sag: 26, hold: 0.03, tau: 0.045, push: 3 }), 0, 0.3);
  add(out, make(long, t => low.step(random.noise(), 1050 - 1100 * t, 1.2).band * (0.55 + 0.45 * Math.sin(TAU * (34 - 30 * t) * t)) * rise(t, 0.02) * rise(long - t, 0.2)), 0, 2.2);
  return drive(add(out, snaps(random, { count: 30, spread: 0.36, low: 520, high: 3000, dry: 0.004 }), 0, 1.3), 1.5, 0.15);
}

/** Flattened, and folded into pleats. Every breath they take now is an accordion's. */
function rock(random) {
  const out = blank(0.62);
  // Squashed on the first chord, springing back on the second.
  for (const [at, long, chord, sag] of [[0, 0.17, [415.3, 554.37, 659.26], 0], [0.19, 0.4, [329.63, 440, 554.37], 2.2]]) {
    for (const [n, hz] of chord.entries()) for (const beat of [-1, 1]) {
      const bend = t => 2 ** (-sag * rise(t - 0.12, long - 0.12) / 12);
      add(out, throat(random, long, t => (hz + 3.2 * beat) * bend(t), [[520, 1.4, 1], [1350, 2, 1.2], [2700, 2.2, 1]], {
        gain: t => rise(t, 0.012) * (0.55 + 0.45 * fall(t, 0.09)) * rise(long - t, sag ? 0.16 : 0.03), width: 0.05, jitter: 0.002, breath: 0.5,
      }), at + 0.002 * n, 0.4);
    }
  }
  return out;
}

/** Dynamite. What's left of them is black from head to foot, and coughs. */
function blast(random) {
  const out = blank(0.62);
  for (const [at, long, high, loud] of [[0, 0.17, 1, 1], [0.24, 0.24, 0.9, 0.8]]) {
    const burst = make(0.05, t => random.noise() * rise(t, 0.001) * fall(t, 0.012));
    const voice = throat(random, long, t => 215 * high * (1.25 - 0.5 * t / long), [[780 * high, 4, 1], [1450 * high, 5, 0.8], [2700 * high, 5, 0.5]], {
      gain: t => rise(t, 0.012) * fall(Math.max(0, t - 0.04), 0.055), width: 0.22, jitter: 0.12, breath: 1.6,
    });
    add(out, filter(burst, "band", 1700 * high, 0.6), at, 2.2 * loud);
    add(out, voice, at + 0.008, 3 * loud);
  }
  return drive(out, 1.5);
}

/** "Doioioioing." A lump of gold meets a hollow head, which twangs like a jaw harp until it has had enough. */
function gold(random) {
  const long = 0.9, out = blank(long), skull = turning(), mouth = t => 0.5 + 0.5 * Math.cos(TAU * 8 * t);
  add(out, drive(make(0.12, t => Math.sin(skull(330 * (1 + 0.5 * fall(t, 0.01)))) * rise(t, 0.0007) * fall(t, 0.022)), 1.8, 0.25), 0, 0.6);
  add(out, crack(random, { low: 900, high: 6000, tau: 0.003, click: 0.8 }), 0, 0.35);
  return add(out, drive(throat(random, long, t => 220 * (1 + 0.06 * fall(t, 0.03)), [
    [t => mix(560, 330, mouth(t)), 4, 0.2], [t => 900 * 3.5 ** mouth(t), 8, 3], [t => mix(2800, 3300, mouth(t)), 7, 1.2],
  ], { gain: t => rise(t, 0.002) * fall(Math.max(0, t - 0.5), 0.12) * rise(long - t, 0.15), width: 0.03, jitter: 0.001, breath: 0.03 }), 2.4, 0.1), 0.004);
}

const clip = (name, build, options = {}) => ({ name: `how_${name}_1`, make: random => [build(random)], ...options });

export default [
  clip("temp", temp), clip("spin", spin, { dull: true }), clip("hype", hype, { dull: true }), clip("comet", comet), clip("skip", skip, { dull: true }),
  clip("buzz", buzz, { dull: true }), clip("cash", cash), clip("orbit", orbit, { dull: true }), clip("lag", lag, { dull: true }),
  clip("spikes", spikes), clip("walls", walls, { dull: true }), clip("rock", rock, { dull: true }),
  clip("blast", blast, { dull: true }), clip("gold", gold, { dull: true }),
];
