// The arena, and people getting about in it. Players set most of these off themselves, several times a
// second, so those are short and dry and stay under everything else. Only the things that can hurt
// somebody are built to be noticed.
import { RATE, TAU, add, blank, convolve, drive, fall, Filter, make, mix, pink, ring, rise, scale, turning } from "../dsp.mjs";
import { clunk, crack, lump, slap, snaps, takes, thump } from "../parts.mjs";
import { shake } from "../voices.mjs";

// --- Getting about ---

/** Air that somebody goes up through: a breath that only ever rises, `long` seconds from one note to the other. */
const lifts = (random, { from, to, long, q = 2.4 }) => {
  const cloth = new Filter();
  return make(long, t => cloth.step(random.noise(), from * (to / from) ** (t / long), q).band * (0.35 + 0.65 * t / long) * rise(t, 0.008) * rise(long - t, 0.022));
};

// How long the sole takes and how bright it is, and how low the breath starts, how high it gets and how long that takes.
const JUMPS = [[0.03, 1500, 430, 2700, 0.13], [0.038, 1900, 520, 3300, 0.145], [0.026, 1200, 360, 2200, 0.12], [0.045, 1700, 470, 2500, 0.155], [0.022, 2300, 400, 3000, 0.115]];

/** A sole scuffs off sandstone, and up they go. */
function jump(random, i) {
  const [scuff, bright, from, to, long] = JUMPS[i], sole = new Filter(), grit = shake(random, 420), out = blank(0.17);
  add(out, make(scuff, t => sole.step(random.noise(), bright, 1.1).band * (0.5 + 0.7 * Math.abs(grit())) * rise(t, 0.0015) * rise(scuff - t, 0.012)), 0, 1);
  return add(out, lifts(random, { from, to, long }), 0.004, 1.5);
}

/** Nothing to push off up there, so it's only the jacket, flapping twice as they go over. */
function flip(random, i) {
  const out = blank(0.17), flap = 0.075;
  for (const [at, pitch, gain] of [[0, 1, 1], [0.07, 1.25, 0.8]]) {
    const cloth = new Filter();
    add(out, make(flap, t => {
      const open = Math.sin(Math.PI * t / flap);
      return cloth.step(random.noise(), pitch * (700 + 1200 * open), 1.4).band * open ** 2 * (0.6 + 0.4 * Math.sin(TAU * (65 + 4 * i) * t));
    }), at, gain);
  }
  return out;
}

/** A palm smacks onto the rock, and the fingers get there one after the other. */
function cling(random, i) {
  const out = blank(0.16);
  add(out, slap(random, { low: 420, high: 4400, tau: 0.009 }));
  add(out, ring(0.08, [[196 + 9 * i, 0.012, 1], [402 + 20 * i, 0.008, 0.8]]), 0, 0.2);
  for (const k of [1, 2, 3]) add(out, slap(random, { low: 900, high: 5200, tau: 0.0035 }), 0.011 * k + random.between(-0.002, 0.002), 0.6 - 0.1 * k);
  return add(out, snaps(random, { count: 5, spread: 0.07, low: 1700, high: 4800, dry: 0.002 }), 0.03, 0.22);
}

/** And on its way down it rubs, catches and slips, and a few crumbs go ahead of it. This is one handful of many. */
function scrape(random, i) {
  const long = 0.32, skin = new Filter(), deep = new Filter(), catches = shake(random, 24 + 5 * i), air = pink(random);
  const out = make(long, t => {
    const x = 1.6 * air(), slips = catches();
    return (1.2 * skin.step(x, 620 * (1 + 0.15 * slips), 1.3).band + 0.7 * deep.step(x, 240, 1).band) * (0.3 + 0.7 * Math.abs(slips)) * Math.sin(Math.PI * t / long);
  });
  return add(out, snaps(random, { count: 4, spread: 0.22, low: 900, high: 2600, dry: 0.003 }), 0.03, 0.3);
}

/** Both boots shove off a wall, and up they go with all they've got. A bit of the wall comes down behind them and bounces, with a
 *  handful of crumbs. */
