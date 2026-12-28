// Sketch C: a church, a chainsaw and a dance floor. The bass does the talking, and everything else gets cut to pieces.
import { drummer, sweep } from "../band.mjs";
import { both, each, glue } from "../desk.mjs";
import { choir, chop, crush, flatten, growl, machine, pipes, solo, stack, strings } from "../electro.mjs";
import { RATE, add, drive, filter, level, seeded } from "../../dsp.mjs";
import { grid } from "../score.mjs";
import { BEAT, FANFARE, FORM, ROAD, TEMPO, TUNE, filmed, rhythm, sung } from "../theme.mjs";

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
const cut = (text, at, beats) => rhythm(text, at).filter(hit => hit.at < at + beats);

/** R is the string that everybody dances to, r the same but short, and O its octave, snapped off the neck. */
const DIRT = ["R..rR.O.r.RO.rO.", "R..rR.O.r.R.OrOO"];
const dirt = ROAD.flatMap(([at, chord, beats]) => {
  const text = at === 28 ? "R..............." : at === FORM.end ? "R..." : at === FORM.intro ? "R..rR.O.r......." : at >= FORM.fanfare + 4 ? "R..R..R.R.rO.OrO" : at === 24 ? "R.rOR.rORrOORrOO" : DIRT[Math.floor(at / 4) % 2];
  return cut(text, at, beats).map((hit, i) => ({
    at: hit.at, long: at === 28 ? 1.4 : at === FORM.end ? 3 : hit.sign === "r" ? 0.16 : Math.min(hit.gap, 0.75) * 0.82, pitch: chord.bass - 12 + (hit.sign === "O" ? 12 : 0), loud: hit.sign === "r" ? 0.74 : 1, open: [0.45, 0.7, 1, 0.6][i % 4] }));
});

/** The church: whole chords, held. Nobody gets to hear them in one piece. */
const mass = ROAD.flatMap(([at, chord, beats]) => [chord.bass + 12, ...chord.notes, chord.notes[0] + 12].map(pitch => ({ at, long: beats * 0.995, pitch, loud: 0.9 })));

/**
 * How the church is cut up, a letter for every sixteenth: X its first moment, x the one that would be next, m the middle of
 * the chord, b backwards into the next beat, and t two halves of a sixteenth.
 */
export const KNIFE = { 0: "X.xX.xXX.xm.X.bb", 1: "X.xX.xX.ttX.xXtt", 2: "X.xX.xXX.xm.Xmbb", 3: "X..X..X.ttttttt.", 4: "X..X..X.X.X.X.tt", 5: "X..X..X.X.X.X.tt", 6: "X..X..X.X.X.tttt" };
const pieces = ROAD.flatMap(([at, , beats]) => {
  if (at === 28 || at === FORM.end) return [{ at, from: at, long: at === 28 ? 1.4 : 3.2 }];
  const text = at === FORM.intro ? "X.xX.xX........." : at >= FORM.fanfare + 4 ? "X..X..X.X.ttttt." : KNIFE[(at / 4) % 8] ?? KNIFE[0];
  return cut(text, at, beats).flatMap(({ at: when, sign }, i) => {
    const from = at + 0.01, piece = { at: when, from: sign === "X" ? from : sign === "m" ? from + Math.min(1, beats / 2) : from + 0.25, long: 0.235, back: sign === "b", loud: sign === "X" ? 1 : 0.8 };
    return sign === "t" ? [{ ...piece, from, long: 0.105 }, { ...piece, from, at: when + 0.125, long: 0.105, loud: 0.7 }] : [piece];
  });
});

