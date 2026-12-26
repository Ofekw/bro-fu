// What each suit sounds like. A suit's pickup and its shots are built from the same voice, so taking a
// suit teaches you what its gun will sound like.
//
// They are everyday things people know at once, not tunes they would have to learn: a hubcap, an air
// horn, a firework, a jingle, a bee, a till with a frog in it, a flying saucer and a cuckoo clock.
// Real things are something rough shaking something that rings, so most of these start as pulses or
// noise. Clean tones only ever say "synthesizer", whatever they play.
import {
  RATE, TAU, add, blank, clamp, convolve, drive, fall, filter, Filter, make, mix, place, ring, rise, scale, sum, tilt, turning,
} from "./dsp.mjs";

/** Slow, smooth noise of about -1 to 1, for anything a hand or the weather would shake. */
export function shake(random, speed) {
  const one = new Filter(), two = new Filter(), gain = Math.sqrt(3 * RATE / (2 * speed * 1.2)) * 0.8;
  return () => two.step(one.step(random.noise(), speed).low, speed * 1.5).low * gain;
}

/** A line through points of [seconds, value], for a pitch or a mouth that moves. */
export const along = points => t => {
  let i = 0;
  while (i < points.length - 2 && t > points[i + 1][0]) i++;
  const [[a, x], [b, y]] = points.slice(i, i + 2);
  return mix(x, y, clamp((t - a) / (b - a), 0, 1));
};

/** One puff of air: out, then back in. `width` is in seconds. */
function puff(into, at, width, gain) {
  const last = Math.min(into.length - 1, Math.ceil((at + 4 * width) * RATE));
  for (let i = Math.max(0, Math.floor((at - 4 * width) * RATE)); i <= last; i++) {
    const x = (i / RATE - at) / width;
    into[i] -= x * Math.exp(-x * x / 2) * gain;
  }
}

/** Breath let out with a puff. `fade` gives its level from 0 to 1 through its length in seconds. */
function hiss(random, into, at, seconds, gain, fade) {
  const from = Math.floor(at * RATE), count = Math.floor(seconds * RATE);
  for (let k = 0; k < count && from + k < into.length; k++) into[from + k] += random.noise() * gain * fade(k / count);
}

// --- Spin Doc ---

/**
 * A hubcap rocking round on its rim. One side of it is bright and the other dull, so it says wow once a
 * turn. `rate` gives turns a second and `gain` the level, at a time in seconds. Stereo.
 */
export function hubcap(random, seconds, rate, { root = 520, long = 0.04, dense = 30, gain = () => 1 } = {}) {
  const near = blank(seconds), far = blank(seconds), knocks = blank(seconds);
  let phase = 0.96;
  for (let i = 0; i < near.length; i++) {
    const t = i / RATE, facing = 0.5 + 0.5 * Math.cos(TAU * phase), now = rate(t);
    // The rim is never quite smooth, so it rolls as a stream of tiny taps.
    const grit = random() < 0.2 ? random.noise() * gain(t) : 0;
    near[i] = grit * facing ** 6;
    far[i] = grit * (1 - facing) ** 4 * 0.5;
    const next = phase + now / RATE;
    if (Math.floor(next) > Math.floor(phase)) {
      const knock = gain(t) * Math.min(1, 12 / now) ** 0.6;
      near[i] += 3 * knock;
      knocks[i] = knock;
    }
    phase = next;
  }
  const metal = (size, top) => ring(0.5, Array.from({ length: dense }, (_, k) => {
    const hz = root * size * (1 + k * 0.62 + 0.035 * k * k) * random.between(0.97, 1.03);
    return [hz, long / (1 + hz / 2600), top ** k * random.between(0.5, 1), random() * TAU];
  }));
  const out = [blank(seconds + 0.35), blank(seconds + 0.35)];
  place(out, convolve(near, metal(1.03, 0.97)), 0, 1, 0.4);
  place(out, convolve(far, metal(0.97, 0.84)), 0, 1, -0.5);
  place(out, convolve(knocks, ring(0.1, [[148, 0.016, 1], [263, 0.012, 0.8, 1], [430, 0.008, 0.5, 2]])), 0, 1.4, 0);
  return out;
}

// --- Hype Man ---

/**
 * An air horn. Gas forces a steel disc off its seat and the disc slams shut again, once a wave, never
 * twice the same. It scoops up to its note and sags as the gas runs out.
 */