function kick(random, i) {
  const out = blank(0.5), other = 0.028 + 0.005 * i;
  for (const [at, gain] of [[0, 1], [other, 0.85]]) {
    add(out, slap(random, { low: 420, high: 6000, tau: 0.008 }), at, 1.2 * gain);
    add(out, clunk(random, (196 + 14 * i) * (at ? 1.19 : 1), { tau: 0.011, bright: 0.3 }), at, 0.6 * gain);
  }
  add(out, lifts(random, { from: 520, to: 4200, long: 0.2 }), other, 1.7);
  const hz = [420, 340, 510][i];
  for (let n = 0, at = 0.215, gap = 0.085; n < 4; n++, at += gap, gap *= 0.62) {
    add(out, clunk(random, hz * random.between(0.94, 1.1), { tau: 0.007, bright: 0.2 }), at, 0.8 * 0.6 ** n);
    add(out, crack(random, { low: 600, high: 3800, tau: 0.0024, click: 0.4 }), at, 1.1 * 0.6 ** n);
  }
  return add(out, snaps(random, { count: 16, spread: 0.27, low: 600, high: 2600, dry: 0.0028 }), 0.18, 0.5);
}

// How far the second foot is behind, how loud it is, and what the ground under them sounds like.
const LANDS = [[0.018, 0.65, 205], [0.031, 0.8, 226], [0.013, 0.85, 184], [0.044, 0.55, 214], [0.024, 1.1, 170]];

/** Two feet come down hard, one just behind the other. */
function land(random, i) {
  const out = blank(0.18), [behind, second, hz] = LANDS[i];
  for (const [at, gain] of [[0, 1], [behind, second]]) {
    add(out, slap(random, { low: 1.27 * hz, high: 12.7 * hz, tau: 0.012 }), at, gain);
    add(out, ring(0.08, [[hz, 0.012, 1], [hz / 2, 0.016, 0.7]]), at, 0.3 * gain);
  }
  return add(out, snaps(random, { count: 8, spread: 0.09, low: 1500, high: 4600, dry: 0.002 }), 0.008, 0.25);
}

/** A wet towel cracks, and somebody isn't there any more. */
function dash(random, i) {
  const out = blank(0.11), air = new Filter(), long = 0.1;
  add(out, crack(random, { low: 1400, high: 8500, tau: 0.0022, click: 0.2 }), 0, 0.75);
  add(out, slap(random, { low: 700, high: 4200, tau: 0.006 }), 0.012, 0.4);
  return add(out, make(long, t => air.step(random.noise(), 1500 * (1 + 0.04 * i), 1.1).band * rise(t, 0.012) * fall(t, 0.04) * rise(long - t, 0.04)), 0.004, 1.3);
}

const TEAR = 0.15;

/** What they tear through, on one note. */
function along(random, i) {
  const air = new Filter();
  return make(TEAR, t => air.step(random.noise(), 2300 * (1 + 0.04 * i), 3).band * Math.sin(Math.PI * t / TEAR));
}

/** Somebody's jacket, zipped from one note to another in one pull. The higher it gets, the faster the teeth go by. */
function zip(random, i, from, to) {
  const air = new Filter(), metal = new Filter(), top = Math.max(from, to), out = blank(TEAR + 0.04);
  let turn = 0, tooth = 0;
  return add(out, make(TEAR, t => {
    const hz = from * (to / from) ** (t / TEAR), noise = random.noise();
    turn += hz / 14 / RATE;
    if (turn >= 1) {
      turn -= 1;
      tooth = random.between(0.75, 1);
    }
    tooth *= fall(1 / RATE, 0.0009);
    const pitch = hz * (1 + 0.04 * i);
    return (air.step(noise, pitch, 5).band + 3 * metal.step(noise * tooth, 1.35 * pitch, 10).band) * (hz / top) ** 0.3 * rise(t, 0.008) * rise(TEAR - t, 0.004);
  }));
}

/** A press stud: a tiny tin cap that pops. */
function stud(random, hz) {
  return add(crack(random, { low: 1500, high: 9000, tau: 0.0012, click: 0.4 }), ring(0.04, [[hz, 0.007, 1], [hz * 2.32, 0.004, 0.7, 1], [hz * 3.9, 0.002, 0.4, 2]]), 0, 0.9);
}

