// A fighter comes apart. This is the sound the game is built around: one hit ends a life, so it plays
// more than any other that matters. It has to land in the chest, burst, and never repeat exactly.
//
// The blow and the burst are separate clips. The game plays one of each, so 6 and 6 of them make 36
// kills, and it can send the burst to one side while the bass stays in the middle.
import { RATE, add, blank, bubble, drive, fall, filter, mix, place, ring, rise, shape, tape, tilt } from "../dsp.mjs";
import { clunk, crack, gurgle, mush, slap, snaps, splat, spray, squelch, takes, thump } from "../parts.mjs";

const BLOW = { floor: 53, drop: 153, sag: 24, hold: 0.035, tau: 0.058, push: 2.1, knock: 0.037, ribs: [196, 297, 440, 641] };
const BLOWS = [
  {},
  { floor: 47, drop: 190, sag: 40, tau: 0.066, knock: 0.052, ribs: [158, 238, 372, 590] },
  { floor: 58, drop: 135, sag: 30, tau: 0.052, push: 2.6, knock: 0.028, ribs: [262, 383, 560, 905] },
  { floor: 50, drop: 215, sag: 52, hold: 0.028, tau: 0.062, push: 2.4, knock: 0.04, ribs: [185, 332, 518, 760] },
  { floor: 65, drop: 105, sag: 16, hold: 0.022, tau: 0.044, push: 3, knock: 0.021, ribs: [312, 471, 742, 1180] }, // A fist on a door
  { floor: 44, drop: 250, sag: 66, hold: 0.03, tau: 0.07, push: 2.2, knock: 0.034, ribs: [214, 325, 486, 688], again: 0.052 }, // One rib after the other
];

function blow(random, take) {
  const { knock, ribs, again, ...weight } = { ...BLOW, ...take };
  const out = add(blank(0.36), thump(0.36, { ...weight, lean: 0.4 }));
  // Ribs: the part of the blow a laptop can play.
  const bones = drive(shape(ring(0.3, ribs.map((hz, i) => [hz, knock * [1, 0.65, 0.37, 0.21][i], [0.55, 0.42, 0.34, 0.25][i]])), t => rise(t, 0.0008)), 1.8, 0.3);
  for (const [at, size] of again ? [[0, 1], [again, 0.7]] : [[0, 1]]) {
    add(out, bones, at, 0.89 * size);
    add(out, crack(random), at, 0.31 * size);
  }
  return [out];
}

// What bursts, layer by layer. Each take leans on a different one.
const BURST = {
  slap: { gain: 1.44, low: 268, high: 5500, tau: 0.039 },
  mush: { gain: 0.37, seconds: 0.7, from: 2320, to: 30, thin: 0.158, low: 1120, high: 4620, dull: 0.6, tau: 0.00135, bend: 0.38, few: 3.1 },
  flaps: { gain: 0.445, seconds: 0.3, bright: 1430, dull: 713, close: 0.027, gap: 0.0196, tau: 0.1, q: 1.12 },
  bones: { gain: 0.58, at: 0.002, count: 18, spread: 0.057, low: 343, high: 1540, dry: 0.0153 },
  drops: { gain: 0.645, seconds: 0.55, rate: 142, wet: 0.17, hiss: 1.36, large: 5.6 },
  gulp: { gain: 1.25, at: 0.03, seconds: 0.17, rate: 44, low: 380, high: 1050 },
  pull: { gain: 0.81, at: 0.095, seconds: 0.294, slip: 249, start: 1280, end: 488 },
};
const BURSTS = [
  {},
  { // Bones
    shine: 8, mush: { gain: 0.24, thin: 0.09 }, flaps: { gain: 0.3 },
    bones: { gain: 1.25, count: 26, spread: 0.11, low: 560, high: 3400, dry: 0.0052 },
    pull: { gain: 0.45, start: 900, end: 420 }, gulp: { gain: 0.6 },
  },
  { // A wet rip
    shine: 5, mush: { gain: 0.42 }, bones: { gain: 0.35 },
    pull: { gain: 1.25, at: 0.05, seconds: 0.33, slip: 150, start: 620, end: 1700 }, gulp: { gain: 0.8 },
  },
  { // Gurgling
    shine: 1.5, slap: { low: 220, high: 3800 }, mush: { gain: 0.26, high: 3200 },
    gulp: { gain: 2.4, at: 0.045, seconds: 0.36, rate: 30, low: 260, high: 900, slow: 0.35 },
    pull: { gain: 0.35, start: 1500, end: 700 }, drops: { rate: 190 },
  },
  { // Mostly liquid
    shine: 6.5, mush: { gain: 0.66, seconds: 0.45, from: 3400, to: 20, low: 850, high: 5400 }, flaps: { gain: 0.5, gap: 0.014 },
    pull: { gain: 0.3, at: 0.12 }, gulp: { gain: 0.8 }, drops: { gain: 0.6, rate: 230 },
  },
  { // Loose skin
    shine: 4, flaps: { gain: 0.95, gap: 0.03, bright: 1800, tau: 0.13 }, mush: { gain: 0.26 },
    pull: { gain: 0.6, start: 1050, end: 360, slip: 190 }, gulp: { gain: 0.7 },
    bones: { count: 11, spread: 0.12, low: 480, high: 2600, dry: 0.006 },
  },
];

