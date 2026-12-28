// The band: what everybody plays on, how loud they are and where they stand. A song gives them their notes. What `level`, `hall`,
// `echo`, `pump`, `eq` and `bow` mean is written in play.mjs.
import { RATE, add, clamp, drive, filter, level } from "../dsp.mjs";
import { drummer } from "./band.mjs";
import { both, each } from "./desk.mjs";
import { brass, choir, chop, crowd, crush, growl, knob, machine, parade, pipes, riff, solo, stack, strings } from "./electro.mjs";
import { rhythm } from "./score.mjs";
import { BEAT } from "./theme.mjs";

/** For the guitars: whole chords on S, from `top` up, and one muted string on m. */
export const strum = (text, at, root, top = root, longest = 1.6) => rhythm(text, at).flatMap(hit => hit.sign === "m"
  ? [{ at: hit.at, long: 0.22, pitch: root, loud: 0.66, string: 0, mute: 0.92 }]
  : [0, 7, 12].map((steps, i) => ({ at: hit.at, long: Math.min(hit.gap, longest) * 0.92, pitch: top + steps, loud: 0.95, string: i, order: i })));

/** For the bass: R is the string that everybody dances to, r the same but short, and O its octave, snapped off the neck. */
export const growls = (text, at, root, longest = 0.75) => rhythm(text, at).map((hit, i) => ({
  at: hit.at, long: hit.sign === "r" ? 0.16 : Math.min(hit.gap, longest) * 0.82, pitch: root + (hit.sign === "O" ? 12 : 0), loud: hit.sign === "r" ? 0.74 : 1, open: [0.45, 0.7, 1, 0.6][i % 4],
}));

/** For the church: a chord it holds. Hardly anybody gets to hear one whole. */
export const held = (at, { bass, notes }, beats) => [bass + 12, ...notes, notes[0] + 12].map(pitch => ({ at, long: beats * 0.995, pitch, loud: 0.9 }));

/**
 * How the chord that's held from `start` is cut up, a letter for every sixteenth: X is its first moment, x the one that would be
 * next, m its middle, b backwards into the next beat, t two halves of a sixteenth, and H is left alone until the next letter.
 * `shift` is how far away the cut comes from, in beats.
 */
export const carved = (text, start) => rhythm(text, start).flatMap(({ at, sign, gap }) => {
  const from = start + 0.01, piece = { piece: true, long: sign === "H" ? gap * 0.97 : 0.235, back: sign === "b", loud: "XH".includes(sign) ? 1 : 0.8 }, off = (when, where) => ({ at: when, shift: where - when });
  return sign === "t" ? [{ ...piece, ...off(at, from), long: 0.105 }, { ...piece, ...off(at + 0.125, from), long: 0.105, loud: 0.7 }] : [{ ...piece, ...off(at, from + ({ X: 0, H: 0, m: 1 }[sign] ?? 0.25)) }];
});

/** An organ, strings, a wall of saws and a choir, all on the same chords and all through the same knife. */
function church(random, notes, seconds) {
  const whole = notes.filter(note => !note.piece), out = [0, 1].map(() => new Float64Array(Math.round(seconds * RATE)));
  for (const [sound, db] of [[pipes(random, whole, seconds), -1], [strings(random, whole, seconds, { attack: 0.02 }), 0], [stack(random, whole, seconds, { apart: 18 }), -2], [choir(random, whole, seconds, { attack: 0.03 }), -2]]) {
    const loud = Math.sqrt(sound[0].reduce((sum, x) => sum + x * x, 0) / sound[0].length);
    sound.forEach((side, i) => add(out[i], side, 0, level(db - 18) / loud));
  }
  const cuts = notes.filter(note => note.piece).map(note => ({ ...note, from: note.at + note.shift * BEAT }));
  return each(chop(crush(out, { bits: 12 }), cuts, seconds), side => drive(filter(side, "high", 240), 2.6, 0.12));
}

/** The cuts that are marked with `opens` are behind a filter, which opens up while they play. */
const opening = play => (random, notes, seconds) => {
  const sound = play(random, notes, seconds), some = notes.filter(note => note.opens);
  if (!some.length) return sound;
  const from = some[0].at - 0.01, to = some.at(-1).at + some.at(-1).long, behind = knob(sound, t => 380 * 24 ** clamp((t - from) / (to - from), 0, 1), () => 0.45);
  return sound.map((side, ear) => side.map((x, i) => i >= from * RATE && i < to * RATE ? behind[ear][i] : x));
};

/** Two guitars: one leads, and the other keeps it company with the notes that are marked as `second`. */
function twins(random, notes, seconds) {
  const strings = { gain: 24.5, mids: 2, scoop: 1.3, tight: 420, shake: 54, rate: 5.3, later: 0.15, high: 0.41, at: 0.076, pickup: 0.29, long: 7 };
  const [first, other] = [false, true].map(second => solo(random, notes.filter(note => !!note.second === second), seconds, strings));
  return [first.map((x, i) => x + 0.26 * other[i]), other.map((x, i) => 0.65 * x + 0.4 * first[i])];
}

const horns = settings => (random, notes, seconds) => brass(random, notes, seconds, settings);

export const PLAYERS = {
  drums: { level: -14, hall: -24, play: (random, notes, seconds) => crush(drummer(random, machine(random, { kick: { low: 54, high: 260, push: 5, click: 1, tau: 0.07 }, clap: { shut: 0.21, room: 1.1, low: 175 }, cymbals: {} }), notes, seconds, { loose: 0, trim: { hat: -2 } }), { bits: 11, rate: 30000, top: 13000 }) },
  dirt: { level: -15.5, pump: { depth: 0.62, hold: 0.025, back: 0.15 }, eq: [[250, -1.5, 0.9]], play: (random, notes, seconds) => both(growl(random, notes, seconds, { gain: 24, bite: 4200, slap: 1.2, top: 7000 })) },
  pieces: { level: -15, hall: -17, pump: { depth: 0.65, hold: 0.02, back: 0.15 }, eq: [[850, -3, 0.8], [3100, 4, 0.7]], play: opening(church) },
  march: { level: -25, hall: -13, eq: [[420, -3, 1]], play: (random, notes, seconds) => parade(random, notes, seconds, { players: 5 }) },
  guitars: { level: -19, hall: -22, pump: { depth: 0.22, hold: 0.01, back: 0.12 }, eq: [[90, -3, 1], [220, 2, 0.7], [900, -3, 0.7]], play: (random, notes, seconds) => riff(random, notes, seconds) },
  trumpets: { level: -13.5, hall: -12, echo: -21, eq: [[1000, -2.5, 0.7], [3000, 3.5, 0.7]], play: horns({ players: 4, bright: 3800 }) },
  french: { level: -17.5, hall: -9, eq: [[1100, -2, 0.7]], play: horns({ players: 4, bell: 700, bright: 1500, attack: 0.024, spread: 0.6, where: -0.2 }) },
  seconds: { level: -18.5, hall: -11, play: horns({ players: 3, bright: 2400, spread: 0.8 }) },
  horns: { level: -18, hall: -12, eq: [[330, -2, 0.9]], play: horns({ players: 3, bell: 560, bright: 1700, spread: 0.7 }) },
  twins: { level: -14, hall: -10, echo: -16, bow: -4, play: twins },
  choir: { level: -15, hall: -8, eq: [[800, -3, 0.8]], play: (random, notes, seconds) => choir(random, notes, seconds) },
  shouts: { level: -15, hall: -6, play: (random, notes, seconds) => crowd(random, notes, seconds) },
};
