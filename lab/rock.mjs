// Recipes for lab/search.mjs --book=lab/rock.mjs: the voice of the giant stone head that rolls through the canyon.
import { Filter, RATE, TAU, add, blank, clamp, convolve, drive, fall, make, mix, ring, rise, scale, shape } from "../tools/audio/dsp.mjs";
import { along, shake, throat } from "../tools/audio/voices.mjs";

const CAVE = ring(0.3, [[172, 0.05, 1], [291, 0.045, 0.9, 1], [437, 0.035, 0.8, 2], [655, 0.028, 0.6, 3], [983, 0.02, 0.4, 4]]);
const ECHO = scale(CAVE, 1 / Math.sqrt(CAVE.reduce((all, x) => all + x * x, 0)));
/** The same voice in a mouth of stone. */
export const hollow = (voice, much) => add(Float64Array.from(voice), convolve(voice, ECHO).subarray(0, voice.length), 0, much);

export const TURN = 0.54;
const LIPS = { q: [3, 12, 1], l2: [0.5, 2, 1], l3: [0.2, 1.4, 1], width: [0.04, 0.14, 1], jitter: [0.003, 0.04, 1], breath: [0.1, 0.8, 1], push: [1.3, 5, 1], rough: [0, 0.6], cave: [0.2, 1] };

/** Once round: the mouth comes up out of the dirt, shouts, and goes back into it. */
export function turn(random, p) {
  const long = TURN + 0.1, sway = shake(random, 6), open = t => Math.sin(Math.PI * clamp(t / TURN, 0, 1)) ** p.sharp;
  const line = (a, b) => t => a * (b / a) ** open(t);
  const hz = t => p.hz * p.up ** open(t) * (1 + p.sway * sway()) * (1 + p.sing * Math.sin(TAU * p.beat * t));
  const mouth = [[line(p.f1a, p.f1b), p.q, 1.2], [line(p.f2a, p.f2b), p.q * 1.3, p.l2], [p.f3, p.q * 1.5, p.l3], [3500, 9, p.l3 * 0.5]];
  const gain = t => (p.shut + (1 - p.shut) * open(t)) * rise(t, 0.04) * rise(long - t, 0.1);
  return hollow(drive(throat(random, long, hz, mouth, { gain, rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath }), p.push, 0.2), p.cave);
}

/** The same with a mouth full of gravel. */
export function gargle(random, p) {
  const long = 0.75, chop = [], sway = shake(random, 5), mud = new Filter(), sand = new Filter();
  for (let at = 0; at < long; at += (1 + p.loose * (random() - 0.5)) / p.rate) chop.push(at);
  let k = 0;
  const lips = t => { while (k + 1 < chop.length && chop[k + 1] <= t) k++; return Math.sin(Math.PI * clamp((t - chop[k]) / ((chop[k + 1] ?? long) - chop[k]), 0, 1)); };
  const round = t => Math.sin(TAU * t / long);
  const voice = throat(random, long, t => p.hz * (1 + p.wave * round(t) + 0.05 * sway()), [[t => p.f1 * (1 + 0.15 * round(t)), p.q, 1.2], [t => p.f2 * (1 + 0.1 * round(t)), p.q * 1.3, p.l2], [2100, 8, p.l3 * 0.6]],
    { gain: () => 1, rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath });
  const out = hollow(shape(drive(voice, p.push, 0.2), t => 1 - p.deep * (1 - lips(t))), p.cave);
  add(out, make(long, t => { const x = random.noise(); return mud.step(x, 210, 1.2).band * 1.6 + sand.step(x, 900, 0.7).band * 0.5; }), 0, p.mud);
  for (let at = 0; at < long - 0.05; at += random.wait(1 / 60)) {
    const hz = random.octaves(500, 2600);
    add(out, ring(0.05, [[hz, 0.006, 1, random() * TAU], [hz * 1.47, 0.0045, 0.8, random() * TAU], [hz * 2.09, 0.0033, 0.7, random() * TAU]]), at, p.grit * random.between(0.3, 1));
  }
  return shape(out, t => rise(t, 0.05) * rise(long - t, 0.1));
}

