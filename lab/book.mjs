// Recipes for lab/search.mjs --book=lab/book.mjs: a dead rooster that crows and cackles, and people who yodel as they fly.
import { Filter, RATE, TAU, add, blank, drive, fall, filter, make, mix, ring, rise, seeded, scale, sum, turning } from "../tools/audio/dsp.mjs";
import { clunk, crack, lump, thump } from "../tools/audio/parts.mjs";
import { along, howl, shake, throat } from "../tools/audio/voices.mjs";

/** The ground bursting open, as in zombies.mjs. */
export function earth(random, size) {
  const out = blank(0.55 * size + 0.15), torn = new Filter(), low = new Filter(), rip = shake(random, 60);
  add(out, thump(0.24 * size, { floor: 84 / size, drop: 190, sag: 34, hold: 0.008 * size, tau: 0.035 * size, push: 3 }), 0, 1);
  add(out, make(0.4 * size, t => {
    const x = random.noise();
    return (low.step(x, 420, 0.8).band + 0.8 * torn.step(x, 2300 - 1200 * rise(t, 0.12), 0.9).band) * (0.6 + 0.6 * Math.abs(rip())) * rise(t, 0.002) * fall(t, 0.05 * size);
  }), 0, 2);
  for (let k = 0; k < 5 * size + 2; k++) add(out, lump(random, { low: 240, high: 2600, count: 8, tau: 0.02 }), 0.02 + 0.3 * size * random() ** 1.4, random.between(0.35, 0.7));
  return out;
}

const beak = {
  f1: [620, 1350, 1], f2: [1350, 2700, 1], f3: [2700, 4200, 1], q: [2, 7, 1], b1: [0.5, 1.4, 1], b2: [0.6, 1.8, 1], b3: [0.4, 1.4, 1], shut: [0.5, 1],
  width: [0.04, 0.12, 1], jitter: [0.004, 0.04, 1], breath: [0.15, 0.8, 1], push: [1.2, 4, 1],
};
const birds = ["a man shouting", "a cartoon character yelling", "a man screaming", "a goat bleating", "a donkey braying", "a duck quacking", "a seagull", "a crow cawing", "a baby crying", "a dog howling", "a trumpet",
  "a kazoo", "a toy horn", "a synthesizer", "an old computer game", "a car horn", "an explosion", "a monster roaring", "a creaking door", "a frog croaking", "a monkey screaming", "a squeaky toy", "someone laughing"];

/** A bird's voice: a skin that hums at the bottom of a pipe. It's nearly all harmonics, and once it tears every other wave differs. */
export function syrinx(random, seconds, hz, { gain, rough = () => 0, wide = () => 1, f1, f2, q, soft, air, waver }) {
  const sway = shake(random, 9), shiver = shake(random, 40), breath = new Filter();
  let p = 0;
  return blank(seconds).map((_, i) => {
    const t = i / RATE, f = hz(t) * (1 + waver * sway()), a = f1 * wide(t), b = f2 * wide(t), r = rough(t), step = r > 0.01 ? 0.5 : 1;
    p += TAU * f / RATE;
    let x = 0;
    for (let k = step; k * f < 10500 && k < 15; k += step) {
      const h = k * f, room = 0.05 + 1 / Math.hypot(1, q * (h / a - a / h)) + 0.8 / Math.hypot(1, q * (h / b - b / h));
      x += Math.sin(k * p + 1.9 * k * k) * k ** -soft * room * (k % 1 ? r : 1);
    }
    return (x * (1 + 0.15 * shiver()) + air * 2 * breath.step(random.noise(), a, 1).band) * gain(t);
  });
}
const even = sound => scale(sound, 0.25 / Math.sqrt(sound.reduce((t, v) => t + v * v, 1e-9) / sound.length));

/** One syllable out of a beak that opens and shuts again. */
export function squawk(random, p, long, pitch, { rough = () => 0, open = 0.3, off = 0.4 } = {}) {
  const wide = along([[0, p.shut], [open * long, 1], [0.75 * long, 1], [long, p.shut]]), sway = shake(random, 11);
  const hz = t => pitch(t) * (1 + (p.sway ?? 0.02) * sway()), gain = t => rise(t, 0.006) * rise(long - t, off * long);
  const man = even(throat(random, long, hz, [[t => p.f1 * wide(t), p.q, p.b1], [t => p.f2 * wide(t), p.q * 1.4, p.b2], [p.f3, p.q * 1.6, p.b3], [p.f3 * 1.36, p.q * 1.6, 0.5 * p.b3]], {
    gain, rough, width: p.width, jitter: p.jitter, breath: p.breath,
  }));
  if (!p.bird) return drive(man, p.push, 0.2);
  const bird = even(syrinx(random, long, hz, { gain, rough, wide, f1: p.f1 * p.pipe, f2: p.f2 * p.pipe, q: p.narrow, soft: p.soft, air: p.air2, waver: 0.006 }));
  return drive(sum(scale(man, 1 - p.bird), scale(bird, p.bird)), p.push, 0.2);
}

