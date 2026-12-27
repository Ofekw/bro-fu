// The two halves of The Bro-Fu as the game will have them: every layer on top, so the search finds a mouth that's still
// understood through all of it. The beam cuts in 0.483 s after the answer.
import { TAU, Filter, add, blank, blend, drive, fall, filter, make, mix, pair, place, rise, seeded, shape, swing, turning } from "../tools/audio/dsp.mjs";
import { crack, outdoors, thump } from "../tools/audio/parts.mjs";
import { along, throat } from "../tools/audio/voices.mjs";
import { amp, guitar } from "../tools/audio/music/band.mjs";
import { BRO, FU, bro } from "./brofu.mjs";

const HUM = 0.5;
export const CUT = 29 / 60;

/** Air between teeth and a lip. */
export function hiss(random, long, p, gain) {
  const high = new Filter(), low = new Filter();
  return make(long, t => { const x = random.noise(); return (high.step(x, p.air, p.airq).band + p.edges * low.step(x, p.edge, 0.8).band) * gain(t); });
}

export const ANSWER = {
  ...BRO, steady: [0.1, 0.24], curve: [1, 2.6, 1], start: [0.45, 0.72], other: [0.4, 0.85, 1], joins: [0.12, 0.3],
  burn: [0.35, 1, 1], late: [2, 5], centre: [4200, 8000, 1], narrow: [0.7, 2.2, 1], shut: [0.37, 0.43], bite: [0.35, 1.3, 1],
  air: FU.air, airq: FU.airq, edge: FU.edge, edges: FU.edges,
};

/** "Brooooo-f": one of them says it, the other joins in, it only goes one way, and the air starts to burn. */
export function answer(random, hz, p) {
  const both = pair(HUM + 0.012), up = t => 2 ** (Math.max(0, (t - p.steady) / (HUM - p.steady)) ** p.curve);
  const level = t => mix(p.start, 1, (t / HUM) ** 1.6) * (1 - 0.85 * rise(t - p.shut, 0.05)) * rise(HUM - t, 0.012);
  for (const [k, [fifth, pan, late, loud, joins]] of [[1, -0.2, 0, 0.9, 0], [1.5, 0.4, 0.012, 0.75 * p.other, p.joins]].entries()) {
    place(both, bro(random, joins ? { ...p, pop: 0 } : p, HUM, t => hz * fifth * up(t) * (1 + 0.01 * rise(t - 0.2, 0.1) * Math.sin(TAU * 11 * t + k)), t => level(t) * (joins ? rise(t - joins, 0.16) : 1)), late, loud, pan);
  }
  const spark = new Filter(), beat = turning();
  place(both, make(HUM, t => {
    const s = t / HUM;
    return spark.step(random.noise(), p.centre * (0.7 + 0.3 * s), p.narrow).band * s ** p.late * (0.6 + 0.4 * Math.sin(beat(mix(14, 46, s)))) * rise(HUM - t, 0.01);
  }), 0, 0.75 * p.burn);
  place(both, hiss(random, HUM - p.shut + 0.03, p, t => rise(t, 0.05) * rise(HUM - p.shut + 0.03 - t, 0.012)), p.shut - 0.03, p.bite);
  return both;
}

const { teeth: _t, lap: _l, loud: _o, ...MOUTH } = FU;
export const BURN = {
  ...MOUTH, hz: [150, 290, 1], up: [1.15, 1.5], down: [0.55, 0.8], word: [0.34, 0.46], teeth: [0.075, 0.11], bite: [0.2, 1.1, 1], second: [0.25, 0.6, 1], apart: [0.67, 0.8],
  chord: [0.42, 0.8, 1], late: [0.14, 0.32], hold: [0.03, 0.2, 1], dark: [350, 1400, 1], rays: [0.3, 0.6, 1], ray: [2600, 5200, 1], white: [5200, 9000, 1], tone: [0.06, 0.16, 1],
  blow: [0.7, 1.1], snap: [0.2, 0.6], room: [0.1, 0.24],
};

let strings;
/** Played twice, once for each side. It's always the same chord, so it's only played once here. */
function chord() {
  const random = seeded("the chord");
  strings ??= [0, 1].map(() => {
    const notes = [40, 47, 52, 59, 64].map((pitch, k) => ({ at: 0.004, long: 1.35, pitch, loud: 1, string: k, order: k }));
    return amp(guitar(random, notes, 1.55, { long: 1.9, high: 0.35, strum: 0.004, loose: 0.001, detune: 5 }), { push: 9, chime: 7, top: 5600 });
  });
  return strings;
}