/** Up to the chin, with four press studs snapped shut on the way. */
function up(random, i) {
  return [[800, 1], [1070, 0.9], [1430, 1], [1900, 1.1]].reduce((out, [hz, gain], k) => add(out, stud(random, hz), 0.04 * k, gain), scale(zip(random, i, 1200, 7000), 0.3));
}

/** All the way down, and two studs pop open. */
function down(random, i) {
  return add(add(scale(zip(random, i, 6000, 800), 0.45), stud(random, 1600), 0, 1.1), stud(random, 640), 0.075, 1.2);
}

/** The pad lets go like a ruler held over the edge of a desk, and the twang climbs for as long as it throws you. */
function launch(random, i) {
  const long = 0.42, out = blank(0.45), taps = blank(long), hum = turning(), hz = t => (95 + 6 * i) * 3.4 ** (t / 0.36);
  for (let at = 0, k = 0; at < long - 0.01; at += 1 / hz(at), k++) {
    add(taps, make(0.0015, t => random.noise() * fall(t, 0.0004)), at, (k % 2 ? 0.55 : 1) * fall(at, 0.3));
  }
  const board = convolve(taps, ring(0.08, [[265, 0.02, 1], [610, 0.014, 0.9], [1240, 0.009, 0.8], [2350, 0.006, 0.6], [3900, 0.003, 0.4]]));
  add(out, board, 0, 0.5);
  add(out, drive(make(long, t => Math.sin(hum(hz(t))) * fall(t, 0.3) * rise(long - t, 0.08)), 2.2, 0.3), 0, 0.4);
  add(out, thump(0.2, { floor: 82, drop: 150, sag: 20, hold: 0.006, tau: 0.03 }), 0, 0.35);
  return add(out, clunk(random, 300), 0, 0.8);
}

/** Saloon doors. They're still swinging after whoever came through has gone, and the hinges complain every time. */
function warp(random, i) {
  const out = blank(0.6), hinge = turning(), rust = shake(random, 90);
  let at = 0;
  for (const [k, [long, from, to]] of [[0.1, 1250, 2050], [0.12, 1900, 1150], [0.12, 1200, 1750], [0.13, 1600, 1050]].entries()) {
    const hz = t => (1 + 0.08 * i) * from * (to / from) ** (t / long) * (1 + 0.012 * rust());
    add(out, make(long, t => Math.tanh(3 * Math.sin(hinge(hz(t)))) * (0.75 + 0.25 * rust()) * rise(t, 0.008) * rise(long - t, 0.012)), at, 0.32 * 0.86 ** k);
    // Every other swing, the two of them knock together.
    if (k % 2) add(out, clunk(random, 300, { tau: 0.012, bright: 0.6 }), at, 0.8 * 0.8 ** k);
    at += long + 0.008;
  }
  return out;
}

/** "Clear!" One jolt, and there's a heartbeat again: beep, beep. */
function revive(random) {
  const out = blank(0.4), mains = turning(), sparks = new Filter(), zap = 0.05;
  add(out, make(zap, t => {
    const x = Math.tanh(5 * Math.sin(mains(118))) * (0.5 + 0.8 * Math.abs(random.noise()));
    return (x + 0.8 * sparks.step(x * random.noise(), 3200, 0.8).band) * rise(zap - t, 0.008);
  }));
  add(out, thump(0.1, { floor: 90, drop: 140, tau: 0.022 }), 0, 0.5);
  for (const [at, long] of [[0.07, 0.07], [0.18, 0.12]]) {
    const tone = turning();
    add(out, make(long, t => {
      const x = tone(1760);
      return (Math.sin(x) + 0.35 * Math.sin(3 * x) + 0.12 * Math.sin(5 * x)) * rise(t, 0.002) * rise(long - t, 0.004);
    }), at, 0.9);
  }
  return out;
}

// --- What's waiting for them ---

