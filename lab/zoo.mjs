// Recipes for lab/search.mjs --book=lab/zoo.mjs: the animal of each side, as it calls when its side wins and when it takes a prize.
import { Filter, TAU, add, blank, drive, fall, make, mix, rise } from "../tools/audio/dsp.mjs";
import { outdoors } from "../tools/audio/parts.mjs";
import { along, howl, throat } from "../tools/audio/voices.mjs";
import book from "./book.mjs";

const others = ["a man shouting", "a cartoon character yelling", "a woman screaming", "a baby crying", "a synthesizer", "an old computer game", "a police siren", "a slide whistle", "a trumpet", "an owl hooting", "a cat meowing", "a creaking door",
  "someone whistling", "a flute", "a monster roaring", "a seagull", "a duck quacking", "a car horn", "a theremin", "a monkey screaming", "someone laughing"];

/** A few yips, and then one long howl with a break in it. */
export function coyote(random, p) {
  const out = blank(1.25), n = Math.floor(p.yips), body = blank(1.25);
  let at = 0;
  for (let k = 0; k < n; k++, at += p.gap) {
    const long = Math.min(0.095, 0.9 * p.gap), hz = p.yip * (1 - 0.08 * k), up = along([[0, 0.55 * hz], [0.25 * long, hz], [0.6 * long, 0.88 * hz], [long, 0.55 * hz]]);
    add(body, howl(random, long, up, { open: along([[0, 0.5], [0.3 * long, p.bark], [long, 0.3]]), gain: t => rise(t, 0.006) * rise(long - t, 0.03), waver: 0.03, breath: p.air }), at, p.first);
  }
  const long = Math.min(p.long, 1.23 - at), last = long - p.fall, broke = mix(p.up, last, p.when);
  const pitch = along([[0, p.top * p.from], [p.up, p.top], [Math.max(p.up + 0.02, broke - 0.02), p.top * mix(1, p.sag, 0.4)], [broke + 0.02, p.top * (1 + p.jump)], [broke + 0.07, p.top * mix(1, p.sag, 0.6)], [Math.max(broke + 0.09, last), p.top * p.sag], [long, p.top * p.end]]);
  const hz = t => pitch(t) * (1 + p.deep * rise(t - p.up, 0.15) * Math.sin(TAU * p.sway * t));
  const gain = t => rise(t, p.soft) * rise(long - t, 0.9 * p.fall), wide = along([[0, 0.8 * p.open], [p.up, p.open], [last, p.open * p.close], [long, 0.3 * p.open]]);
  add(body, howl(random, long, hz, { open: wide, gain, waver: p.waver, breath: p.air }), at, 1 - p.raw);
  if (p.raw > 0.02) add(body, throat(random, long, hz, [[t => Math.max(p.f1, hz(t)), 3, 1], [p.f2, 5, 0.6], [2.1 * p.f2, 5, 0.3]], { gain, rough: () => p.rough, width: 0.16, jitter: 0.008, breath: p.air }), at, 1.5 * p.raw);
  add(out, body);
  return p.far > 0.03 ? outdoors([drive(out, p.push, 0.1)], random, { gain: p.far, seconds: 1.25, near: 0.09, slaps: 5, wash: 0.5 })[0].slice(0, out.length) : drive(out, p.push, 0.1);
}

/** "Yip!" or "yow!", in a fifth of a second. */
export function yip(random, p) {
  const long = p.long, out = blank(long + 0.02), pitch = along([[0, p.top * p.from], [p.up * long, p.top], [0.55 * long, p.top * p.sag], [long, p.top * p.end]]);
  const gain = t => rise(t, 0.005) * rise(long - t, 0.5 * long);
  add(out, howl(random, long, pitch, { open: along([[0, 0.6 * p.open], [p.up * long, p.open], [long, 0.3 * p.open]]), gain, waver: 0.02, breath: p.air }), 0, 1 - p.raw);
  add(out, throat(random, long, pitch, [[p.f1, p.q, 1], [p.f2, p.q * 1.4, 0.8], [2 * p.f2, p.q * 1.5, 0.4]], { gain, rough: () => p.rough, width: 0.12, jitter: 0.02, breath: p.air }), 0, 1.6 * p.raw);
  return drive(out, p.push, 0.15);
}

/** In goes hee and out comes haw. */
export function bray(random, p, total = 1.1) {
  const out = blank(total), pair = p.hee + p.haw + 2 * p.rest;
  for (let at = 0, k = 0; at + p.hee < total; at += pair, k++) {
    const hee = p.hee, haw = Math.min(p.haw, total - at - hee - p.rest), up = 1 - 0.06 * k;
    add(out, throat(random, hee, along([[0, p.high * p.under * up], [0.4 * hee, p.high * 0.95 * up], [hee, p.high * up]]), [[p.h1, 3, 0.7], [p.h2, 5, 1.2], [1.4 * p.h2, 5, 0.9]], { gain: t => rise(t, 0.02) * rise(hee - t, 0.02), rough: () => p.torn, width: 0.07, jitter: p.jitter, breath: p.gasp }), at, p.in);
    if (haw < 0.05) break;
    const beat = t => 1 - p.flap * (0.5 + 0.5 * Math.sin(TAU * p.wobble * t));
    add(out, throat(random, haw, along([[0, 1.15 * p.low * up], [0.25 * haw, p.low * up], [0.7 * haw, 0.86 * p.low * up], [haw, 0.62 * p.low * up]]), [[p.a1, p.q, 1.2], [p.a2, 1.3 * p.q, 1], [p.a3, 1.6 * p.q, 0.6]], {
      gain: t => rise(t, 0.01) * rise(haw - t, 0.4 * haw) * beat(t), rough: () => p.rough, width: p.width, jitter: 0.02, breath: p.breath,
    }), at + hee + p.rest, 1.2);
  }
  return drive(out, p.push, 0.25);
}