export function horn(random, seconds, notes, { width = 0.1, air = 0.35, rattle = 0.012, scoop = 1.2, sag = 2.5, top = 7500 } = {}) {
  const discs = notes.map(hz => {
    const out = blank(seconds), sway = shake(random, 30), drift = make(seconds, () => sway());
    for (let at = 0; at < seconds;) {
      const left = seconds - at, bend = -scoop * fall(at, 0.01) - sag * (1 - rise(left, 0.06));
      const now = hz * 2 ** (bend / 12) * (1 + 0.004 * drift[Math.min(drift.length - 1, Math.floor(at * RATE))] + rattle * random.noise());
      const gain = rise(at, 0.006) * rise(left, 0.02) * (1 + 0.12 * random.noise());
      puff(out, at, width / now, gain);
      hiss(random, out, at, 0.45 / now, gain * air, s => 1 - s);
      at += 1 / now;
    }
    return out;
  });
  const brass = tilt(tilt(drive(sum(...discs), 1.7, 0.25), "peak", 1250, 8, 1.4), "peak", 2900, 9, 1.6);
  return filter(filter(brass, "high", notes[0] * 0.7), "low", top);
}

// --- Tax Comet ---

/** A firework on its way up. The fuel burns in pulses, so the whistle is rough. */
export function whistle(random, seconds, hz, { rough = 0.8, burn = 70 } = {}) {
  const turn = turning(), air = new Filter(), drift = shake(random, 60);
  return make(seconds, t => {
    const sway = drift(), f = hz(t) * (1 + 0.012 * sway), p = turn(f);
    const tone = Math.sin(p) + 0.4 * Math.sin(2 * p + 0.4) + 0.2 * Math.sin(3 * p);
    const breath = air.step(random.noise(), f * 1.1, 5).band * 2.6;
    return (tone * 0.62 + breath * rough) * (0.74 + 0.26 * Math.sin(TAU * burn * t + 1.6 * sway));
  });
}

/** Sparks going off by themselves, thinning out. Stereo. */
export function crackle(random, seconds, { rate = 420, thin = 1.2, low = 1500, high = 9000, wide = 1 } = {}) {
  const out = [blank(seconds + 0.05), blank(seconds + 0.05)];
  for (let at = 0; at < seconds;) {
    const left = 1 - at / seconds, tau = random.between(0.0005, 0.002);
    const pop = filter(make(tau * 8, t => random.noise() * fall(t, tau)), "band", random.octaves(low, high), 0.7);
    place(out, pop, at, (0.3 + 2.4 * random() ** 4) * mix(0.4, 1, left), random.noise() * wide);
    at += random.wait(1 / (rate * left ** thin + 6));
  }
  return out;
}
// --- Skip Ad ---

/** A chord on a toy organ, as cheerful as an advert. */
export function organ(seconds, notes, { attack = 0.004, tau = 0.12, vibrato = 0.006 } = {}) {
  const bars = [[1, 0.8], [2, 1], [3, 0.5], [4, 0.55], [6, 0.3], [8, 0.34]];
  const turns = notes.map(() => bars.map(() => turning()));
  return make(seconds, t => {
    const sway = 1 + vibrato * Math.sin(TAU * 6.8 * t);
    let x = 0;
    notes.forEach((hz, n) => bars.forEach(([ratio, gain], b) => {
      if (hz * ratio < 15000) x += Math.sin(turns[n][b](hz * ratio * sway)) * gain * (b === 1 ? 0.6 + fall(t, 0.03) : 1);
    }));
    return x / notes.length * rise(t, attack) * fall(t, tau) * rise(seconds - t, 0.006);
  });
}

// --- Buzz CEO ---

/**
 * A bee. Each wingbeat pushes the air down and then up, a little early or late. `hz` gives wingbeats a
 * second and `gain` how close it is, at a time in seconds.
 */
export function wings(random, seconds, hz, { gain = () => 1, edge = 0.9, air = 0.5 } = {}) {
  const out = blank(seconds), breath = blank(seconds), wander = shake(random, 9), waver = shake(random, 26);
  const aim = make(seconds, () => wander()), close = make(seconds, () => waver());
  for (let at = 0; at < seconds;) {
    const i = Math.min(aim.length - 1, Math.floor(at * RATE));
    const beat = 1 / (hz(at) * (1 + 0.022 * aim[i] + 0.006 * random.noise()));
    const level = gain(at) * (1 + 0.16 * close[i] + 0.07 * random.noise());
    for (const [when, much] of [[0, 1], [0.47, -0.72]]) {
      const now = at + when * beat;
      puff(out, now, 0.00036, much * level);
      puff(out, now + 0.0001, 0.00011, much * level * edge);
      hiss(random, breath, now, 0.0016, level, s => Math.sin(Math.PI * s));
    }
    at += beat;
  }
  const body = [[480, 1.6, 0.8], [2300, 1.4, 0.5]].map(([cutoff, q, level]) => scale(filter(out, "band", cutoff, q), level));
  return filter(sum(out, ...body, scale(filter(breath, "band", 3200, 0.7), air)), "high", 160);
}
// --- Cashback ---