const mouth = (p, one, two, three) => [[one, p.q1, 1.1], [two, p.q2, p.l2], [three, p.q3, p.l3], [3450, 10, p.l4], [4300, 8, 0.6 * p.l4]];

/** "-U!", the beam from both ends, and a chord that opens up once they've said it. */
export function beam(random, p, seconds = 1.75) {
  const both = pair(seconds), wide = 0.33;
  for (const [apart, pan, loud] of [[1, -0.25, 1], [p.apart, 0.3, p.second]]) {
    const z = p.word, bend = along([[0, p.hz * apart * 1.05], [0.25 * z, p.hz * apart * p.up], [z, p.hz * apart * p.down]]);
    const sung = throat(random, z, bend, mouth(p, along([[0, p.f1 * 0.9], [p.open, p.f1], [z, p.f1 * 0.96]]), along([[0, p.f2a], [p.open * 2, p.f2b], [z, p.f2b * 0.94]]), along([[0, p.f3 * 0.95], [z, p.f3]])), {
      gain: t => rise(t, 0.008) * rise(z - t, 0.45 * z), width: p.width, breath: p.breath, jitter: p.jitter,
    });
    place(both, drive(sung, p.push, 0.18), 0, 1.15 * loud, pan);
  }
  chord().forEach((played, k) => {
    let at = 0;
    const dive = make(Math.min(1.55, seconds), t => { const i = Math.floor(at), part = at - i; at += 2 ** (-0.9 * rise(t - 0.85, 0.6)); return (played[i] ?? 0) * (1 - part) + (played[i + 1] ?? 0) * part; });
    const open = filter(dive, "low", t => p.dark * (5600 / p.dark) ** rise(t - p.late, 0.22), 0.9);
    place(both, shape(open, t => mix(p.hold, 1, rise(t - p.late, 0.2)) * (0.4 + 0.6 * fall(Math.max(0, t - p.late - 0.22), 0.5)) * rise(1.5 - t, 0.5)), 0, p.chord, k ? 0.75 : -0.75);
  });
  place(both, thump(0.4, { floor: 41, drop: 210, sag: 34, hold: 0.05, tau: 0.09, push: 3 }), 0, 1.1 * p.blow);
  place(both, crack(random, { low: 1200, high: 7000, tau: 0.003, click: 0.8 }), 0, p.snap);
  for (const side of [-1, 1]) {
    const hot = new Filter(), turn = turning(random() * TAU);
    const ray = make(wide, t => {
      const s = t / wide, a = turn(p.ray * 2 ** (-1.1 * s) * (1 + 0.02 * Math.sin(TAU * 61 * t)));
      return (Math.tanh(3 * Math.sin(a + 2.2 * Math.sin(a * 0.5))) * p.tone + hot.step(random.noise(), p.white * (1 - 0.35 * s), 0.9).band * 0.9) * rise(t, 0.004) * rise(wide - t, 0.09);
    });
    blend(both, swing(ray, t => side * mix(0.95, 0, t / wide)), 0, p.rays);
  }
  return outdoors(both, random, { gain: p.room, near: 0.13, slaps: 5, bright: 3600, wash: 0.4, seconds: 1.1 });
}

/** The end of the answer and the start of the beam, cut where the word is over. */
export function burn(random, p) {
  const long = 0.56, both = pair(p.teeth + long), rest = beam(random, p, long);
  place(both, hiss(random, p.teeth + 0.02, p, t => rise(t, 0.35 * p.teeth) * rise(p.teeth + 0.02 - t, 0.02)), 0, p.bite);
  rest.forEach((side, k) => add(both[k], side.subarray(0, Math.round(long * 48000)), p.teeth));
  return both.map(side => shape(side, t => rise(p.teeth + long - t, 0.1)));
}

/** Both halves as the game plays them: the hum dies away in three ticks as the beam starts. `apart` is in decibels. */
export function whole(a, b, apart = 0) {
  const out = pair(CUT + b[0].length / 48000), quieter = 10 ** (apart / 20);
  a.forEach((side, k) => add(out[k], shape(side, t => t < CUT ? 1 : 10 ** (-(Math.floor((t - CUT) * 60) + 1) / 2)), 0, quieter));
  b.forEach((side, k) => add(out[k], side, CUT));
  return out;
}
