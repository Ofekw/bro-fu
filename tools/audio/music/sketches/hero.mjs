// Sketch A: an action hero walks towards the camera. Brass, choir and galloping guitars over a marching band and a drum machine.
import { drummer } from "../band.mjs";
import { both } from "../desk.mjs";
import { brass, choir, crowd, growl, machine, parade, riff, solo } from "../electro.mjs";
import { grid } from "../score.mjs";
import { BELOW, CHORDS, FANFARE, FANFARE_BELOW, FORM, ROAD, TEMPO, TUNE, filmed, rhythm, sung } from "../theme.mjs";

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
const bars = make => ROAD.flatMap(([at, chord, beats]) => make(chord, at, beats));
const CHANT = at => at >= 16 && at < 28; // The three bars where everybody plays 3+3+2.

const GALLOP = "S.mm m.mm S.mm m.mm", STAMP = "S..S ..S. S.S. S.mm";

/** The guitars gallop on one string and stamp whole chords on the accents. */
const guitars = bars((chord, at, beats) => {
  const root = chord.bass; // Over a bass that isn't the chord's own root, the stamps are on the root.
  const top = at === 4 || at === FORM.again + 4 ? 50 : at === 16 ? 52 : root;
  const text = at === FORM.intro ? "S.mm m.mm m.mm ...." : at === 28 ? "S... .... .... ...." : at === FORM.end ? "S..." : at >= FORM.fanfare + 4 ? "S..S ..S. S... ...." : CHANT(at) ? STAMP : GALLOP;
  return rhythm(text, at).filter(hit => hit.at < at + beats).flatMap(hit => hit.sign === "m"
    ? [{ at: hit.at, long: 0.22, pitch: root, loud: 0.66, string: 0, mute: 0.92 }]
    : [0, 7, 12].map((steps, i) => ({ at: hit.at, long: at === 28 ? 2.9 : at === FORM.end ? 4 : Math.min(hit.gap, 1.6) * 0.92, pitch: top + steps, loud: 0.95, string: i, order: i })));
});

const low = bars((chord, at, beats) => {
  const text = at === 28 ? "X... .... .... ...." : at === FORM.end ? "X..." : at >= FORM.fanfare + 4 ? "X..X ..X. X... ...." : "X.xo X.xo X.xo X.xo";
  return rhythm(text, at).filter(hit => hit.at < at + beats).map(hit => ({
    at: hit.at, long: at === 28 ? 2.6 : at === FORM.end ? 3.5 : Math.min(hit.gap, 1.4) * 0.86, pitch: chord.bass - 12 + (hit.sign === "x" ? 12 : 0), loud: hit.loud, open: hit.sign === "X" ? 0.55 : 0.8,
  }));
});

/** In the chant everybody plays short, so that there's room for a HEY! after the last note of each bar. */
export const clipped = notes => notes.map(note => CHANT(note.at) ? { ...note, long: note.long * ((note.at % 4) === 3 ? 0.42 : 0.62) } : note);

/** The trumpets tell the story once. The second time they leave it to the guitars and only punch along, and then they bring it home. */
const calls = [0, 1].flatMap(bar => rhythm("X..X ..X. .... ....", FORM.again + bar * 4).flatMap(hit => CHORDS[bar].notes.map(pitch => ({ at: hit.at, long: 0.42, pitch: pitch + 12, loud: 0.7 }))));
const trumpets = [...clipped(sung(TUNE, FANFARE)).filter(note => note.at < 31 || note.at >= FORM.fanfare), ...calls];
const seconds = clipped(sung(BELOW, FANFARE_BELOW)).filter(note => (note.at > 15.9 && note.at < 31) || note.at >= FORM.fanfare);

/** The trombones wait for the chant, and from then on they're in the middle of it. */
const horns = bars((chord, at, beats) => {
  const notes = [chord.bass, ...chord.notes.slice(0, 2)], stabs = (text, short) => rhythm(text, at).flatMap(hit => notes.map(pitch => ({ at: hit.at, long: Math.min(hit.gap, 1.9) * short, pitch, loud: 0.95 })));
  if (at < 12) return [];
  if (at === 12) return notes.map(pitch => ({ at: 14, long: 1.9, pitch, loud: 0.85 }));
  if (CHANT(at)) return stabs("X..X ..X. X.X. X...", 0.5);
  if (at === FORM.again || at === FORM.again + 4) return stabs("X..X ..X. .... ....", 0.3);
  if (at === FORM.fanfare + 4) return stabs("X..X ..X. X... ....", 0.85);
  return notes.map(pitch => ({ at, long: at === 28 ? 2.7 : at === FORM.end ? 3.6 : beats * 0.94, pitch, loud: 0.8 }));
});