/** "Meh-eh-eh-eh." */
export function bleat(random, p, long = 0.85) {
  const shiver = t => Math.sin(TAU * p.sway * t - 1.6) * rise(t - 0.03, 0.05);
  const mouth = [[along([[0, 360], [0.07, p.f1]]), p.q, 0.9], [along([[0, 0.65 * p.f2], [0.07, p.f2]]), 1.6 * p.q, p.b2], [p.f3, 2 * p.q, p.b3], [1.4 * p.f3, 2 * p.q, 0.5 * p.b3]];
  return drive(throat(random, long, t => p.hz * mix(p.from, 1, rise(t, 0.08)) * (1 - p.sag * rise(t - 0.6 * long, 0.4 * long)) * (1 + p.deep * shiver(t)), mouth, {
    gain: t => rise(t, 0.012) * rise(long - t, 0.3 * long) * (1 - p.beat + p.beat * shiver(t)), rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath,
  }), p.push, 0.2);
}

const dog = {
  waver: [0.002, 0.03, 1], air: [0.03, 0.8, 1], open: [0.08, 0.8], push: [1, 3.2, 1], raw: [0, 0.8], rough: [0, 0.4], f1: [420, 1200, 1], f2: [1100, 2600, 1],
};
const throaty = { width: [0.03, 0.14, 1], jitter: [0.003, 0.04, 1], breath: [0.08, 1, 1], push: [1.2, 4, 1], q: [1.6, 6, 1], rough: [0, 0.7] };
export default {
  coyote: {
    numbers: {
      ...dog, yips: [0, 3.999], yip: [700, 1700, 1], gap: [0.08, 0.14], first: [0.4, 1.1], bark: [0.3, 0.9], top: [430, 1400, 1], from: [0.4, 0.8], up: [0.05, 0.35], long: [0.75, 1.23], fall: [0.15, 0.5], when: [0.1, 0.9], jump: [0, 0.4], sag: [0.75, 1.05],
      end: [0.4, 0.9], close: [0.3, 1.1], soft: [0.01, 0.12], deep: [0, 0.035], sway: [4, 9], far: [0, 0.6],
    },
    tags: ["Howl", "Canidae, dogs, wolves"], says: ["a coyote howling at night", "a wolf howling", "coyotes yipping and howling"], others, build: (random, p) => coyote(random, p),
  },
  yip: {
    numbers: { ...dog, long: [0.16, 0.3], top: [600, 1700, 1], from: [0.35, 0.8], up: [0.08, 0.35], sag: [0.6, 1], end: [0.35, 0.8], q: [2, 6, 1] },
    tags: ["Yip", "Bark", "Howl"], says: ["a small dog yipping", "a coyote yip", "a puppy yelping"], others, build: (random, p) => yip(random, p),
  },
  donkey: {
    numbers: {
      ...throaty, hee: [0.12, 0.32], haw: [0.2, 0.55], rest: [0, 0.03], high: [380, 1000, 1], under: [0.5, 0.95], h1: [500, 1100, 1], h2: [1700, 3200, 1], torn: [0, 0.8], gasp: [0.3, 1.4, 1], in: [0.4, 1.1], low: [110, 330, 1], flap: [0, 0.6], wobble: [18, 60, 1],
      a1: [500, 1100, 1], a2: [1000, 1900, 1], a3: [2100, 3400, 1],
    },
    tags: ["Neigh, whinny", "Livestock, farm animals, working animals"], says: ["a donkey braying", "hee-haw"], others, build: (random, p) => bray(random, p),
  },
  goat: {
    numbers: { ...throaty, hz: [230, 620, 1], from: [0.6, 1], sag: [0, 0.35], deep: [0.01, 0.12, 1], sway: [5.5, 13], beat: [0.1, 0.5], f1: [560, 1100, 1], f2: [1300, 2300, 1], f3: [2500, 3600, 1], b2: [0.6, 2.6, 1], b3: [0.4, 2, 1] },
    tags: ["Goat", "Bleat", "Sheep"], says: ["a goat bleating"], others, build: (random, p) => bleat(random, p),
  },
  // The rooster as it lives and breathes, ready in time for the next round.
  cock: { ...book.cock, numbers: { ...book.cock.numbers, l4: [0.4, 0.62] } },
  cackle: book.cackle,
};
