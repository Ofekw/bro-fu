// Hold Throw, and your sword comes back by itself. A rope as thick as an arm takes the strain until the sword tears loose, it
// rolls like a drum that's tuned to its own voice, and then it's in the palm with the bang of a ball in a catcher's mitt.
import { add, blank, drive, fall, filter, Filter, make, mix, ring, rise, shape, turning } from "../dsp.mjs";
import { crack, slap, snaps, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";
import { deep, glass, gold, hot, steel } from "./swords.mjs";

const LOOSE = 0.15; // Seconds until it tears loose.
const STRAIN = 1.5, COMES = 1.4; // Longer than any of them takes to come.

/** It sticks and slips, faster the tighter it gets, and the arm that pulls at it begins to shake. */
function pull(random, i) {
  const rope = blank(STRAIN + 0.1), up = [1, 1.05][i], tight = t => mix(rise(t, LOOSE), rise(t, 0.7), 0.5);
  for (let at = 0.002; at < STRAIN - 0.02; at += random.between(0.92, 1.08) / mix(24, 43, tight(at))) {
    const now = up * mix(0.82, 1.18, tight(at));
    add(rope, ring(0.09, [[96, 0.024, 0.9], [193, 0.019, 1, 1], [331, 0.013, 0.9, 2], [548, 0.008, 0.7, 3], [905, 0.004, 0.45, 4]].map(([hz, ...rest]) => [hz * now * random.between(0.99, 1.01), ...rest])), at, random.between(0.75, 1.1));
  }
  const weight = turning(), arm = turning(), wind = new Filter(), wave = shake(random, 14);
  add(rope, drive(make(STRAIN, t => Math.sin(weight(41.2 * up))), 2.2, 0.4), 0, 0.5);
  // All the air between the hand and the sword goes the same way.
  add(rope, make(STRAIN, t => wind.step(random.noise(), mix(230, 640, tight(t)), 2).band * (0.8 + 0.2 * wave())), 0, 0.9);
  return filter(shape(rope, t => mix(0.25, 1, rise(t, LOOSE + 0.02)) * (1 - 0.34 * tight(t) * (0.5 + 0.5 * Math.sin(arm(mix(8, 12.5, tight(t)))))) * rise(STRAIN - t, 0.1)), "high", 45);
}

/** The rope snaps tight, which goes up instead of down like everything else that's this deep, and the rock spits the sword out. */
function tug(random, i) {
  const out = blank(0.36), up = [1, 1.09][i], rope = turning(), body = turning();
  const pulled = make(0.32, t => {
    const hz = up * mix(54, 104, rise(t, 0.1));
    return (Math.sin(rope(hz)) + 0.5 * Math.sin(body(2.98 * hz)) * fall(t, 0.06)) * rise(t, 0.005) * fall(Math.max(0, t - 0.06), 0.05) * rise(0.32 - t, 0.06);
  });
  add(out, drive(pulled, 3.4, 0.6), 0, 1);
  add(out, slap(random, { low: 170, high: 1500, tau: 0.018 }), 0, 1.5);
  add(out, ring(0.2, [[193, 0.05, 1], [331, 0.04, 0.9, 1], [548, 0.026, 0.8, 2], [905, 0.014, 0.6, 3]].map(([hz, ...rest]) => [hz * up, ...rest])), 0.001, 0.4);
  return add(out, snaps(random, { count: 9, spread: 0.07, low: 600, high: 2600, dry: 0.005 }), 0.014, 0.8);
}

/**
 * A roll on the blade, for as long as it's on its way. The game plays it higher step by step the nearer it gets, and with that
 * the roll gets faster too, so people know when to duck without having to look.
 */
const come = (blade, { rate = 15, low = 700, high = 2600, long = 0.35, wind = 0.7, tone = [], ...how } = {}) => random => {
  const out = blank(COMES + 0.3), stream = new Filter();
  let beat = 0;
  for (let at = 0, n = 0; at < COMES; at += random.between(0.97, 1.03) / rate, n++) {
    add(out, blade(random, 0.22, { long, ...how }), at, n % 2 ? 0.8 : 1);
    add(out, blade(random, 0.22, { up: 2, long, ...how }), at, n % 2 ? 0.45 : 0.6);
    add(out, ring(0.2, tone.map((hz, k) => [hz, 0.05, 1 / (k + 1), k])), at, n % 2 ? 0.8 : 1);
  }
  add(out, make(COMES, t => {
    beat = (t * rate) % 1;
    return stream.step(random.noise(), mix(high, low, beat), 1.2).band * mix(1, 0.35, beat);
  }), 0, wind);
  return shape(out, t => rise(t, 0.025) * rise(COMES - t, 0.08));
};

/** The leather bangs shut, all the air goes out of the pocket, the fingers follow, and whoever holds a blade stops it ringing. */
const palm = (blade, { long = 0.6, loud = 1.5 } = {}) => (random, i) => {
  const out = blank(0.46), up = [1, 1.07, 0.94][i], pocket = turning(), seam = turning(), puff = new Filter();
  add(out, crack(random, { low: 1100, high: 7200, tau: 0.003, click: 0.9 }), 0, 1.7);
  add(out, slap(random, { low: 380, high: 5200, tau: 0.0095 }), 0.0005, 2);
  add(out, drive(make(0.14, t => {
    const hz = up * mix(248, 470, fall(t, 0.011));
    return (Math.sin(pocket(hz)) + 0.5 * Math.sin(seam(2.31 * hz)) * fall(t, 0.01)) * rise(t, 0.0008) * fall(Math.max(0, t - 0.007), 0.02);
  }), 2.4, 0.3), 0, 0.9);
  add(out, shape(thump(0.24, { floor: 66 * up, drop: 230, sag: 48, hold: 0.012, tau: 0.045, push: 3.2, lean: 0.5 }), t => rise(0.24 - t, 0.06)), 0, 1.25);
  add(out, make(0.12, t => puff.step(random.noise(), mix(500, 1900, fall(t, 0.02)), 0.9).band * rise(t, 0.004) * fall(t, 0.028)), 0.004, 0.9);
  add(out, slap(random, { low: 520, high: 3400, tau: 0.006 }), 0.03, 0.75);
  const held = t => fall(t, 0.05) + 0.16 * fall(t, 0.2);
  add(out, shape(blade(random, 0.44, { long }), held), 0.001, 0.8 * loud);
  return add(out, shape(blade(random, 0.44, { up: 2, long }), held), 0.001, loud);
};

export default [
  ...takes("pull", 2, pull, { dull: true, light: true }), ...takes("tug", 2, tug, { dull: true, light: true }),
  ...takes("come_deep", 1, come(deep), { dull: true, light: true }), ...takes("come_glass", 1, come(glass, { rate: 13, wind: 0.5 })),
  ...takes("come_steel", 1, come(steel, { rate: 17, long: 0.3 })), ...takes("come_hot", 1, come(hot, { rate: 14, tone: [440, 880, 1318] })), ...takes("come_gold", 1, come(gold, { rate: 12, gap: 0.02 })),
  ...takes("palm_deep", 3, palm(deep, { long: 1.2 }), { light: true }), ...takes("palm_glass", 3, palm(glass), { light: true }),
  ...takes("palm_steel", 3, palm(steel), { light: true }), ...takes("palm_hot", 3, palm(hot), { light: true }), ...takes("palm_gold", 3, palm(gold, { long: 1.2 }), { light: true }),
];
