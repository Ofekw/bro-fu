// Canyon Run: a chase on horseback, with neon on the saddle.
//
// Everything gallops: long, short, long, short, three to the beat. A low guitar has the tune first and
// a whistle takes it over the top, where the chords climb C, D, E as if the canyon had opened out.
import { again, chords, grid, line, pick } from "../score.mjs";
import { closing, trade } from "../closing.mjs";
import { amp, bass, drummer, guitar, kit, lead, musicBox, pad, wind } from "../band.mjs";
import { both, chorus, each, glue, pan, room, send, sing, tremble } from "../desk.mjs";
import { filter, level } from "../../dsp.mjs";

const T = 1 / 3; // One of the three quick notes in a beat.
const SHAPES = { // How the strummed guitar holds it, then the choir's chord.
  "E": ["0 2 2 1 0 0", "E3 B3 E4 G#4"], "D": ["x x 0 2 3 2", "D3 A3 D4 F#4"], "A/C#": ["x 4 2 2 2 0", "C#3 A3 C#4 E4"],
  "F#m7": ["2 4 2 2 2 2", "F#3 A3 C#4 E4"], "B7sus": ["x 2 4 2 5 2", "F#3 A3 B3 E4"], "C": ["x 3 2 0 1 0", "C3 G3 C4 E4"],
};
const RIDE = ["E", "E", "D", "A/C#", "E", "E", "F#m7", "B7sus"], OPEN = ["C", "D", "E", "E", "C", "D", "E", "E"];
const SONG = ["E", "E", "E", "E", ...RIDE, ...OPEN, "E", "E", "E", "E"];
const [DUST, GALLOP, WIDE, HOME] = [0, 4, 12, 20].map(bar => bar * 4);
const over = (from, count, play) => SONG.slice(from / 4, from / 4 + count).flatMap((name, i) => play(name, from + i * 4, i));

const theme = `E3!*3 B3*2 A3 G#3*3 F#3*2 G#3 | E3*6 -*3 B2*3 | F#3!*3 A3*2 F#3 D3*6 | E3*3 C#3*2 B2 C#3*6
  | E3!*3 B3*2 A3 G#3*3 B3*3 | D4!*3 C#4*2 B3 B3*6 | A3!*3 C#4*2 A3 F#3*6 | E3*3 F#3*3 B2*6`;
const twang = [
  ...line("E3*12 | E3*9 B2*3 | E3*12 | E3*3 D3*3 E3*3 B2*3", { at: DUST, step: T, loud: 0.6, fills: 16 }),
  ...line(theme, { at: GALLOP, step: T, loud: 0.8, fills: 32 }),
  ...line(`C3!*3 C3*2 C3 G3*3 E3*3 | D3!*3 D3*2 D3 A3*3 F#3*3 | E3!*3 E3*2 E3 B3*3 G#3*3 | E3*3 B2*3 E3*6
    | C3!*3 C3*2 C3 G3*3 E3*3 | D3!*3 D3*2 D3 A3*3 F#3*3 | E3!*3 G#3*2 A3 B3*6 | D4*3 C#4*2 A3 B3*3 G#3*3`, { at: WIDE, step: T, loud: 0.78, fills: 32 }),
  ...line("E3!*3 B3*2 A3 G#3*3 F#3*2 G#3 | E3*6 -*3 B2*3 | E3!*24", { at: HOME, step: T, loud: 0.72, fills: 16 }),
].map(note => ({ ...note, string: 3 }));

const whistle = [
  ...line("B4*12 | -*12 | -*12 | -*12 | B4*6 E5*6 | D5*3 C#5*2 B4 B4*6 | C#5*12, | B4*6 -*6", { at: GALLOP, step: T, loud: 0.5, fills: 32 }).filter(note => note.at >= GALLOP + 16),
  ...line(`G5!*6 E5*3 G5*3 | A5!*6 F#5*3 A5*3 | B5!*9 G#5*3~ | E5*12
    | G5!*3 A5*3 B5*3 C6*3 | D6!*6 A5*3 F#5*3 | B5*3 D6*2 B5 E6!*6~ | B5*9 -*3`, { at: WIDE, step: T, loud: 0.86, fills: 32 }),
  ...line("-*12 | -*12 | G#5*6 F#5*3 G#5*3~ | E5*12", { at: HOME, step: T, loud: 0.55, fills: 16 }),
];

const strum = [
  ...over(GALLOP, 8, (name, at) => pick(SHAPES[name][0], ". . 123, 4321 . 123, . . 123, 4321 . 123,", { at, step: T, long: 0.3, mute: 0.35, loud: 0.6 })),
  ...over(WIDE, 8, (name, at) => {
    const low = SHAPES[name][0].startsWith("x x") ? "4321" : SHAPES[name][0].startsWith("x") ? "54321" : "654321";
    return pick(SHAPES[name][0], `${low}! . 123, 4321 . 123, ${low} . 123, 4321! . 123,`, { at, step: T, long: 0.62, loud: 0.68 });
  }),
  ...pick(SHAPES.E[0], "654321! . . . . . . . . . . .", { at: HOME, step: T, loud: 0.7 }), ...pick(SHAPES.E[0], "654321! . . . . . . . . . . . . . . . . . . . . . . .", { at: HOME + 8, step: T, loud: 0.6 }),
];