/** The little brass bell on a till, or on a hotel's front desk. */
export function bell(random, seconds, hz, { long = 0.42, hard = 1 } = {}) {
  const modes = [[1, 1, 1], [2.74, 0.55, 0.62], [5.21, 0.3, 0.4], [8.3, 0.16, 0.24 * hard]];
  return ring(seconds, [
    // A bell is never perfectly round, so each note is two that beat against each other.
    ...modes.flatMap(([ratio, tau, gain]) => [[hz * ratio, long * tau, gain, 0], [hz * ratio * 1.0031, long * tau * 0.9, gain * 0.6, 1]]),
    [hz * 0.5, long * 0.05, 0.4, 0], [hz * 12.6, 0.012, 0.35 * hard, random() * TAU],
  ]);
}

/** One coin landing. It bounces a few times, each one sooner than the last. Mono. */
export function coin(random, { size = 1, bounces = 4, gap = 0.055 } = {}) {
  const root = 4100 / size * random.between(0.92, 1.1), out = blank(0.45);
  const modes = [[1, 0.05, 1], [1.73, 0.034, 0.7], [2.33, 0.026, 0.62], [3.91, 0.014, 0.4]];
  for (let i = 0, at = 0, wait = gap * random.between(0.8, 1.2); i < bounces && at < 0.4; i++, at += wait, wait *= 0.62) {
    const hit = ring(0.2, modes.map(([ratio, tau, gain]) => [root * ratio, tau * random.between(0.7, 1.1), gain * random.between(0.5, 1), random() * TAU]));
    add(hit, make(0.003, t => random.noise() * fall(t, 0.0006)), 0, 0.6);
    add(out, hit, at, 0.66 ** i);
  }
  return out;
}

/**
 * A frog says "ribbit": a creaky throat behind a mouth that changes shape. `size` above 1 is a bigger
 * frog and `pitch` is how fast its throat rattles, in hertz. Mono, 0.31 seconds.
 */
export function ribbit(random, { size = 1, pitch = 68, creak = 0.05, breath = 0.25, up = 1.35 } = {}) {
  const long = 0.31, throat = blank(long), air = blank(long);
  // Where each syllable starts, how long it is, its first and last pitch, and its level.
  for (const [start, length, from, to, level] of [[0, 0.115, pitch, pitch * 1.12, 0.85], [0.15, 0.13, pitch * 1.18, pitch * 1.18 * up, 1]]) {
    for (let at = 0; at < length;) {
      const gain = level * rise(at, 0.01) * rise(length - at, 0.016) * random.between(0.75, 1.1);
      puff(throat, start + at, 0.0004, gain);
      puff(throat, start + at + 0.0006, 0.00012, gain * 0.7);
      hiss(random, air, start + at, 0.004, gain, s => fall(s, 0.35));
      at += 1 / (mix(from, to, at / length) * (1 + creak * random.noise()));
    }
  }
  const source = sum(throat, scale(air, breath));
  // The mouth's three resonances, in hertz, as it says r-i-b, closes, and says b-i-t.
  const says = points => { const at = along(points); return t => at(t) / size; };
  const mouth = [
    [says([[0, 380], [0.045, 520], [0.1, 420], [0.115, 260], [0.15, 280], [0.185, 540], [0.31, 470]]), 5, 1],
    [says([[0, 1050], [0.05, 1850], [0.09, 1750], [0.115, 950], [0.15, 1000], [0.185, 2050], [0.31, 1900]]), 9, 1.5],
    [says([[0, 1600], [0.05, 2600], [0.115, 2200], [0.15, 2200], [0.185, 2900], [0.31, 2750]]), 9, 1.1],
    [4100 / size, 6, 0.4],
  ];
  return drive(filter(sum(...mouth.map(([cutoff, q, level]) => scale(filter(source, "band", cutoff, q), level))), "high", 180), 2, 0.2);
}
// --- Orb Boss ---