/** Cock-a-doodle-doo, by somebody who died last week. `dirt` is how loud the ground is. */
export function crow(random, p, dirt = 0.8) {
  const out = add(blank(1.35), earth(random, 1.7), 0, dirt), one = 0.03, two = one + p.g2, three = two + p.g3, four = three + p.g4;
  for (const [at, long, from, top, to, loud, worn] of [
    [one, p.l1, p.up, 1, 0.9, 0.85, 0], [two, p.l2, p.up * p.two, p.two, 0.92 * p.two, 0.85, 0],
    [three, p.l3, p.up * p.three, p.three, 0.85 * p.three, 1, 0], [four, p.l4, p.up * p.four, p.four, p.drop * p.four, 1, p.worn],
  ]) {
    const pitch = along([[0, p.base * from], [0.25 * long, p.base * top], [0.6 * long, p.base * mix(top, to, 0.3)], [long, p.base * to]]);
    add(out, squawk(random, p, long, pitch, { rough: t => Math.min(0.85, p.rough + worn * rise(t - 0.35 * long, 0.4 * long)), off: long > 0.3 ? 0.35 : 0.45 }), at, 1.5 * loud);
  }
  for (let k = 0; dirt && k < 7; k++) add(out, lump(random, { low: 300, high: 2800, count: 6, tau: 0.014 }), 0.5 + 0.09 * k + 0.05 * random(), 0.45 * 0.85 ** k);
  return out;
}

export const REAR = 0.22; // Fighter.REAR_TIME
/** "Buk-buk-buk-buk", 0.22 s of it. */
export function clucks(random, p, i = 0) {
  const out = blank(REAR + 0.02), n = Math.floor(p.n), gaps = Array.from({ length: n }, (_, k) => 0.9 ** k), all = gaps.reduce((a, b) => a + b, 0);
  for (let k = 0, at = 0; k < n; at += gaps[k] / all * REAR, k++) {
    const gap = gaps[k] / all * REAR, long = p.long * gap, hz = p.hz * p.climb ** (k / (n - 1)) * (1 + 0.05 * i);
    const pitch = along([[0, p.bend * hz], [0.35 * long, hz], [long, p.sag * hz]]);
    add(out, squawk(random, p, long, pitch, { rough: () => p.rough }), at, 0.85 + 0.25 * k / n);
    add(out, make(0.018, t => Math.sin(TAU * (260 - 2600 * t) * t) * fall(t, 0.004) * rise(t, 0.0006)), at, p.thud);
    add(out, filter(make(0.012, t => random.noise() * fall(t, 0.003)), "band", 2300, 1.6), at + long - 0.004, p.tick);
  }
  return out;
}

/** "b'GAWWWK!" */
export function gawk(random, p, i = 0) {
  const out = blank(0.55), air = new Filter(), long = p.body, top = p.top * (1 + 0.04 * i);
  add(out, squawk(random, p, 0.8 * p.early, along([[0, 0.55 * top], [0.8 * p.early, 0.5 * top]])), 0, 0.7);
  const pitch = along([[0, 0.6 * top], [0.05, top], [0.45 * long, mix(top, p.end * top, 0.3)], [long, p.end * top]]);
  add(out, squawk(random, p, long, pitch, { rough: t => p.raw * rise(t, 0.06), open: 0.12, off: 0.25 }), p.early, 1.15);
  add(out, clunk(random, 900, { tau: 0.006, bright: 0.8 }), p.early - 0.003, 0.5 * p.tick);
  add(out, filter(make(0.03, t => random.noise() * fall(t, 0.006)), "band", 2100, 1.4), p.early + long - 0.01, p.tick);
  return add(out, make(0.42, t => air.step(random.noise(), 2600 * 0.22 ** (t / 0.42), 1.4).band * rise(t, 0.05) * fall(Math.max(0, t - 0.08), 0.11) * rise(0.42 - t, 0.1)), 0, p.air);
}

