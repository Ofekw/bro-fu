// The song of the menus: the same tune and the same chords as in a match, but nobody has drawn yet. A stranger whistles it over a
// guitar that gallops, and a robot who knows what this game is called sings the chant. Then only he and his horse are left, until
// a fuzzy guitar takes over at the top. The trumpets are for the match. All of them get stuck like an old record, on one note of
// the tune in every bar, and twice the whole band does.
import { TAU, add, blank, ring, tilt } from "../../dsp.mjs";
import { amp, drummer, guitar, lead, sweep } from "../band.mjs";
import { both, each, glue, tremble } from "../desk.mjs";
import { crush, flatten, growl, machine, robot, solo } from "../electro.mjs";
import { PLAYERS, carved, growls, held } from "../players.mjs";
import { grid, line, rhythm } from "../score.mjs";
import { BEAT, BELOW, CHORDS, TEMPO, TUNE } from "../theme.mjs";

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
/** A line of text for every bar, with the beat it starts on and its chord. */
const bars = (texts, play) => texts.flatMap((text, bar) => play(text, bar * 4, CHORDS[bar], bar));
/** Where somebody gets stuck in one moment: [at, from, long, loud], in beats. */
const stuck = (from, at, text) => rhythm(text, at, 0.125).map(({ at, gap, loud }) => [at, from, gap, loud]);
/** The same note twice, half as long each, on this beat of these bars. */
const twice = (bars, beat) => bars.map(bar => [bar * 4 + beat + 0.25, bar * 4 + beat, 0.25]);
const LIPS = 0.06; // A word starts this long before its beat.

const chant = note => (note.at >= 16 && note.at < 28) || (note.at >= 48 && note.at < 52);

/** Somebody whistling never quite lets go of a note, so neighbours slide into each other. */
const whistled = notes => up(notes, 12).map((note, i, all) => {
  const last = all[i - 1];
  return { ...note, slide: !!last && note.at - last.at - last.long < 0.01 && Math.abs(note.pitch - last.pitch) < 5, loud: note.long > 0.6 ? 0.9 : 0.76 };
});
const whistle = whistled(TUNE.filter(note => !chant(note)));
/** When the tune comes back, somebody whistles along. */
const friend = whistled(BELOW.filter(note => (note.at >= 8 && note.at < 16) || (note.at >= 40 && note.at < 48) || (note.at >= 56 && note.at < 63)));

/** The fuzzy guitar has the tune where the sun comes out, and from the build-up to the end. */
const fuzz = TUNE.filter(note => note.at === 28 || (note.at >= 52 && note.at < 63)).map(note => ({ ...note, loud: 0.95 }));

const robots = TUNE.filter(chant).map((note, i) => ({ ...note, long: note.long * (i % 2 ? 0.8 : 0.72), loud: 0.95, say: i % 2 ? "fu" : "bro" }));

/** The gallop: R is a string that rings, F and O the ones above it, and m the same string under the palm of a hand. */
const ROOTS = [40, 50, 43, 45, 52, 48, 50, 52, 48, 43, 45, 43, 50, 40, 45, 47];
const gallop = (text, at, root) => rhythm(text, at).map(({ at, sign, gap }) => sign === "m"
  ? { at, long: 0.2, pitch: root, loud: 0.6, string: 0, mute: 0.88 }
  : { at, long: Math.min(gap, 2) * 0.95, pitch: root + { R: 0, F: 7, O: 12, T: 19 }[sign], loud: 0.92, string: { R: 0, F: 1, O: 2, T: 3 }[sign] });
const strummed = (at, root, minor, beats) => [0, 7, 12, minor ? 15 : 16, 19, 24].map((steps, order) => ({ at, long: beats * 0.97, pitch: root + steps, loud: 0.8, string: order, order }));
const twang = bars([
  "R.mmF.mmO.mmF.mm", "R.mmF.mmO.mmF.mm", "R.mmF.mmO.mmF.mm", "R.mmF.mmO.mmF.mm", "............O.F.", "............O.F.", "................", "R...............",
  "S.......S.......", "S.......S.......", "S.......S.......", "S...............", "................", "R.mmF.mmO.mmFmOm", "S.......S.......", "R...R...R.......",
], (text, at, _, bar) => text.includes("S")
  ? rhythm(text, at).flatMap(hit => strummed(hit.at, ROOTS[bar], [10, 14].includes(bar), hit.gap))
  : gallop(text, at, ROOTS[bar]));