/** "Sorry!" */
export function sorry(random, p) {
  const a = p.o, b = a + p.to, c = b + p.r, d = c + p.on, z = d + p.i, high = new Filter();
  const f1 = along([[0, p.o1], [a, p.o1], [b, p.r1], [c, p.r1], [d, p.i1], [z, p.i1]]), f2 = along([[0, p.o2 * 1.08], [0.04, p.o2], [a, p.o2], [b, p.r2], [c, p.r2], [d, p.i2], [z, p.i2 * 0.97]]);
  const f3 = along([[0, p.o3], [a, p.o3], [b, p.r3], [c, p.r3], [d, p.i3], [z, p.i3]]), level = along([[0, 1], [a, 1], [b, p.rl], [c, p.rl], [d, p.il], [z, p.il * 0.9]]);
  const hz = along([[0, p.hz * 0.95], [0.4 * a, p.hz], [b, p.hz * 0.97], [d, p.hz * p.fall], [z, p.hz * p.fall * p.last]]);
  const word = hollow(drive(throat(random, z, hz, [[f1, p.q, 1.1], [f2, p.q * 1.3, p.l2], [f3, p.q * 1.6, p.l3], [3500, 9, p.l4]], { gain: t => level(t) * rise(t, 0.015) * rise(z - t, 0.09), rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath }), p.push, 0.18), p.cave);
  const out = add(blank(p.s + z), word, p.s - 0.008);
  return add(out, make(p.s, t => high.step(random.noise(), p.air, p.airq).band * rise(t, 0.3 * p.s) * rise(p.s - t, 0.015)), 0, p.loud);
}

/** Breath through a mouth that's already open for the vowel after it. */
function sigh(random, long, lines, much) {
  const bands = lines.map(() => new Filter());
  return make(long, t => {
    const x = random.noise();
    return lines.reduce((all, [hz, q, level], i) => all + bands[i].step(x, hz, q).band * level, 0) * rise(t, 0.4 * long) * rise(long - t, 0.012) * much;
  });
}

/** One vowel that slides into another, or stays, after a breath of `h` seconds. `pitch(s)` goes from 0 to 1. */
function cry(random, p, pitch, gain) {
  const wait = p.h ?? 0, slide = t => { const s = clamp((t / p.long - (p.at ?? 0)) / (1 - (p.at ?? 0)), 0, 1); return s * s * (3 - 2 * s); };
  const f1 = t => p.a1 * ((p.b1 ?? p.a1) / p.a1) ** slide(t), f2 = t => p.a2 * ((p.b2 ?? p.a2) / p.a2) ** slide(t);
  const said = hollow(drive(throat(random, p.long, t => pitch(t / p.long), [[f1, p.q, 1.1], [f2, p.q * 1.3, p.l2], [p.a3, p.q * 1.6, p.l3], [3500, 9, p.l3 * 0.5]], { gain: t => gain(t / p.long) * rise(t, 0.012), rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath }), p.push, 0.2), p.cave);
  const out = blank(wait + p.long);
  if (wait) add(out, sigh(random, wait + 0.01, [[p.a1, 2, 0.6], [p.a2, 3, 1], [p.a3, 4, 0.8]], p.air), 0, 1);
  return add(out, said, wait, 1);
}
/** "Huh?" */
export const huh = (random, p) => cry(random, p, s => p.hz * p.up ** (s ** p.bend), s => rise(1 - s, 0.25));
/** "Hey!" */
export const hey = (random, p) => cry(random, p, s => p.hz * (s < p.top ? 1 + (p.up - 1) * Math.sin(Math.PI / 2 * s / p.top) : p.up * p.down ** ((s - p.top) / (1 - p.top))), s => rise(1 - s, 0.35));
/** "Ow!" */
export const ow = (random, p) => cry(random, p, s => p.hz * p.down ** (s ** p.bend), s => rise(1 - s, 0.4));
/** "Oof!" */
export function oof(random, p) {
  const said = cry(random, p, s => p.hz * p.down ** s, s => rise(1 - s, 0.15)), out = blank(p.long + p.f), air = new Filter();
  add(out, said, 0, 1);
  return add(out, make(p.f + 0.03, t => air.step(random.noise(), p.air, p.airq).band * rise(t, 0.03) * rise(p.f + 0.03 - t, 0.6 * p.f)), p.long - 0.03, p.loud);
}