/** A flying saucer from an old film: a pure tone that can't hold still. */
export function saucer(seconds, hz, { shiver = 7.6, depth = 0.13, late = 0 } = {}) {
  const turn = turning(), under = turning();
  return make(seconds, t => {
    const sway = Math.sin(TAU * shiver * t + late), f = hz(t) * (1 + depth * sway), p = turn(f);
    const tone = Math.sin(p + 0.35 * Math.sin(p)) + 0.24 * Math.sin(2 * p) + 0.1 * Math.sin(3 * p);
    return (tone + 0.35 * Math.sin(under(f * 0.5))) * (0.8 + 0.2 * sway);
  });
}

// --- Late Fee ---

/** A wooden whistle on a bellows, the kind in a cuckoo clock. */
export function pipe(random, seconds, hz, { breath = 0.3 } = {}) {
  const turn = turning(), low = new Filter(), high = new Filter();
  return make(seconds, t => {
    const left = seconds - t;
    const f = hz * 2 ** ((-0.9 * fall(t, 0.014) - 1.1 * (1 - rise(left, 0.05))) / 12), p = turn(f);
    // A stopped pipe has almost nothing but odd harmonics.
    const tone = Math.sin(p) + 0.07 * Math.sin(2 * p) + 0.24 * Math.sin(3 * p) + 0.07 * Math.sin(5 * p);
    const x = random.noise(), air = low.step(x, f, 8).band * 1.6 + high.step(x, f * 3, 5).band * 1.3;
    return (tone * rise(t, 0.017) + air * (breath + 1.9 * fall(t, 0.012)) * rise(t, 0.002)) * rise(left, 0.028);
  });
}

/** One step of a clock: a tooth catching on brass, inside a wooden case. */
export function tick(random, hz = 2050) {
  const tooth = ring(0.05, [[hz, 0.0045, 1], [hz * 1.72, 0.003, 0.8, 1], [hz * 2.6, 0.002, 0.5, 2], [hz * 0.41, 0.009, 0.8, 3]]);
  const out = add(blank(0.09), tooth);
  add(out, tooth, 0.006, 0.45);
  add(out, make(0.006, t => random.noise() * fall(t, 0.0009)), 0, 0.8);
  add(out, ring(0.08, [[hz * 0.16, 0.014, 0.9], [hz * 0.24, 0.01, 0.5, 2]]), 0.001);
  return out;
}

// --- The gold shield ---

/** Thick gold plate. The two halves of each note beat, so it shimmers instead of ringing like glass. */
export function gold(random, seconds, hz, { long = 0.3 } = {}) {
  const ratios = [1, 1.49, 2.31, 3.02, 3.88, 5.13, 6.62, 8.4, 10.9];
  return ring(seconds, ratios.flatMap((ratio, k) => {
    const tau = long / (1 + k * 0.42), gain = 0.86 ** k * random.between(0.75, 1);
    return [[hz * ratio, tau, gain, random() * TAU], [hz * ratio * (1.004 + 0.002 * random()), tau * 0.85, gain * 0.7, random() * TAU]];
  }));
}

// --- The four sides: a coyote, a rooster, a donkey and a goat ---

/**
 * An animal's voice: a throat that opens `hz` times a second, behind a mouth that changes shape. `rough`
 * holds back every other opening, which turns a note into a bray. `mouth` lists its resonances as
 * [hertz, narrowness, level]. Pitch, roughness, gain and resonances are functions of time in seconds.
 */
export function throat(random, seconds, hz, mouth, { gain = () => 1, rough = () => 0, width = 0.1, jitter = 0.01, breath = 0.25 } = {}) {
  const cords = blank(seconds), air = blank(seconds);
  for (let at = 0, k = 0; at < seconds; k++) {
    const held = k % 2 ? rough(at) : 0, now = hz(at) * (1 + jitter * random.noise());
    const level = gain(at) * (1 - held) * random.between(0.88, 1.1);
    puff(cords, at + 0.15 * held / now, width / now, level);
    hiss(random, air, at, 0.6 / now, level, s => 1 - s);
    at += 1 / now;
  }
  const voice = sum(cords, scale(air, breath));
  return filter(sum(...mouth.map(([cutoff, q, level]) => scale(filter(voice, "band", cutoff, q), level))), "high", 180);
}