const beat = [
  ...grid({
    kick: `X...X...X...X...|X...X...X...X..x|X...X...X...X...|X...X...X...X...|X...X...X...X...|X...X...X...X...|X...X...X.......|X...X...X...X...
           X...............|X...............|X...............|X...............|X...X...X.......|X...X...X.X.X.X.|X...X...X...X..x|X...X...X.......`,
    clap: `....X.......X...|....X.......X...|....X.......X...|....X.......X...|....X.......X...|....X.......X...|....X...........|....X.......X...
           ................|................|................|................|....X...........|x...x...x.x.xxxx|....X.......X...|X...X...X.......`,
    rim: `................|................|................|................|................|................|................|................
          x.-ox.-ox.-ox.-o|x.-ox.-ox.-ox.-o|x.-ox.-ox.-ox.-o|x.-ox.-o........|................|................|................|................`,
    hat: `x.-.x.-.x.-.x.-.|x.-.x.-.x.-.x.-.|x.-.x.-.x.-.x.-.|x.-.x.-.x.-.x.-.|x.-.x.-.x.-.x.-.|x.-.x.-.x.-.x.-.|x.-.x.-.x.-.....|x.-.x.-.x.-.....
          ................|................|................|................|................|xxxxxxxxxxxx....|x.-.x.-.x.-.x.-.|................`,
    open: `..x...x...x...x.|..x...x...x...x.|..x...x...x...x.|..x...x...x...x.|..x...x...x...x.|..x...x...x...x.|..x...x...x.....|..x...x...x.....
           ................|................|................|................|................|................|..x...x...x...x.|................`,
    shaker: `................|................|................|................|-o-x-o-x-o-x-o-x|-o-x-o-x-o-x-o-x|-o-x-o-x-o-x....|................
             ................|................|................|................|................|................|-o-x-o-x-o-x-o-x|................`,
    crash: `X...............|................|................|................|x...............|................|................|X...............
            x...............|................|................|................|................|................|X...............|................`,
  }),
];

const bass = bars([
  "R..r..O.r..r..O.", "R..r..O.r..r..O.", "R..r..O.r..r..O.", "R..r..O.r..r..O.", "R..R..R.R.R.R...", "R..R..R.R.R.R...", "R..R..R.R.R.....", "R..r..O.r..r....",
  "R...........r.O.", "R...........r.O.", "R...........r.O.", "R...........", "R..R..R.R.R.....", "rrrrrrrrrrrrrrrr", "R..r..O.r..r..O.", "R...R...R.......",
], (text, at, { bass: root }, bar) => growls(text, at, root - 12, bar >= 8 && bar < 12 ? 2.6 : 0.75));

const church = [
  ...CHORDS.flatMap((chord, bar) => held(bar * 4, chord, 4)),
  ...bars([
    "X..x..x.X..x..x.", "X..x..x.X..x.xtt", "X..x..x.X..x..x.", "X..x..x.X..x..x.", "..............bb", "..............bb", "..............bb", "H...............",
    "X.x.xx.x.x.xx.x.", "X.x.xx.x.x.xx.x.", "X.x.xx.x.x.xx.x.", "X.x.xx.x.x......", "................", "XxXxXxXxXxXxXxXx", "H...............", "X...X...X..bbbb.",
  ], (text, at) => carved(text, at)),
];

const sings = (at, { notes }, long, loud = 0.95) => [...notes, notes[0] + 12].map(pitch => ({ at, long, pitch, loud }));
const choir = [...sings(28, CHORDS[7], 3.4), ...sings(52, CHORDS[13], 3.88, 0.75), ...sings(56, CHORDS[14], 3.88), { at: 56, long: 3.88, pitch: 76, loud: 0.95 }, ...sings(60, CHORDS[15], 2.2)];

/** The bell of a chapel far away. Its tubes ring in fifths and octaves around the note you hear, not on it. */
const bells = line("E5*4 -*12 | B4*4 -*8 | E5*4 | E5*4 D5*4 C5*4 B4*4 | -*4 E5*4 E5*4 B4*4", { fills: 64, loud: 0.8 });
const tubes = (random, notes, seconds) => {
  const out = blank(seconds);
  for (const { at, pitch, loud } of notes) {
    const hz = 440 * 2 ** ((pitch - 69) / 12);
    add(out, ring(4.2, [[0.617, 2.6, 0.25], [1.21, 2.2, 0.3], [2, 1.7, 0.8], [3, 1.3, 0.75], [4.17, 0.9, 0.55], [5.56, 0.5, 0.35], [7.14, 0.3, 0.22]].map(([times, tau, gain]) => [hz * times / 2 * random.between(0.999, 1.001), tau, gain, random() * TAU])), at, loud);
  }
  return out;
};

/** How much quieter somebody is while the stranger rides on alone, and how much louder at the top. */
const arc = (alone, top = 0) => beat => beat >= 32 && beat < 48 ? alone : beat >= 56 && beat < 63 ? top : 0;

/** Whoever has the tune is in front of the church. */
const behind = beat => arc(-5)(beat) - (beat >= 28 && beat < 32 ? 3.5 : beat >= 54 && beat < 63 ? 2 : 0);

/** One of the two who whistle: a thin tone, and a lot of breath. */
const lips = (random, notes, seconds) => both(lead(random, notes, seconds, { wave: [1, 0, 0], open: 4200, pluck: 600, ring: 0, breath: 0.4, glide: 0.024, attack: 0.02, release: 0.06, sustain: 0.95, shake: 24, rate: 5.7, later: 0.2, wander: 7 }));