// The bass never stops galloping, but it climbs when the guitar rests and falls when the whistle holds on.
const low = [
  ...line("E1*24 | E1*24", { at: DUST, step: T, loud: 0.5, fills: 16 }),
  ...line(`E1!*2 E1, E1*2 E1, E1*2 E1, B1*2 G#1 | E1!*2 E1, E1*2 G#1 B1*2 B1, C#2!*2 C#2
    | D2!*2 D2, D2*2 D2, F#2!*2 F#2, E2*2 D2 | C#2!*2 C#2, C#2*2 C#2, E2!*2 C#2 B1*2 F#1
    | E1!*2 E1, E1*2 E1, E1*2 E1, B1*2 G#1 | E1!*2 E1, E1*2 G#1 B1!*2 B1, G#1*2 F#1
    | F#1!*2 F#1, F#1*2 F#1, A1!*2 C#2 E2*2 C#2 | B1!*2 B1, B1*2 F#2 A2!*2 F#2 B1*2 B1`, { at: GALLOP, step: T, loud: 0.76, fills: 32 }),
  ...line(`C2!*2 C2, C2*2 E2 G2!*2 E2 C2*2 C#2 | D2!*2 D2, D2*2 F#2 A2!*2 F#2 D2*2 D#2
    | E2!*2 E2, E2*2 G#2 B2!*2 G#2 E2*2 G#2 | B2!*2 A2 G#2*2 F#2 E2!*2 E2, B1*2 B1
    | C2!*2 C2, B1*2 B1, A1*2 A1, G1*2 A1 | D2!*2 D2, D2*2 F#2 A2!*2 F#2 D2*2 D#2
    | E2!*2 E2, E2*2 E2, E2*2 G#2 B2!*2 G#2 | E1!*2 E1, G#1*2 G#1, A1*2 A1, B1*2 B1`, { at: WIDE, step: T, loud: 0.86, fills: 32 }),
  ...line("E1!*2 E1, E1*2 E1, E1*2 E1, B1*2 G#1 | E1!*2 E1, E1*2 G#1 B1*2 B1, G#1*2 F#1 | E1!*24", { at: HOME, step: T, loud: 0.72, fills: 16 }),
];

const hoof = { step: T };
const drums = [
  ...over(DUST, 2, (_, at) => grid({ tom3: "o.-o.-o.-o.-", kick: "o.....o....." }, { at, ...hoof })),
  ...over(DUST + 8, 1, (_, at) => grid({ tom3: "x.ox.ox.ox.o", kick: "x.....x.....", shaker: "o.-o.-o.-o.-" }, { at, ...hoof })),
  ...grid({ tom3: "x.ox.o......", tom2: "......x.xo..", tom1: ".........oxX", kick: "x.....x.....", snare: ".......o..ox" }, { at: DUST + 12, ...hoof }),
  ...over(GALLOP, 8, (_, at, i) => grid(i === 7
    ? { kick: "x.....x.....", snare: "...X..x.xxxX", tom2: ".......x....", tom3: "x.o..o......", shaker: "x.ox.o......" }
    : { kick: "x....ox.....", tom3: "x.ox.ox.ox.o", tom2: i % 4 === 3 ? "........x.xx" : "............", rim: "...x.....x..", snare: "-..-..-..-.-", shaker: "x-ox-ox-ox-o" }, { at, ...hoof })),
  ...over(WIDE, 8, (_, at, i) => grid(i === 7
    ? { kick: "x..x..x..x..", snare: "x.xX.xxxxXXX", tom1: ".x..........", tom2: "....x.......", tom3: "..o..o......" }
    : { kick: "x.ox.ox.ox.o", snare: "...X.-...X.-", clap: "...x.....x..", ride: "x.ox.ox.ox.o", bell: "x..x..x..x..", tom3: i % 4 === 3 ? "......x.ox.x" : "............" }, { at, ...hoof })),
  ...[GALLOP, WIDE, WIDE + 16, HOME].flatMap(at => grid({ crash: "X" }, { at })),
  ...over(HOME, 2, (_, at) => grid({ kick: "x.....x.....", tom3: "x.ox.ox.ox.o", shaker: "o.-o.-o.-o.-" }, { at, ...hoof })),
  ...grid({ kick: "X", tom3: "X", crash: "x" }, { at: HOME + 8 }),
];
const TEMPO = 136;