/** The pane they're standing on starts to split, faster and faster. It has 0.68 seconds left. */
function split(random, i) {
  const out = blank(0.64);
  for (let at = 0, k = 0; at < 0.6; at += random.between(0.75, 1.25) / mix(12, 70, at / 0.6), k++) {
    const hz = random.octaves(2000, 4400) * (1 + 0.05 * i);
    const chip = ring(0.04, [[hz, 0.0055, 1, random() * TAU], [hz * 1.61, 0.0035, 0.7, random() * TAU], [hz * 0.43, 0.004, 0.4, random() * TAU]]);
    add(out, chip, at, (k ? random.between(0.3, 0.8) : 1) * mix(0.6, 1, at / 0.6));
    if (random() < 0.4) add(out, crack(random, { low: 2600, high: 11000, tau: 0.001, click: 0 }), at, 0.6);
  }
  return out;
}

/** It lets go all at once, and comes down in pieces, further and further apart. */
function glass(random) {
  const out = blank(0.7), count = 14;
  add(out, crack(random, { low: 2200, high: 11000, tau: 0.003, click: 0.3 }));
  add(out, lump(random, { low: 2100, high: 9000, count: 28, tau: 0.03, slope: 0.3, long: 0.3 }), 0, 0.16);
  for (let k = 0; k < count; k++) {
    const hz = random.octaves(2300, 7600), tau = random.between(0.012, 0.03);
    const piece = ring(0.13, [[hz, tau, 1, random() * TAU], [hz * 1.52, tau * 0.7, 0.6, random() * TAU], [hz * 2.3, tau * 0.4, 0.5, random() * TAU]]);
    add(out, piece, 0.03 + 0.56 * (k / (count - 1)) ** 1.5, random.between(0.2, 0.5) * (1 - 0.6 * k / count));
  }
  return out;
}

const WINCH = 1.05; // Arena.TEETH_WARNING

/** Somebody under the floor is winding a winch, and the rope gets tighter. The last click is the spikes. */
function teeth(random) {
  const out = blank(WINCH), rope = turning(), fibre = turning();
  for (let at = 0.01; at < WINCH - 0.03;) {
    const s = at / WINCH;
    add(out, clunk(random, mix(620, 1180, s) * random.between(0.97, 1.03), { tau: 0.007, bright: 0.8 }), at, mix(0.6, 1, s));
    add(out, lump(random, { low: 1800, high: 7000, count: 9, tau: 0.007, long: 0.05 }), at, 0.12 * mix(0.6, 1, s));
    at += 1 / mix(9, 34, s ** 1.3);
  }
  return add(out, drive(make(WINCH, t => {
    const hz = 110 * 2 ** (t / WINCH);
    return (Math.sin(rope(hz)) + 0.6 * Math.sin(fibre(hz * 2.01))) * 0.5 * (t / WINCH) ** 2 * rise(WINCH - t, 0.02);
  }), 2, 0.3), 0, 0.5);
}

/** Five blades come up through their slots and hit the stop. */
function spikes(random, i) {
  const out = blank(0.45), slide = new Filter(), stop = 0.03;
  add(out, make(stop, t => slide.step(random.noise(), 2200 * 3 ** (t / stop), 1.6).band * (t / stop) ** 0.7 * rise(stop - t, 0.002)), 0, 1.2);
  add(out, crack(random, { low: 1800, high: 9500, tau: 0.003, click: 0.6 }), stop, 1);
  add(out, thump(0.12, { floor: 120, drop: 120, sag: 20, hold: 0.004, tau: 0.02, push: 1.8 }), stop, 0.5);
  for (const [k, part] of [1, 0.92, 1.12, 0.97, 1.05].entries()) {
    const hz = 2350 * part * (1 + 0.03 * i);
    add(out, ring(0.4, [[hz, 0.075, 1, k], [hz * 1.52, 0.05, 0.7, 2 * k], [hz * 2.27, 0.03, 0.5, 3 * k], [hz * 0.53, 0.04, 0.6, k]]), stop + 0.0012 * k, 0.26);
  }
  return out;
}

const SHAKE = 0.5; // sound.gd plays it faster or slower, so it stops as the rock lets go.