/** A dog's voice, held: nearly one pure note. `open` is how wide its mouth is, 0 to 1, and gives it its edge. */
export function howl(random, seconds, hz, { open = () => 0.5, gain = () => 1, waver = 0.012, breath = 0.3 } = {}) {
  const turn = turning(), sway = shake(random, 8), air = new Filter();
  return make(seconds, t => {
    const wide = open(t), f = hz(t) * (1 + waver * sway()), p = turn(f);
    let x = Math.sin(p);
    for (let k = 2; k < 8; k++) x += Math.sin(k * p + k) * wide ** (k - 1);
    return (x + air.step(random.noise(), f * 1.4, 2).band * breath * (0.4 + wide)) * gain(t);
  });
}

const even = sound => scale(sound, 0.25 / Math.sqrt(sound.reduce((all, x) => all + x * x, 1e-9) / sound.length));

/** A bird's voice: a skin that hums at the bottom of a pipe. Once it tears, every other wave is different. */
function syrinx(random, seconds, hz, wide, { f1, f2, narrow, soft, air }, { gain, rough }) {
  const turn = turning(), sway = shake(random, 9), shiver = shake(random, 40), breath = new Filter();
  return make(seconds, t => {
    const f = hz(t) * (1 + 0.006 * sway()), p = turn(f), a = f1 * wide(t), b = f2 * wide(t), torn = rough(t), step = torn > 0.01 ? 0.5 : 1;
    const room = (h, at) => 1 / Math.hypot(1, narrow * (h / at - at / h));
    let x = 0;
    for (let k = step; k * f < 10500 && k < 15; k += step) x += Math.sin(k * p + 1.9 * k * k) * k ** -soft * (0.05 + room(k * f, a) + 0.8 * room(k * f, b)) * (k % 1 ? torn : 1);
    return (x * (1 + 0.15 * shiver()) + 2 * air * breath.step(random.noise(), a, 1).band) * gain(t);
  });
}

/** One syllable out of a beak, which is wide open after `open` of it and shuts at the end. A `beak` is three resonances with
 * their levels, a throat behind them and `bird`, how much of a syrinx it has: 0 to 1. */
export function squawk(random, beak, seconds, pitch, { rough = () => 0, open = 0.3, off = 0.4 } = {}) {
  const { f1, f2, f3, q, b1, b2, b3, shut, width, jitter, breath, push, bird = 0, unsteady = 0.02 } = beak;
  const wide = along([[0, shut], [open * seconds, 1], [0.75 * seconds, 1], [seconds, shut]]), sway = shake(random, 11);
  const hz = t => pitch(t) * (1 + unsteady * sway()), gain = t => rise(t, 0.006) * rise(seconds - t, off * seconds);
  const said = even(throat(random, seconds, hz, [[t => f1 * wide(t), q, b1], [t => f2 * wide(t), 1.4 * q, b2], [f3, 1.6 * q, b3], [1.36 * f3, 1.6 * q, 0.5 * b3]], { gain, rough, width, jitter, breath }));
  return drive(bird ? sum(scale(said, 1 - bird), scale(even(syrinx(random, seconds, hz, wide, beak, { gain, rough })), bird)) : said, push, 0.2);
}

// The numbers look odd because they were found, not chosen: out of hundreds, a listening model found this one the most like a
// rooster.
export const COCK = { f1: 1180, f2: 1490, f3: 2760, q: 2.99, b1: 1.3, b2: 1.05, b3: 0.556, shut: 0.754, width: 0.111, jitter: 0.0057, breath: 0.035, push: 2.29, bird: 0.514, narrow: 3.83, soft: 0.847, air: 0.066, unsteady: 0.023 };

/** Cock-a-doodle-doo, a bit short of breath by the end. The last one lasts `long`. */
export function crow(random, long) {
  const out = blank(0.48 + long);
  for (const [at, seconds, high, end, loud] of [[0, 0.13, 1, 0.9, 0.85], [0.128, 0.076, 1.36, 0.92, 0.85], [0.288, 0.155, 1.39, 0.85, 1], [0.479, long, 1.51, 0.83, 1]]) {
    const top = 452 * high, last = at > 0.4, pitch = along([[0, 0.63 * top], [0.25 * seconds, top], [0.6 * seconds, top * mix(1, end, 0.3)], [seconds, top * end]]);
    add(out, squawk(random, COCK, seconds, pitch, { rough: t => 0.076 + (last ? 0.58 * rise(t - 0.35 * seconds, 0.4 * seconds) : 0), off: last ? 0.35 : 0.45 }), at, loud);
  }
  return out;
}