const TUNED = { kick: 50, snare: 178, toms: [74, 98, 128] };
const close = closing({
  drums: [
    ...again(grid({ snare: "x-ox-ox-ox-o", clap: "...x.....x..", tom2: "x..x..x..x.." }, hoof), 3, 4),
    ...grid({ snare: "x-ox-ox-ox-o", tom3: "x.xx.x......", tom2: "......x.xx..", tom1: "..........xX" }, { at: 12, ...hoof }),
  ],
  pulse: again(line("E4! - E3 E4! - E3 E4! - E3 E4! - E3", { step: T, loud: 0.65, fills: 4 }), 4, 4),
  duel: { // Two pocket watches chiming before the draw. They count in twos while the horses gallop in threes.
    notes: trade([
      ["B6!*2 E6*2 D6*2", "E6!*2 D6*2 B5*2"], ["B6!*2 F#6*2 E6*2", "D6!*2 E6*2 F#6*2"],
      ["B6!*2 F#6*2 E6*2", "F#6!*2 E6*2 B5*2"], ["B6!*2 F#6*2 B6*2", "E7!*2 B6*2 F#6*2"],
    ], { step: T, loud: 0.75 }),
    play: musicBox,
  },
  tuned: TUNED, trim: { snare: -9 },
});

export default {
  title: "Canyon Run",
  tempo: TEMPO,
  beats: HOME + 16,
  tail: 3,
  sections: [["Dust", DUST], ["Gallop", GALLOP], ["Wide open", WIDE], ["Home", HOME]],
  chords: SONG.map((name, i) => [name, i * 4]),
  hall: { seconds: 3.4, dark: 4000, before: 0.04 },
  echo: { beats: 2 / 3, back: 0.36, dark: 2600 },
  master: { loud: -15, low: -0.5, air: 0.8 },
  loops: [{ beats: [[GALLOP, HOME]], loud: -18, hop: 1 / 3, layers: { calm: ["twang", "choir"], band: ["drums", "bass", "strum", "whistle"] } }, close],
  parts: {
    drums: {
      notes: drums, level: -20.5, hall: -16,
      play: (random, notes, seconds) => {
        const dry = drummer(random, kit(random, TUNED), notes, seconds, { trim: { kick: -2, tom1: -2.5, tom2: -2.5, tom3: -5, rim: 1, shaker: -3, clap: -3, ride: 1, bell: -3, crash: 1 } });
        send(glue(room(random, dry, { seconds: 0.7 }), { threshold: -30, ratio: 4, attack: 0.005, release: 0.12 }), [[dry, -5]]);
        return dry;
      },
    },
    bass: { notes: low, level: -23.5, hall: -30, play: (random, notes, seconds) => both(bass(random, notes, seconds, { hard: 0.9 })) },
    twang: {
      notes: twang, level: -21.5, hall: -11, echo: -9, eq: [[260, 2, 0.8], [950, -3, 0.8]], ride: beat => beat >= WIDE && beat < HOME ? -2 : 0,
      play: (random, notes, seconds) => tremble(pan(amp(guitar(random, notes, seconds, { at: 0.07, pickup: 0.09, long: 2.4, high: 0.3 }), { push: 1.5, chime: 6, thin: 70 }), -0.25), TEMPO / 60 * 3, 0.32),
    },
    strum: {
      notes: strum, level: -26.5, hall: -15, echo: -22, eq: [[1000, -4.5, 0.7]],
      play: (random, notes, seconds) => {
        const left = guitar(random, notes, seconds, { at: 0.11, pickup: 0.3, high: 0.3, strum: 0.007 }), right = guitar(random, notes, seconds, { at: 0.16, pickup: 0.34, high: 0.3, strum: 0.008 });
        return [left, right].map(side => filter(amp(side, { push: 0.7, chime: 4, top: 8500 }), "high", 210));
      },
    },
    choir: {
      notes: chords(SONG.map(name => `${SHAPES[name][1]}*4`).join(" | "), { loud: 0.6 }), level: -27.5, hall: -4, eq: [[1000, -4.5, 0.8]],
      ride: beat => beat < GALLOP ? -4 : beat < WIDE ? -3 : beat < HOME ? 2 : -2,
      play: (random, notes, seconds) => each(sing(chorus(pad(random, notes, seconds, { open: 3200, swell: 1200, attack: 0.4, spread: 11, sub: 0 }), { wet: 0.7 }), "ah", 0.22), side => filter(side, "high", 150)),
    },
    wind: {
      notes: [{ at: 0, long: HOME + 16, loud: 1 }], level: -36, hall: -14,
      ride: beat => beat < GALLOP ? 5 : beat < HOME ? -4 : 3,
      play: (random, _, seconds) => wind(random, seconds),
    },
    whistle: {
      notes: whistle, level: -21.5, hall: -7, echo: -9, eq: [[850, -2, 0.7], [2400, 3, 0.7]],
      play: (random, notes, seconds) => {
        const one = lead(random, notes, seconds, { wave: [1, 0.12, 0], open: 2600, pluck: 1500, attack: 0.045, release: 0.12, glide: 0.045, shake: 26, rate: 5.6, wander: 8, breath: 0.35 });
        const two = lead(random, notes.map(note => ({ ...note, pitch: note.pitch - 12 })), seconds, { wave: [0.4, 1, 0], open: 1500, pluck: 2200, glide: 0.05, wander: 8 });
        return chorus(both(one.map((x, i) => x + two[i] * level(-8))), { wet: 0.3 });
      },
    },
  },
};