/** The lid of the jack-in-the-box flies open: the start of heads.mjs's pop. */
function lid(random) {
  const out = blank(0.1), turn = turning();
  add(out, make(0.09, t => Math.sin(turn(300 + 640 * rise(t, 0.011))) * rise(t, 0.0005) * fall(t, 0.017)), 0, 1.5);
  add(out, clunk(random, 760, { tau: 0.008, bright: 0.9 }), 0.002, 0.7);
  return add(out, crack(random, { low: 1200, high: 7000, tau: 0.002, click: 0.6 }), 0, 0.8);
}

/** Wind-up teeth on the loose: two rows of plastic that meet many times a second, and a little clockwork that drives them. */
export function teeth(random, p, opens = 0.9, { from = 0.07, until = 0.42, last = 1.4 } = {}) {
  const out = add(blank(until + 0.2), lid(random), 0, opens);
  const clack = (hz, much, long = 1) => add(
    ring(0.06, [[hz, p.tau * long, much], [hz * p.hard, 0.6 * p.tau * long, p.second * much, 1], [hz * p.hard * 1.7, 0.35 * p.tau * long, 0.7 * p.second * much, 2]]),
    filter(make(0.01, t => random.noise() * fall(t, p.dry * long)), "band", p.crisp, 0.8), 0, 3 * p.click * much);
  let k = 0;
  for (let at = from; at < until; k++) {
    const odd = k % 2;
    add(out, clack(p.hz * (odd ? p.jaw : 1) * random.between(0.97, 1.03), odd ? 0.85 : 1), at);
    add(out, clack(p.hz * 1.3, p.bounce), at + p.back);
    at += (1 + (odd ? p.swing : -p.swing)) / mix(p.first, p.then, (at - from) / (until - from));
  }
  for (let at = from; at < until + 0.02; at += 1 / p.wheel) add(out, ring(0.01, [[p.gear * random.between(0.94, 1.06), 0.0011, 1]]), at, p.motor);
  add(out, clack(0.8 * p.hz, last, 1.7), until + 0.06);
  return drive(out, 1.5, 0.1);
}

// --- Whoever a blast throws through a canyon yodels ---