/** `drag` is what happens to everything that comes after the hit. */
function burst(random, take, drag = sides => sides) {
  const part = Object.fromEntries(Object.entries(BURST).map(([name, base]) => [name, { ...base, ...take[name] }]));
  const hit = slap(random, part.slap), torn = [blank(1), blank(1)];
  // Two of these a few milliseconds apart, one each side, tear wider than one in the middle.
  for (const side of [-1, 1]) {
    const late = side > 0 ? 0.0035 : 0;
    place(torn, mush(random, part.mush), 0.002 + late, part.mush.gain, side * 0.7);
    place(torn, splat(random, part.flaps), 0.003 + late, part.flaps.gain, side * 0.6);
  }
  place(torn, snaps(random, part.bones), part.bones.at, part.bones.gain, random.between(-0.2, 0.2));
  place(torn, gurgle(random, part.gulp), part.gulp.at, part.gulp.gain, random.between(-0.4, 0.4));
  place(torn, squelch(random, part.pull), part.pull.at, part.pull.gain, random.between(-0.3, 0.3));
  spray(random, part.drops).forEach((side, i) => add(torn[i], side, 0, part.drops.gain));
  const out = place(drag(torn), hit, 0, part.slap.gain);
  return out.map(side => drive(tilt(filter(side, "high", 130), "highshelf", 3000, take.shine ?? 5), 2.15, 0.2));
}

// The cut that decides a round goes on in slow motion, and the one that decides the match does for longer: see SLOW, SLOW_FINAL and
// pace() in game/series.gd. If the sound got as slow as the picture, a small speaker couldn't play it any more.
const SLOW = 0.6, SLOW_FINAL = 0.9, SLOWEST = 0.35, PICKS_UP = 0.6;
const pace = long => t => mix(SLOWEST, 1, rise(t - PICKS_UP * long, (1 - PICKS_UP) * long));

/** The hit is as sharp as ever. Then it drags, flap by flap and drop by drop, until time picks up again. */
const slowly = (random, take, long) => burst(random, take, torn => torn.map(side => tape(side, pace(long), long + 0.75)));

/** The blow that goes with it goes down and down, like a drum as big as a house. */
function sink(random, take, long) {
  const out = blank(long + 0.3);
  const [struck] = blow(random, take);
  add(out, struck);
  const tone = thump(0.6, { floor: 74, drop: 60, sag: 40, hold: 0.09, tau: 0.13, push: 2.6, lean: 0.4 });
  const bones = drive(ring(0.5, [[212, 0.11, 0.6], [318, 0.09, 0.42], [477, 0.07, 0.3], [715, 0.05, 0.2]]), 1.8, 0.3);
  const down = t => 0.5 + 0.5 * fall(t, 0.12);
  add(out, tape(shape(tone, t => rise(t, 0.02)), down, long + 0.3), 0, 0.8);
  add(out, tape(shape(bones, t => rise(t, 0.01)), down, long + 0.3), 0, 0.5);
  return [out];
}

/** A piece of someone hits the ground hard. */
function chunk(random, i) {
  const out = blank(0.34);
  add(out, thump(0.2, { floor: 74 + i * 9, drop: 120, sag: 30, hold: 0.008, tau: 0.032, push: 1.8, lean: 0.4 }), 0, 0.5);
  add(out, slap(random, { low: 300, high: 4200, tau: 0.012 }), 0, 0.7);
  add(out, splat(random, { seconds: 0.16, bright: 2100 + i * 160, dull: 520, close: 0.03, gap: 0.013, tau: 0.042 }), 0.001, 1);
  add(out, squelch(random, { seconds: 0.09, slip: 260, start: 1100 - i * 90, end: 520 + i * 60 }), 0.03, 0.45);
  return [out];
}

/** One that only drops: a wet little smack, and what was still in it. */
function scrap(random, i) {
  const out = blank(0.16);
  add(out, slap(random, { low: 520 + 70 * i, high: 5600, tau: 0.005 }), 0, 0.55);
  add(out, splat(random, { seconds: 0.1, bright: 2500 + 260 * i, dull: 820, close: 0.018, gap: 0.009, tau: 0.026 }), 0.001, 1);
  for (const at of [0.03, 0.066]) add(out, bubble(random.between(1.7, 3.6), 0.25), at + random.between(-0.008, 0.008), 0.75);
  return [drive(out, 2.2, 0.15)];
}