/** Stone against stone: a hard knock with no note to it. */
export const stone = (random, hz, tau, long = 0.12) => add(ring(long, [
  [hz, tau, 1, random() * TAU], [hz * 1.47, tau * 0.75, 0.8, random() * TAU], [hz * 2.09, tau * 0.55, 0.7, random() * TAU],
  [hz * 3.4, tau * 0.3, 0.55, random() * TAU], [hz * 0.41, tau * 1.4, 0.5, random() * TAU],
]), make(0.004, t => random.noise() * fall(t, 0.0007)), 0, 0.9);

/** A crack unzips a whole roof of rock, slower and slower, and then the roof drops by an inch. It holds, but it drips. */
function sag(random, i) {
  const out = blank(0.95), zip = 0.3, teeth = [], tear = new Filter(), dust = new Filter();
  add(out, crack(random, { low: 900, high: 6000, tau: 0.006, click: 0.5 }), 0, 0.9);
  for (let at = 0.006; at < zip; at += random.between(0.93, 1.07) / (190 * 0.17 ** (at / zip))) {
    const far = at / zip;
    add(out, stone(random, 3000 * 0.33 ** far * random.between(0.92, 1.08), mix(0.004, 0.009, far)), at, mix(0.9, 1.1, far));
    teeth.push(at);
  }
  let k = -1;
  add(out, make(zip + 0.02, t => {
    while (k + 1 < teeth.length && teeth[k + 1] <= t) k++;
    return tear.step(random.noise(), 3400 * 0.38 ** (t / zip), 1.1).band * fall(t - (teeth[k] ?? 0), 0.005) * rise(zip + 0.02 - t, 0.02);
  }), 0, 1.6);
  const drop = zip + 0.06 + 0.015 * i;
  add(out, crack(random, { low: 600, high: 3200, tau: 0.012, click: 0.9 }), drop, 0.9);
  add(out, thump(0.2, { floor: 92, drop: 150, sag: 24, hold: 0.008, tau: 0.035 }), drop, 0.7);
  for (const [n, hz] of [620, 400].entries()) add(out, stone(random, hz, 0.016 + 0.006 * n), drop + 0.012 * n, 1.3 - 0.2 * n);
  add(out, make(0.2, t => dust.step(random.noise(), mix(3600, 1800, t / 0.2), 0.8).band * rise(t, 0.012) * fall(t, 0.06) * rise(0.2 - t, 0.04)), drop, 0.6);
  const pebble = stone(random, 1900 + 220 * i, 0.005);
  for (const [at, gain] of [[0.56, 0.84], [0.74, 0.72], [0.83, 0.44]]) add(out, pebble, at + 0.02 * i, gain);
  return out;
}

/** A boulder splits off, and its teeth chatter. Sand pours out from under it until there's nothing under it at all. */
function loose(random, i) {
  const out = blank(SHAKE), teeth = blank(SHAKE), knocks = [], sand = new Filter();
  add(out, crack(random, { low: 700, high: 8000, tau: 0.007, click: 0.6 }), 0, 1);
  add(out, lump(random, { low: 420, high: 4200, count: 16, tau: 0.026 }), 0, 0.45);
  for (let at = 0.03; at < SHAKE - 0.015; at += random.between(0.93, 1.07) / mix(18, 32, at / SHAKE)) knocks.push(at);
  for (const [k, at] of knocks.entries()) add(teeth, stone(random, [880, 640][k % 2] * (1 + 0.05 * i), 0.0075), at, mix(0.75, 1, at / SHAKE));
  add(out, drive(teeth, 2.2));
  let k = -1;
  return add(out, make(SHAKE, t => {
    while (k + 1 < knocks.length && knocks[k + 1] <= t) k++;
    // Every knock shakes more of it out.
    const puff = 0.45 + 0.55 * fall(t - (knocks[k] ?? 0), 0.014);
    return sand.step(random.noise(), 5400, 0.7).band * puff * mix(0.35, 1, t / SHAKE) * rise(t, 0.02) * rise(SHAKE - t, 0.006);
  }), 0, 0.8);
}