const CHORD = [-5, 0, 4, 7, 12, 16, 19, 24, 28].map(n => 220 * 2 ** (n / 12)); // E, A and C sharp: at home in all three songs.
const SAYS = {
  yo: [[290, 2150, 2800], [540, 980, 2550]], lo: [[380, 1150, 2550], [600, 1050, 2550]], lay: [[420, 1250, 2550], [540, 1800, 2600]], ho: [[600, 1100, 2550], [560, 1000, 2550]],
  ee: [[330, 2150, 2900], [330, 2350, 3050]], oo: [[380, 1000, 2500], [350, 850, 2450]],
};
// Each note is a step of the chord, which voice (c for the chest, f for the head), what it says and how long it is.
const TUNES = [
  [[0, "c", "yo", 1.1], [2, "c", "lay", 0.8], [4, "f", "ee", 1.4], [1, "c", "lo", 0.9], [3, "c", "lay", 0.8], [5, "f", "ee", 1.5], [4, "f", "oo", 1.5]],
  [[3, "c", "yo", 1.7], [5, "f", "ee", 1], [3, "c", "ho", 1], [5, "f", "oo", 1], [3, "c", "ho", 1], [4, "f", "oo", 2]],
  [[1, "c", "yo", 1.2], [4, "f", "ee", 1.2], [3, "c", "lo", 1.2], [5, "f", "ee", 1.4], [2, "c", "ho", 1], [4, "f", "oo", 2]],
  [[2, "c", "yo", 1], [5, "f", "ee", 0.9], [1, "c", "lo", 0.9], [4, "f", "ee", 0.9], [3, "c", "lay", 0.9], [6, "f", "ee", 1.5], [4, "f", "oo", 1.5]],
  [[2, "c", "yo", 1.6], [4, "f", "oo", 1.4], [1, "c", "lo", 1.1], [4, "f", "ee", 1.8], [3, "c", "lay", 1], [5, "f", "oo", 2]],
  [[1, "c", "lo", 0.8], [2, "c", "lo", 0.8], [3, "c", "lay", 0.9], [5, "f", "ee", 1.6], [3, "c", "ho", 0.8], [5, "f", "ee", 1.6], [4, "f", "oo", 2]],
  [[3, "c", "ho", 1], [5, "f", "ee", 1.1], [3, "c", "ho", 0.9], [5, "f", "ee", 1.1], [2, "c", "ho", 0.9], [4, "f", "ee", 1.1], [4, "f", "oo", 2]],
];
export function yodel(random, p, shift = 0, seconds = 1.3) {
  const out = blank(seconds), notes = [];
  let at = 0;
  for (const [step, voice, word, long] of TUNES[Math.min(TUNES.length - 1, Math.floor(p.tune))]) {
    if (at > seconds - 0.12) break;
    notes.push({ at, hz: CHORD[step + shift], high: voice === "f", word, end: at += long * p.unit });
  }
  const last = notes.length - 1;
  notes[last].end = seconds;
  const which = t => { let k = last; while (k > 0 && t < notes[k].at) k--; return k; };
  const pitch = t => {
    const k = which(t), n = notes[k], before = k ? notes[k - 1].hz : n.hz * p.slide, s = rise(t - n.at, k ? (n.high !== notes[k - 1].high ? p.snap : 0.03) : p.reach);
    const past = k && n.high && !notes[k - 1].high ? 1 + p.over * fall(Math.max(0, t - n.at - p.snap), 0.03) : 1;
    return before * (n.hz / before) ** s * past * (1 + p.deep * rise(t - n.at - 0.1, 0.12) * Math.sin(TAU * p.sway * t));
  };
  const level = high => t => {
    let v = 0;
    notes.forEach((n, k) => {
      if (n.high !== high) return;
      const same = notes[k - 1]?.high === high, on = notes[k + 1]?.high === high;
      if (t < n.at - 0.004 || t > n.end) return;
      v += (same ? 1 : rise(t - n.at + 0.004, 0.012)) * (on ? 1 : rise(n.end - t, k === last ? 0.2 : 0.014)) * (1 - (same ? 0.35 * fall(t - n.at, 0.012) : 0));
    });
    return v * (1 - p.dip * notes.reduce((d, n, k) => k && n.high !== notes[k - 1].high && t > n.at - 0.01 ? Math.max(d, fall(Math.abs(t - n.at), 0.008)) : d, 0));
  };
  const mouth = high => {
    const rows = [[], [], []];
    notes.forEach(n => {
      if (n.high !== high) return;
      const [from, open] = SAYS[n.word], least = high ? n.hz / p.size : 0; // Nobody sings a note with a mouth too small for it.
      rows.forEach((row, i) => { for (const [t, v] of [[n.at, from[i]], [mix(n.at, n.end, 0.4), open[i]], [n.end, open[i]]]) row.push([t, Math.max(i ? 0 : least, v) * p.size]); });
    });
    return rows.map(row => row.length > 1 ? along(row) : () => 500 * p.size);
  };
  const [a, b, c] = mouth(false), [d, e, g] = mouth(true);
  add(out, drive(throat(random, seconds, pitch, [[a, p.q, 1.1], [b, 1.4 * p.q, p.b2], [c, 1.6 * p.q, p.b3], [3500 * p.size, 9, 0.7 * p.b3]], { gain: level(false), width: p.width, breath: p.breath, jitter: p.jitter }), p.push, 0.15));
  add(out, drive(throat(random, seconds, pitch, [[d, 0.6 * p.q, 1.4], [e, 1.2 * p.q, p.b2], [g, 1.4 * p.q, p.b3]], { gain: level(true), width: p.thin, breath: 1.5 * p.breath, jitter: 0.7 * p.jitter }), 1.4, 0), 0, 1.6 * p.loud * (1 - p.pure));
  return add(out, howl(random, seconds, pitch, { gain: level(true), open: () => p.open, waver: 0.004, breath: 0.12 }), 0, 0.75 * p.loud * p.pure);
}
const singing = {
  tune: [0, TUNES.length - 0.001], unit: [0.085, 0.15, 1], slide: [0.5, 0.95], reach: [0.03, 0.12], snap: [0.007, 0.03, 1], over: [0, 0.08], deep: [0.004, 0.04, 1], sway: [4.8, 7.6], dip: [0, 0.9],
  q: [3, 9, 1], b2: [0.4, 1.6, 1], b3: [0.2, 1.3, 1], width: [0.04, 0.12, 1], thin: [0.11, 0.3, 1], breath: [0.08, 0.6, 1], jitter: [0.002, 0.02, 1], push: [1, 4, 1], loud: [0.5, 1.6, 1], pure: [0, 1], open: [0.1, 0.6],
};
const yodeling = {
  tags: ["Yodeling"], says: ["a man yodeling in the mountains", "a woman yodeling"], cuts: [0.6, 1.3],
  others: ["a cartoon character yelling as he falls", "a man screaming", "a cowboy shouting yee-haw", "an opera singer", "a rooster crowing", "a coyote howling", "someone whistling", "a slide whistle", "a police siren",
    "a synthesizer playing fast notes", "an old computer game", "a baby laughing", "a flute", "a trumpet", "an owl hooting", "a cuckoo clock", "a kazoo", "a turkey gobbling"],
};