/** A head knocks like a coconut, and then its jaw claps shut. */
function head(random, i) {
  const out = blank(0.24), hz = 420 * [1, 1.13, 0.9][i];
  const bone = (hz, long) => ring(0.16, [[1, 0.026, 1], [1.71, 0.019, 0.85, 1], [2.66, 0.012, 0.6, 2], [4.2, 0.006, 0.4, 3]]
    .map(([step, tau, ...rest]) => [hz * step, tau * long, ...rest]));
  add(out, thump(0.14, { floor: 88, drop: 130, sag: 24, hold: 0.006, tau: 0.026, push: 1.8, lean: 0.4 }), 0, 0.35);
  add(out, slap(random, { low: 380, high: 4600, tau: 0.007 }), 0, 0.35);
  add(out, splat(random, { seconds: 0.13, bright: 2300, dull: 560, close: 0.028, gap: 0.012, tau: 0.034 }), 0.006, 0.25);
  add(out, bone(hz, 1), 0, 1.2);
  add(out, bone(hz * 1.9, 0.6), 0.06, 1);
  add(out, clunk(random, 2600 + 300 * i, { tau: 0.006, bright: 0.7 }), 0.06, 0.6);
  return [out];
}

// Series.GATHERS, and Wreck.gather: how long all of him takes to get back to where it was, and how slowly it starts.
const GATHERS = 0.7, WHOLE = 0.92 * GATHERS, SLOWLY = 1.6, BITS = 8;

/**
 * Somebody's partner has just stepped next to what's left of them, and the first thing to come back is their heart: da-dum, two
 * soft knocks inside a chest, the second one a little higher and shorter. The chest is what's left of it on a small speaker.
 */
function heart(random, i) {
  const out = blank(0.3), size = [1, 0.95, 1.06][i];
  for (const [at, high, loud] of [[0, 1, 1], [0.15, 1.18, 0.8]]) {
    const hz = size * high;
    add(out, thump(0.13, { floor: 62 * hz, drop: 60, sag: 24, hold: 0.012, tau: 0.024 / high, push: 1.7, lean: 0.3 }), at, 0.35 * loud);
    add(out, ring(0.14, [[232 * hz, 0.03 / high, 0.6], [368 * hz, 0.026 / high, 0.9, 1], [551 * hz, 0.018 / high, 0.6, 2]]), at, loud);
    add(out, slap(random, { low: 220, high: 1800, tau: 0.006 }), at, 0.6 * loud);
  }
  return out;
}

/**
 * And back again, where people get up once more: the same burst, back to front. Everything that came out is sucked in, and each
 * bit of him smacks into its place, faster and faster and a little higher every time. With the last one he's whole.
 */
function mend(random, i) {
  const out = blank(GATHERS + 0.06);
  const [came] = burst(random, BURSTS[[2, 4, 3][i]]);
  add(out, shape(came.slice(0, WHOLE * RATE).reverse(), t => (0.2 + 0.8 * t / WHOLE) * rise(WHOLE - t, 0.012)), 0, 0.42);
  add(out, squelch(random, { seconds: 0.12, slip: 210, start: 380, end: 760 }), 0, 0.5);
  for (let bit = 1; bit <= BITS; bit++) {
    const at = WHOLE * (bit / BITS) ** (1 / SLOWLY), big = 0.35 + 0.4 * bit / BITS;
    add(out, slap(random, { low: 420 + 90 * bit, high: 5200, tau: 0.004 }), at, big);
    add(out, bubble(5.4 - 0.45 * bit, 0.5), at, 1.1 * big);
  }
  add(out, slap(random, { low: 300, high: 6400, tau: 0.013 }), WHOLE, 2);
  add(out, thump(0.06, { floor: 110, drop: 150, sag: 20, hold: 0.004, tau: 0.014, push: 1.8, lean: 0.4 }), WHOLE, 0.6);
  return drive(out, 1.2, 0.15);
}

export default [
  ...BLOWS.map((take, i) => ({ name: `ko_blow_${i + 1}`, make: random => blow(random, take), dull: true })),
  ...BURSTS.map((take, i) => ({ name: `ko_burst_${i + 1}`, make: random => burst(random, take) })),
  ...BURSTS.map((take, i) => ({ name: `ko_slow_${i + 1}`, make: random => slowly(random, take, SLOW) })),
  ...[1, 3].map((take, i) => ({ name: `ko_last_${i + 1}`, make: random => slowly(random, BURSTS[take], SLOW_FINAL) })),
  ...[0, 1, 3].map((take, i) => ({ name: `ko_sink_${i + 1}`, make: random => sink(random, BLOWS[take], SLOW), dull: true })),
  ...[0, 1, 2, 3, 4].map(i => ({ name: `ko_chunk_${i + 1}`, make: random => chunk(random, i), dull: true, light: true })),
  ...[0, 1, 2, 3, 4].map(i => ({ name: `ko_scrap_${i + 1}`, make: random => scrap(random, i), dull: true, light: true })),
  ...[0, 1, 2].map(i => ({ name: `ko_head_${i + 1}`, make: random => head(random, i), dull: true })),
  ...takes("heart", 3, heart, { dull: true }),
  ...takes("mend", 3, mend),
];