const OPEN = ["", "s", "ʃ", "z", "f", "θ", "h", "t", "d", "b", "m", "w", "s t"], VOWEL = ["oʊ", "ɔː", "ɑː", "ɔ", "ɒ", "aɪ", "ʌ", "ə", "ɜː", "uː", "iː", "ɪ", "ɛ", "æ", "ɑːɹ", "ɔːɹ"];
const MIDDLE = ["ɹ", "l", "n", "m", "d", "v", ""], END = ["i", "iː", "ɪ", "eɪ", "ə", ""], words = [];
for (const a of OPEN) for (const b of VOWEL) for (const c of MIDDLE) for (const d of END) words.push([a, b, c, d]);
const right = ([a, b, c, d]) => a === "s" && ["ɔː", "ɑː", "ɔ", "ɒ", "ɑːɹ", "ɔːɹ"].includes(b) && (c === "ɹ" || b.endsWith("ɹ") && !c) && ["i", "iː", "ɪ"].includes(d);
const said = list => list.map(w => w.filter(Boolean).join(" "));

// Everything that a short word can be, for "huh", "hey", "ow" and "oof".
const STARTS = ["", "b", "p", "d", "t", "ɡ", "k", "f", "v", "m", "n", "w", "ɹ", "l", "h", "j", "s", "z", "θ", "ʃ", "b ɹ", "f ɹ", "k ɹ", "h w", "h j"], ENDS = ["", "m", "n", "l", "t", "d", "k", "p", "b", "v", "z", "f", "s", "θ", "h", "ŋ", "ɹ", "w"];
const VOWELS = ["oʊ", "o", "oː", "ɔː", "ɔ", "ɑː", "ɑ", "a", "aʊ", "aɪ", "ʌ", "ɐ", "ə", "ɜː", "ʊ", "uː", "u", "iː", "i", "ɪ", "eɪ", "e", "ɛ", "æ", "ɔɪ"];
const short = [...new Set(STARTS.flatMap(a => VOWELS.flatMap(b => ENDS.map(c => [a, b, c].filter(Boolean).join(" ")))))];
const only = (...right) => ({ right, wrong: short.filter(w => !right.includes(w)) });
// The same mouth for all of it: near what was found for the scream and for "sorry".
const HEAD = { q: [5, 10, 1], l2: [0.5, 2.2, 1], l3: [0.4, 1.5, 1], width: [0.04, 0.11, 1], jitter: [0.004, 0.02, 1], breath: [0.12, 0.5, 1], push: [1.6, 4, 1], rough: [0, 0.35], cave: [0.12, 0.5], a3: [2100, 2950, 1] };