const people = bars((chord, at, beats) => at < 28 && at !== FORM.intro ? [] : [...chord.notes, chord.notes[0] + 12].map(pitch => ({
  at, long: at === 28 ? 2.8 : at === FORM.end ? 3.8 : beats * 0.97, pitch, loud: at === FORM.intro ? 0.6 : 0.95,
})));

const shouts = [[19.5, 0.9], [23.5, 0.95], [27.5, 1], [FORM.again + 3, 0.9], [FORM.again + 7, 0.95], [FORM.fanfare + 3.5, 0.9], [FORM.end, 1]]
  .map(([at, loud]) => ({ at, long: 0.6, pitch: 60, loud }));

const beat = (at, extra = {}) => grid({ kick: "X...X...X...X...", clap: "....X.......X...", open: "..x...x...x...x.", hat: "x.-ox.-ox.-ox.-o", ...extra }, { at });
const drums = [
  ...grid({ kick: "X...X...X.......", hat: "x.x.x.x.x.x....." }, { at: FORM.intro }),
  ...[0, 1, 2, 3].flatMap(bar => beat(bar * 4, bar % 2 ? { kick: "X...X...X...X.xx" } : {})),
  ...[4, 5].flatMap(bar => beat(bar * 4, { tom1: "X..X..X.........", tom2: "............x.x." })),
  ...grid({ kick: "X...X...X...X...", clap: "x...x...x.x.xxxx", tom1: "X..X..X...x.x...", hat: "xxxxxxxxxxxxxxxx" }, { at: 24 }),
  ...grid({ kick: "X...", tom1: "X...", clap: "X..." }, { at: 28 }), ...grid({ tom3: "xx......", tom2: "..xx....", tom1: "....XX.." }, { at: 30.75, step: 0.125 }),
  ...beat(FORM.again, { ride: "x...x...x...x..." }), ...beat(FORM.again + 4, { ride: "x...x...x...x...", kick: "X...X...X...X.xx" }),
  ...beat(FORM.fanfare, { ride: "x...x...x...x...", tom1: "X..............." }), ...grid({ kick: "X..X..X.X...X...", clap: "X..X..X.X...xxXX", tom1: "X..X..X.X......." }, { at: FORM.fanfare + 4 }),
  ...grid({ kick: "X", tom1: "X", clap: "X" }, { at: FORM.end }),
  ...[0, 7, 16, 18, 28, FORM.again, FORM.fanfare, FORM.fanfare + 4, FORM.end].map(at => ({ at, long: 0.25, drum: "crash", loud: at === 7 || at === 18 ? 0.7 : 0.95 })),
];

const march = [
  ...grid({ snare: "-.-o-.o-oxoxxx.." }, { at: FORM.intro }),
  ...[0, 2].flatMap(bar => grid({ snare: "X.ooX.ooX.oox.X. X.ooX.ooXoxoXxXx" }, { at: bar * 4 })),
  ...[4, 5].flatMap(bar => grid({ snare: "X.oX.oX.X.X.Xoxo" }, { at: bar * 4 })), ...grid({ snare: "o.oxo.oxoxoxxxxxxxXxXXXX" }, { at: 24, step: 1 / 6 }),
  ...grid({ snare: "--ooooxx" }, { at: 30.75, step: 0.125 }), ...[0, 1].flatMap(bar => grid({ snare: "X.ooX.ooXoxoXxXx" }, { at: FORM.again + bar * 4 })),
  ...grid({ snare: "X.ooX.ooXoxoXxXx X..X..X.X.--ooxX" }, { at: FORM.fanfare }), ...grid({ snare: "X" }, { at: FORM.end }),
];

const TWINS = { gain: 24.5, mids: 2, scoop: 1.3, tight: 420, shake: 54, rate: 5.3, later: 0.15, high: 0.41, at: 0.076, pickup: 0.29, long: 7 };