/** The choir watches for four bars, joins the chant, and takes the tune over when it comes back. */
const people = [
  ...ROAD.flatMap(([at, chord, beats]) => {
    const notes = [...chord.notes, chord.notes[0] + 12, chord.notes[2] + 12], say = "ah";
    if (at < 0 || (at >= FORM.again && at < FORM.end)) return [];
    if (at >= 16 && at < 28) return rhythm("X..X..X.X.X.X...", at).flatMap(hit => notes.map(pitch => ({ at: hit.at, long: Math.min(hit.gap, 0.75) * 0.6, pitch, loud: 1, say: "oh" })));
    return notes.map(pitch => ({ at, long: at === FORM.end ? 3.6 : at === 28 ? 1.6 : beats * 0.97, pitch, loud: at < 16 ? 0.4 : 1, say }));
  }),
  ...sung(TUNE, FANFARE).filter(note => note.at > 31 && note.at < FORM.end).flatMap(note => [-12, 0, 12].map(steps => ({ ...note, long: note.long * 0.94, pitch: note.pitch + steps, loud: steps > 0 ? 0.7 : 1, say: "ah" }))),
];

/** What an organist does when the drums stop. */
const toccata = [[12, 4], [24, 4], [28, 2], [FORM.fanfare + 6, 2]].flatMap(([at, beats]) => {
  const chord = ROAD.findLast(([from]) => from <= at)[1], [a, b, c] = chord.notes, run = [a + 12, c, b, a, c, b, a, c - 12];
  return Array.from({ length: Math.round(beats * 4) }, (_, i) => ({ at: at + i / 4, long: 0.2, pitch: run[i % 8], loud: i % 4 ? 0.7 : 1 }));
});

const beat = (at, extra = {}) => grid({ kick: "X...X...X...X...", clap: "....X.......X...", hat: "x-x-x-x-x-x-x-x-", open: "..x...x...x...x.", ...extra }, { at });
const drums = [
  ...grid({ kick: "X...X...X.......", hat: "x-x-x-x-x-......" }, { at: FORM.intro }),
  ...beat(0), ...beat(4, { kick: "X...X...X...X..X" }), ...beat(8), ...grid({ kick: "X...X...X.......", clap: "....X....xxxxxx.", hat: "x-x-x-x-........", open: "..x...x........." }, { at: 12 }),
  ...beat(16), ...beat(20, { kick: "X...X...X...X..X" }), ...grid({ kick: "X...X...X.X.X.X.", clap: "x...x...x.x.xxxx", hat: "xxxxxxxxxxxxxxxx" }, { at: 24 }), ...grid({ kick: "X", clap: "X" }, { at: 28 }),
  ...grid({ kick: "x...x...", clap: "..x...xx" }, { at: 31, step: 0.125 }), ...beat(FORM.again, { ride: "x...x...x...x..." }), ...beat(FORM.again + 4, { ride: "x...x...x...x..." }),
  ...beat(FORM.fanfare, { ride: "x...x...x...x..." }), ...grid({ kick: "X..X..X.X.......", clap: "X..X..X.X.xxxxx.", ride: "X..X..X.X......." }, { at: FORM.fanfare + 4 }), ...grid({ kick: "X", clap: "X" }, { at: FORM.end }),
  ...[0, 7, 16, 18, 28, FORM.again, FORM.fanfare, FORM.end].map(at => ({ at, long: 0.25, drum: "crash", loud: at === 7 || at === 18 ? 0.6 : 0.9 })),
];

const SAW = { gain: 30, mids: 2, scoop: 1.3, tight: 420, shake: 54, rate: 5.3, later: 0.15, high: 0.41, at: 0.076, pickup: 0.29, long: 7 };