export default {
  whoa: {
    numbers: {
      hz: [80, 190, 1], up: [1.05, 2, 1], sharp: [0.8, 4, 1], f1a: [250, 420, 1], f1b: [560, 1000, 1], f2a: [600, 950, 1], f2b: [950, 1550, 1], f3: [2000, 2900, 1], shut: [0.05, 0.5, 1],
      sway: [0, 0.05], sing: [0, 0.06], beat: [5, 8], ...LIPS,
    },
    tags: ["Shout", "Yell"], says: ["a giant man screaming as he tumbles down a hill", "a man yelling whoa again and again", "a cartoon giant shouting whoa as he rolls over and over"],
    others: ["a cow mooing", "a motorcycle revving", "a chainsaw", "a donkey braying", "a synthesizer", "an old computer game", "a dog barking", "an electric guitar", "a didgeridoo", "a trombone", "someone snoring", "a siren", "a seal barking", "a car horn", "a frog", "a man singing opera"],
    build(random, p) {
      const out = blank(3 * TURN + 0.1);
      for (let k = 0; k < 3; k++) add(out, turn(random, p), k * TURN);
      return out;
    },
  },
  gargle: {
    numbers: { hz: [75, 170, 1], wave: [0, 0.3], f1: [260, 560, 1], f2: [600, 1100, 1], rate: [12, 34, 1], loose: [0, 0.8], deep: [0.4, 1], mud: [0.05, 0.8, 1], grit: [0.05, 0.5, 1], ...LIPS },
    tags: ["Gargling"], says: ["someone gargling loudly", "a man trying to scream with his mouth full of gravel", "a man shouting under water"],
    others: ["a motorcycle", "a machine gun", "a helicopter", "a chainsaw", "a pig grunting", "a frog", "a drum roll", "an old computer game", "a toilet flushing", "someone snoring", "a cat purring", "a fart", "a boat engine", "walking on gravel"],
    build(random, p) {
      const out = blank(1.5);
      for (let k = 0; k < 2; k++) add(out, gargle(random, p), 0.7 * k);
      return out;
    },
  },
  sorry: {
    word: "sorry", phrase: { right: said(words.filter(right)), wrong: said(words.filter(w => !right(w))) },
    numbers: {
      hz: [95, 180, 1], fall: [0.6, 1.1], last: [0.7, 1.05], s: [0.06, 0.15], air: [3800, 8500, 1], airq: [0.35, 1.6, 1], loud: [0.1, 1.2, 1], o: [0.07, 0.19], to: [0.03, 0.09], r: [0, 0.05], on: [0.04, 0.1], i: [0.08, 0.24],
      o1: [460, 780, 1], o2: [760, 1180, 1], o3: [2050, 2750, 1], r1: [320, 500, 1], r2: [900, 1350, 1], r3: [1300, 1800, 1], rl: [0.4, 1], i1: [240, 390, 1], i2: [1650, 2350, 1], i3: [2350, 3100, 1], il: [0.5, 1.2],
      l4: [0.08, 0.8, 1], ...LIPS, cave: [0.1, 0.6], rough: [0, 0.3],
    },
    build: sorry,
  },
  huh: {
    word: "huh", phrase: only("h ʌ", "h ɐ", "h ə", "h ʌ h"),
    numbers: { hz: [105, 185, 1], up: [1.3, 2.2, 1], bend: [0.8, 2.2, 1], h: [0.04, 0.13], air: [0.4, 4, 1], long: [0.13, 0.3], a1: [540, 840, 1], a2: [980, 1450, 1], ...HEAD },
    build: huh,
  },
  hey: {
    word: "hey", phrase: only("h eɪ", "h e"),
    numbers: { hz: [140, 250, 1], up: [1.05, 1.5, 1], top: [0.1, 0.45], down: [0.5, 0.95, 1], h: [0.04, 0.12], air: [0.4, 4, 1], long: [0.17, 0.34], at: [0, 0.5], a1: [440, 680, 1], a2: [1450, 2050, 1], b1: [270, 430, 1], b2: [1900, 2500, 1], ...HEAD },
    build: hey,
  },
  ow: {
    word: "ow", phrase: only("aʊ"),
    numbers: { hz: [190, 340, 1], down: [0.35, 0.8, 1], bend: [0.7, 2, 1], long: [0.2, 0.42], at: [0, 0.5], a1: [620, 920, 1], a2: [1100, 1550, 1], b1: [310, 520, 1], b2: [620, 1000, 1], ...HEAD },
    build: ow,
  },
  oof: {
    word: "oof", phrase: only("uː f", "ʊ f", "u f"),
    numbers: { hz: [105, 210, 1], down: [0.55, 0.98, 1], long: [0.09, 0.22], a1: [270, 470, 1], a2: [640, 1150, 1], f: [0.06, 0.17], air: [2400, 8000, 1], airq: [0.3, 1.2, 1], loud: [0.08, 1.4, 1], ...HEAD },
    build: oof,
  },
};