export default {
  title: "Hero", tempo: TEMPO, beats: FORM.end - FORM.intro + 4, tail: 1.2,
  hall: { seconds: 2.1, size: 1.1, dark: 5200, low: 180, before: 0.018 },
  echo: { beats: 0.75, back: 0.3, dark: 3200, thin: 350 },
  master: { loud: -14, low: 0.5, air: 1 },
  // Kills: from where the band stutters and until when, in beats from GO. `cuts` are [until, how long each piece is, where it was cut from].
  stutters: [
    { until: 7, cuts: [[7, 0.25, 6.5]] },
    { until: 18, cuts: [[17.5, 0.25, 17], [18, 0.125, 17]] },
    { until: FORM.fanfare, rise: 1.5, cuts: [[38, 0.25, 36], [39, 0.125, 36], [39.75, 0.0625, 36]] },
  ],
  parts: {
    drums: { level: -14.5, hall: -20, notes: filmed(drums), eq: [[62, 1.5, 0.9]], play: (random, notes, seconds) => drummer(random, machine(random, { kick: { low: 52, push: 3, click: 0.8 }, clap: { shut: 0.19, room: 0.8 }, cymbals: { toms: [66, 88, 118] } }), notes, seconds, { loose: 0 }) },
    march: { level: -22, hall: -13, notes: filmed(march), eq: [[420, -3, 1]], play: (random, notes, seconds) => parade(random, notes, seconds, { players: 5 }) },
    low: { level: -19, notes: filmed(low), pump: { depth: 0.55, hold: 0.02, back: 0.16 }, eq: [[240, -2, 1]], play: (random, notes, seconds) => both(growl(random, notes, seconds, { deep: 0.7, slap: 0.6, gain: 12, bite: 3000 })) },
    guitars: { level: -17.5, hall: -22, notes: filmed(guitars), pump: { depth: 0.22, hold: 0.01, back: 0.12 }, eq: [[90, -3, 1], [220, 2, 0.7], [900, -3, 0.7]], play: (random, notes, seconds) => riff(random, notes, seconds) },
    trumpets: { level: -15.5, hall: -12, echo: -21, notes: filmed(trumpets), eq: [[1000, -2.5, 0.7], [3000, 3.5, 0.7]], play: (random, notes, seconds) => brass(random, notes, seconds, { players: 4, bright: 3800 }) },
    french: { level: -19, hall: -9, notes: filmed(up(clipped(sung(TUNE, FANFARE)), -12)), eq: [[1100, -2, 0.7]], play: (random, notes, seconds) => brass(random, notes, seconds, { players: 4, bell: 700, bright: 1500, attack: 0.024, spread: 0.6, where: -0.2 }) },
    seconds: { level: -20, hall: -11, notes: filmed(seconds), play: (random, notes, seconds) => brass(random, notes, seconds, { players: 3, bright: 2400, spread: 0.8 }) },
    horns: { level: -19.5, hall: -12, notes: filmed(horns), eq: [[330, -2, 0.9]], play: (random, notes, seconds) => brass(random, notes, seconds, { players: 3, bell: 560, bright: 1700, spread: 0.7 }) },
    choir: { level: -16.5, hall: -8, notes: filmed(people), eq: [[800, -3, 0.8]], play: (random, notes, seconds) => choir(random, notes, seconds) },
    shouts: { level: -15, hall: -6, notes: filmed(shouts), play: (random, notes, seconds) => crowd(random, notes, seconds) },
    twins: { level: -14, hall: -10, echo: -16, ride: beat => beat >= FORM.fanfare - FORM.intro ? -4 : 0, notes: filmed([...sung(TUNE, FANFARE).filter(note => note.at > 31), ...sung(BELOW, FANFARE_BELOW).filter(note => note.at > 31).map(note => ({ ...note, second: true }))]),
      play: (random, notes, seconds) => {
        const [first, other] = [false, true].map(second => solo(random, notes.filter(note => !!note.second === second), seconds, TWINS));
        return [first.map((x, i) => x + 0.26 * other[i]), other.map((x, i) => 0.65 * x + 0.4 * first[i])]; // One leads and the other keeps it company.
      } },
  },
};