export default {
  title: "Grind", tempo: TEMPO, beats: FORM.end - FORM.intro + 4, tail: 1.2,
  hall: { seconds: 2.6, size: 1.3, dark: 4600, low: 200, before: 0.02 },
  echo: { beats: 0.5, back: 0.3, dark: 2800, thin: 400 },
  master: { loud: -14, low: 0.6, air: 1.4 },
  stutters: [
    { until: 7, cuts: [[7, 0.125, 6.5]] }, { until: 18, cuts: [[17.5, 0.25, 17], [18, 0.0625, 17]] },
    { until: FORM.fanfare, rise: 2, cuts: [[37.5, 0.25, 36], [38, 0.125, 36], [38.5, 0.25, 36.75], [39, 0.125, 36], [39.5, 0.0625, 36], [39.75, 0.03125, 36]] },
  ],
  finish: sound => flatten(glue(sound.map(side => { const loud = Math.sqrt(side.reduce((sum, x) => sum + x * x, 0) / side.length); return side.map(x => x * 0.22 / loud); }), { threshold: -16, ratio: 3, attack: 0.012, release: 0.1 }), 0.62),
  parts: {
    drums: { level: -14, hall: -24, notes: filmed(drums), play: (random, notes, seconds) => crush(drummer(random, machine(random, { kick: { low: 54, high: 260, push: 5, click: 1, tau: 0.07 }, clap: { shut: 0.21, room: 1.1, low: 175 }, cymbals: {} }), notes, seconds, { loose: 0, trim: { hat: -2 } }), { bits: 11, rate: 30000, top: 13000 }) },
    dirt: { level: -15.5, notes: filmed(dirt), pump: { depth: 0.62, hold: 0.025, back: 0.15 }, eq: [[250, -1.5, 0.9]], play: (random, notes, seconds) => both(growl(random, notes, seconds, { gain: 24, bite: 4200, slap: 1.2, top: 7000 })) },
    pieces: {
      level: -15, hall: -17, ride: beat => beat > 35 && beat < 40.7 ? -1.5 : 0, pump: { depth: 0.65, hold: 0.02, back: 0.15 }, eq: [[850, -3, 0.8], [3100, 4, 0.7]], notes: filmed([...mass, ...pieces.map(piece => ({ ...piece, piece: true }))]),
      play: (random, notes, seconds) => {
        const held = notes.filter(note => !note.piece), out = [0, 1].map(() => new Float64Array(Math.round(seconds * RATE)));
        for (const [sound, db] of [[pipes(random, held, seconds), -1], [strings(random, held, seconds, { attack: 0.02 }), 0], [stack(random, held, seconds, { apart: 18 }), -2], [choir(random, held, seconds, { attack: 0.03 }), -2]]) {
          const loud = Math.sqrt(sound[0].reduce((sum, x) => sum + x * x, 0) / sound[0].length);
          sound.forEach((side, i) => add(out[i], side, 0, level(db - 18) / loud));
        }
        const cuts = notes.filter(note => note.piece).map(note => ({ ...note, from: (note.from - FORM.intro) * BEAT }));
        return each(chop(crush(out, { bits: 12 }), cuts, seconds), side => drive(filter(side, "high", 240), 2.6, 0.12));
      },
    },
    organ: { level: -14.5, hall: -6, ride: beat => beat > 35 && beat < FORM.fanfare - FORM.intro ? -6 : beat >= 20 && beat < 32 ? -1.5 : 0, notes: filmed([...sung(TUNE, FANFARE), ...up(sung(TUNE, FANFARE), -12), ...up(sung(TUNE, FANFARE), 12).map(note => ({ ...note, loud: note.loud * 0.6 }))]), eq: [[2600, 2, 0.8]], play: (random, notes, seconds) => pipes(random, notes, seconds) },
    choir: { level: -13, hall: -8, notes: filmed(people), eq: [[2600, 3, 0.8]], pump: { depth: 0.35, hold: 0.02, back: 0.14 }, play: (random, notes, seconds) => choir(random, notes, seconds) },
    toccata: { level: -15.5, hall: -6, notes: filmed(toccata), play: (random, notes, seconds) => pipes(random, notes, seconds, { spit: 0.3, deep: 0.85, crown: 2, release: 0.13 }) },
    saw: { level: -13, hall: -12, echo: -16, notes: filmed(sung(TUNE, FANFARE).filter(note => note.at > 31)), play: (random, notes, seconds) => [seeded("saw left"), seeded("saw right")].map(hand => solo(hand, notes, seconds, SAW)) },
    air: { level: -26, hall: -12, notes: filmed([{ at: 26, long: 2, loud: 0.7 }, { at: 29.5, long: 2.4, loud: 1 }]), play: (random, notes, seconds) => sweep(random, notes, seconds) },
  },
};