const scores = { drums: beat, bass, church, twang, whistle, friend, fuzz, robots, choir, bells, rise: [{ at: 52, long: 4, loud: 1 }] };
const parts = {
  drums: {
    level: -15.5, hall: -24, eq: [[48, -4, 0.9], [105, 3.5, 0.8]], ride: arc(-3, 0.5), cuts: stuck(44, 46, "X.X.XXXX"), // The horse stumbles.
    play: (random, notes, seconds) => crush(drummer(random, machine(random, { kick: { low: 56, high: 240, push: 3.4, click: 0.7, tau: 0.075 }, clap: { shut: 0.2, room: 0.9, low: 180 } }), notes, seconds, { loose: 0, trim: { hat: -4, open: -2, shaker: -5, crash: -3, rim: 3 } }), { bits: 12, rate: 32000, top: 13500 }),
  },
  bass: { level: -17, eq: [[46, -6, 0.8], [130, 4, 0.8], [330, 2.5, 0.8]], ride: arc(-6, 1), pump: { depth: 0.6, hold: 0.025, back: 0.15 }, play: (random, notes, seconds) => both(growl(random, notes, seconds, { gain: 17, bite: 3000, slap: 1, top: 5600 })) },
  church: {
    ...PLAYERS.pieces, level: -18, ride: behind,
    opens: beat => beat < 28 ? 520 * 3.4 ** (beat / 28) : beat < 32 ? 8500 : beat < 48 ? 700 * 2 ** ((beat - 32) / 16) : beat < 56 ? 900 * 10 ** ((beat - 48) / 8) : 9000,
  },
  twang: {
    level: -16.5, hall: -16, echo: -21, eq: [[170, 3, 0.7]], ride: arc(-4), pump: { depth: 0.2, hold: 0.01, back: 0.12 },
    play: (random, notes, seconds) => { // Two people play it, one on each side.
      const take = () => amp(guitar(random, notes, seconds, { at: random.between(0.07, 0.09), pickup: 0.13, long: 2.6, high: 0.3, loose: 0.003, strum: 0.014 }), { push: 1.5, chime: 6 });
      return tremble([take(), take()], 4 / BEAT, 0.5);
    },
  },
  whistle: {
    level: -17.5, hall: -7, echo: -13, ride: beat => beat < 16 ? 1.5 : 0, cuts: twice([0, 1, 2, 3, 14], 2), play: lips,
  },
  friend: { level: -23, hall: -6, echo: -15, ride: arc(-2), cuts: twice([2, 3, 14], 2), play: (random, notes, seconds) => { const [whistled] = lips(random, notes, seconds); return [whistled.map(x => 0.6 * x), whistled]; } },
  fuzz: { ...PLAYERS.twins, level: -12, hall: -11, ride: arc(0, 1), cuts: twice([14], 2), play: (random, notes, seconds) => both(solo(random, notes, seconds, { gain: 25, mids: 3, scoop: 1.3, tight: 380, shake: 46, rate: 5.4, later: 0.15, long: 7, high: 0.45, at: 0.08, pickup: 0.28 })) },
  robots: {
    level: -12.5, hall: -16, echo: -18,
    cuts: [...stuck(16 - LIPS, 15 - LIPS, "X.X.XXXX"), ...twice([4, 5, 6], 2.5 - LIPS), ...stuck(27 - LIPS, 27 - LIPS, "X.X.XXXX")],
    play: (random, notes, seconds) => robot(random, notes, seconds, { under: [[0, 1], [-12, 0.6], [7, 0.18]], apart: 9, push: 2 }),
  },
  choir: { ...PLAYERS.choir, level: -18 },
  bells: { level: -21.5, hall: -6, play: (random, notes, seconds) => both(tubes(random, notes, seconds)) },
  rise: { level: -19, hall: -14, play: (random, notes, seconds) => sweep(random, notes, seconds, { from: 500, to: 9000, narrow: 1.1 }) },
};

export default {
  title: "Menu", tempo: TEMPO, beats: 64,
  hall: { seconds: 2.6, size: 1.3, dark: 4600, low: 190, before: 0.024 }, echo: { beats: 0.75, back: 0.36, dark: 3000, thin: 350 }, master: { loud: -14, low: 0.6, air: 1.3 },
  finish: sound => flatten(glue(each(sound, side => tilt(tilt(side, "peak", 160, 3, 0.6), "peak", 1250, -3, 0.8)), { threshold: -13, ratio: 2, attack: 0.015, release: 0.12 }), 0.72),
  cuts: [...stuck(7.5, 7.5, "XXXX"), ...stuck(55, 55, "X.X.XXXX")],
  parts: Object.fromEntries(Object.entries(scores).map(([name, notes]) => [name, { ...parts[name], notes }])),
};