const pipe = { bird: [0, 1], pipe: [0.8, 1.8, 1], narrow: [0.8, 5, 1], soft: [0, 1.4], air2: [0.02, 0.5, 1] };
export default {
  cock: {
    numbers: {
      ...beak, ...pipe, breath: [0.03, 0.6, 1], jitter: [0.002, 0.03, 1], base: [330, 640, 1], two: [1, 1.5], three: [1.2, 2.1], four: [1.1, 2], drop: [0.35, 0.85], up: [0.6, 0.97], sway: [0.003, 0.03], rough: [0, 0.2], worn: [0, 0.6],
      g2: [0.11, 0.2], g3: [0.09, 0.18], g4: [0.14, 0.28], l1: [0.06, 0.13], l2: [0.05, 0.11], l3: [0.1, 0.24], l4: [0.42, 0.7],
    },
    tags: ["Crowing, cock-a-doodle-doo", "Chicken, rooster"], says: ["a rooster crowing", "cock-a-doodle-doo"], others: birds, build: (random, p) => crow(random, p, 0),
  },
  teeth: {
    numbers: {
      first: [13, 27, 1], then: [9, 20, 1], hz: [420, 2600, 1], hard: [1.4, 3.3], second: [0.3, 2, 1], tau: [0.0011, 0.01, 1], crisp: [1400, 7000, 1], click: [0.15, 3, 1], dry: [0.0004, 0.003, 1], jaw: [1.02, 1.5],
      bounce: [0, 0.8], back: [0.005, 0.022], swing: [0, 0.35], motor: [0, 0.6], gear: [1800, 6500, 1], wheel: [70, 190, 1],
    },
    tags: ["Clickety-clack", "Clicking", "Rattle"], says: ["wind-up chattering teeth", "teeth chattering"],
    others: ["castanets", "a typewriter", "a woodpecker", "a machine gun", "a xylophone", "a phone ringing", "an old computer game", "a drum roll", "tap dancing", "a sewing machine", "a horse trotting", "a wooden ratchet", "someone knocking on a door",
      "a drum machine", "a synthesizer", "a cork popping", "a spring boinging", "maracas"],
    build: (random, p) => teeth(random, p, 0.4),
  },
  crow: {
    numbers: {
      ...beak, base: [230, 560, 1], two: [1, 1.5], three: [1.25, 2.2], four: [1.1, 2], drop: [0.35, 0.85], up: [0.6, 0.97], sway: [0.005, 0.05], rough: [0, 0.4], worn: [0, 0.7],
      g2: [0.12, 0.19], g3: [0.1, 0.18], g4: [0.15, 0.26], l1: [0.06, 0.12], l2: [0.06, 0.11], l3: [0.1, 0.22], l4: [0.42, 0.62],
    },
    tags: ["Crowing, cock-a-doodle-doo", "Chicken, rooster"], says: ["a rooster crowing", "cock-a-doodle-doo"], others: birds, build: (random, p) => crow(random, p, 0.5),
  },
  cackle: {
    numbers: {
      ...beak, ...pipe, breath: [0.03, 0.8, 1], jitter: [0.002, 0.04, 1], n: [3, 5.999], hz: [230, 620, 1], climb: [1, 1.9], bend: [0.55, 0.95], sag: [0.45, 0.95], long: [0.5, 0.92], rough: [0, 0.5], thud: [0, 0.9], tick: [0, 0.9],
      early: [0.05, 0.12], top: [420, 1150, 1], end: [0.35, 0.85], body: [0.24, 0.42], raw: [0, 0.75], sway: [0.005, 0.06], air: [0.3, 1],
    },
    tags: ["Cluck", "Chicken, rooster"], says: ["a chicken clucking and squawking", "an angry hen cackling"], others: birds,
    build: (random, p) => { const out = blank(REAR + 0.56); add(out, clucks(random, p)); return add(out, gawk(random, p), REAR); },
  },
  low: { ...yodeling, numbers: { ...singing, size: [0.85, 1.25] }, build: (random, p) => yodel(random, p, 0) },
  high: { ...yodeling, numbers: { ...singing, size: [1.05, 1.6], up: [1, 2.999] }, build: (random, p) => yodel(random, p, Math.floor(p.up ?? 2)) },
};