/** It lands, and it isn't one rock any more. The pieces roll apart, and the last pebble takes its time. */
function crash(random, i) {
  const out = blank(0.95), dust = new Filter(), sand = new Filter();
  add(out, crack(random, { low: 450, high: 6500, tau: 0.009, click: 1 }), 0, 1.1);
  add(out, thump(0.3, { floor: 54 + 4 * i, drop: 150, sag: 26, hold: 0.012, tau: 0.05, push: 2.6 }), 0, 0.5);
  add(out, drive(lump(random, { low: 140, high: 3400, count: 26, tau: 0.045, slope: 0.35, long: 0.3 }), 1.6, 0.2), 0, 0.42);
  add(out, make(0.7, t => {
    const x = random.noise();
    return dust.step(x, 320 + 1700 * fall(t, 0.07), 0.8).low * rise(t, 0.012) * fall(t, 0.12) + 0.6 * sand.step(x, mix(6200, 3400, t / 0.7), 0.8).band * rise(t, 0.03) * fall(t, 0.17);
  }));
  for (let k = 0; k < 8; k++) {
    const piece = stone(random, random.octaves(330, 1300), 0.014), gap = random.between(0.06, 0.1);
    for (let n = 0, at = 0.05 + 0.055 * k + 0.03 * random(); n < 3; n++, at += gap * 0.6 ** (n - 1)) add(out, piece, at, 1.1 * 0.9 ** k * 0.5 ** n);
  }
  add(out, snaps(random, { count: 34, spread: 0.45, low: 1100, high: 5200, dry: 0.0035 }), 0.02, 0.8);
  const pebble = stone(random, 2150 - 170 * i, 0.0045);
  for (const [k, at] of [0.6, 0.73, 0.815, 0.87].entries()) add(out, pebble, at + 0.015 * i, 0.9 * 0.75 ** k);
  return out;
}

/** Hardly a rock at all: one crunch, and the crumbs hop away. */
function crunch(random, i) {
  const long = 0.2, out = blank(0.32), sand = new Filter();
  add(out, crack(random, { low: 1000, high: 3000, tau: 0.035, click: 0.9 }), 0, 1.6);
  add(out, thump(0.16, { floor: 88 + 6 * i, drop: 160, sag: 30, hold: 0.008, tau: 0.03 }), 0, 0.4);
  add(out, drive(lump(random, { low: 320, high: 3400, count: 18, tau: 0.03, slope: 0.35, long: 0.25 }), 1.6, 0.2), 0, 0.42);
  add(out, make(long, t => sand.step(random.noise(), mix(5200, 3400, t / long), 0.8).band * rise(t, 0.01) * fall(t, 0.09) * rise(long - t, 0.05)), 0, 0.3);
  for (let k = 0; k < 4; k++) {
    const crumb = stone(random, random.octaves(700, 1900), 0.011), hop = random.between(0.05, 0.075);
    for (let n = 0, at = 0.05 + 0.045 * k + 0.02 * random(); n < 3 && at < 0.25; n++, at += hop * 0.6 ** (n - 1)) add(out, crumb, at, 0.95 * 0.9 ** k * 0.55 ** n);
  }
  return out;
}

const dull = true;

export default [
  ...takes("jump", JUMPS.length, jump, { dull }), ...takes("flip", 3, flip, { dull }), ...takes("cling", 3, cling, { dull }), ...takes("scrape", 4, scrape, { dull }), ...takes("kick", 3, kick, { dull }), ...takes("land", LANDS.length, land, { dull }),
  ...takes("dash", 3, dash, { dull }),
  ...takes("rush_level", 3, along, { dull }), ...takes("rush_up", 2, up, { dull }), ...takes("rush_down", 2, down, { dull }),
  ...takes("launch", 2, launch, { dull }), ...takes("warp", 2, warp, { dull }), ...takes("return", 2, revive, { dull }),
  ...takes("crack", 2, split), ...takes("glass", 3, glass), ...takes("teeth", 1, teeth, { dull }), ...takes("spikes", 2, spikes), ...takes("split", 2, sag), ...takes("loose", 2, loose), ...takes("crash", 3, crash), ...takes("crash_small", 3, crunch),
];
