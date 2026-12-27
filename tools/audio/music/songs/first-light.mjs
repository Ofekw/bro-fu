// First Light: a band playing as the sun comes over the canyon.
//
// Two open strings ring through every chord, so each change feels like the light moving and not like a
// new place. The tune asks the same question twice, climbs, and then the lift answers it an octave up.
import { again, chords, grid, line, pick } from "../score.mjs";
import { closing, trade } from "../closing.mjs";
import { amp, bass, drummer, guitar, kit, lead, pad } from "../band.mjs";
import { both, chorus, each, glue, pan, room, send } from "../desk.mjs";
import { filter, level } from "../../dsp.mjs";

// Frets from the low string up, the string its lowest note is on, and the same chord low down, muted.
const SHAPES = {
  "A(add9)": ["x 0 7 6 0 0", 5, "x 0 2 2 x x"], "C#m7": ["x 4 6 6 0 0", 5, "x 4 6 6 x x"], "E/G#": ["4 x 6 4 0 0", 6, "4 2 2 x x x"],
  "F#m11": ["2 x 4 2 0 0", 6, "2 4 4 x x x"], "Bsus4": ["x 2 4 4 0 0", 5, "x 2 4 4 x x"], "D6/9": ["x 5 7 7 0 0", 5, "x 5 7 7 x x"], "E": ["0 7 9 9 0 0", 6, "0 2 2 x x x"],
};
const HELD = {
  "A(add9)": "A2 E3 B3 C#4", "C#m7": "C#3 G#3 B3 E4", "E/G#": "G#2 E3 B3 E4", "F#m11": "F#2 E3 A3 B3", "Bsus4": "B2 F#3 B3 E4", "D6/9": "D3 A3 B3 E4", "E": "E3 B3 E4 G#4",
};
const VERSE = ["A(add9)", "A(add9)", "C#m7", "C#m7", "E/G#", "E/G#", "F#m11", "Bsus4"];
const LIFT = ["A(add9)", "Bsus4", "C#m7", "E/G#", "A(add9)", "D6/9", "E", "E"];
const SONG = ["A(add9)", "A(add9)", "C#m7", "Bsus4", ...VERSE, ...LIFT, "A(add9)", "A(add9)", "E", "E"];
const [INTRO, SING, RISE, HOME] = [0, 4, 12, 20].map(bar => bar * 4);

const over = (names, at, play) => names.flatMap((name, i) => play(name, at + i * 4, i));
const inBars = (from, count) => SONG.slice(from / 4, from / 4 + count);

// Three, three and two: the picking pulls against the drums and lands with them.
const chime = [
  ...over(inBars(INTRO, 12), INTRO, (name, at) => pick(SHAPES[name][0], `${SHAPES[name][1]}! 3 1 4 2! 1 3 2`, { at, loud: 0.62 })),
  ...over(LIFT, RISE, (name, at) => pick(SHAPES[name][0], `${SHAPES[name][1]}! 32 1 4! 21 1 3! 21`, { at, loud: 0.72 })),
  ...over(inBars(HOME, 3), HOME, (name, at) => pick(SHAPES[name][0], `${SHAPES[name][1]}! 3 1 4 2! 1 3 2`, { at, loud: 0.55 })),
  ...pick(SHAPES.E[0], "654321! . . . . . . .", { at: HOME + 12, loud: 0.6 }),
];

const chug = [
  ...over(inBars(8, 2), 8, (name, at) => { const low = SHAPES[name][1]; return pick(SHAPES[name][2], `${low}, . ${low}, . ${low}, . ${low}, . ${low}, . ${low}, . ${low} . ${low} .`, { at, step: 0.25, long: 0.24, mute: 0.95 }); }),
  ...over(VERSE, SING, (name, at) => {
    const low = SHAPES[name][1], two = `${low}${low - 1}`;
    return pick(SHAPES[name][2], `${two}! . ${low}, ${low} . ${low}, ${two}! . ${low}, ${low} . ${low}, ${two}! . ${low} .`, { at, step: 0.25, long: 0.24, mute: 0.9 });
  }),
  ...over(LIFT, RISE, (name, at) => {
    const low = SHAPES[name][1], all = `${low}${low - 1}${low - 2}`;
    return pick(SHAPES[name][2], `${all}! ${low}, ${all} ${low}, ${low} ${all}! ${low}, ${all}`, { at, step: 0.5, long: 0.5, mute: 0.3 });
  }),
];

// High and fast behind the lift, following the tune a step below it.
const shimmer = over(["C#5", "B4", "E5", "B4", "C#5", "A4", "B4", "G#4"], RISE, (name, at, i) =>
  Array.from({ length: 16 }, (_, k) => line(name, { at: at + k * 0.25, step: 0.25, loud: (k % 4 ? 0.42 : 0.62) * (0.7 + 0.3 * i / 7) })).flat());

// The bass sings back whenever the tune holds a note: three low notes, a jump, and a walk home.
const low = [
  ...line("A1*4 | A1*4 | C#2*3 B1 | B1*3 B1*.5 G#1*.5", { at: INTRO, loud: 0.5, fills: 16 }).filter(note => note.at >= 8),
  ...line(`A1*1.5 A1*.5, E2 A2*.5! E2*.5 | A1*1.5 C#2*.5 E2*.5! C#2*.5 B1
    | C#2*1.5 C#2*.5, G#2 B2*.5! G#2*.5 | E2*1.5 G#2*.5! E2*.5 C#2*.5 B1*.5 A1*.5
    | G#1*1.5 G#1*.5, B1 E2*.5! F#2*.5 | G#2*1.5! F#2*.5 E2*.5 B1*.5 G#1
    | F#1*1.5 F#1*.5, C#2 E2*.5! F#2*.5 | B1*1.5 B1*.5, E2*.5 F#2*.5 A2*.5! B2*.5!`, { at: SING, fills: 32 }),
  ...line(`A1*.5! A1*.5 A1*.5 E2*.5 A2! E2*.5 C#2*.5 | B1*.5! B1*.5 B1*.5 E2*.5 F#2! E2*.5 B1*.5
    | C#2*.5! C#2*.5 C#2*.5 E2*.5 G#2! E2*.5 B1*.5 | G#1*.5! G#1*.5 B1*.5 E2*.5 G#2! F#2*.5 E2*.5
    | A1*.5! A1*.5 A1*.5 E2*.5 A2! E2*.5 C#2*.5 | D2*.5! D2*.5 F#2*.5 A2*.5 B2! A2*.5 F#2*.5
    | E2! G#2*.5 B2*.5 E3! B2*.5 G#2*.5 | E1*.5! E1*.5 E1*.5 E1*.5 F#1*.5 F#1*.5 G#1*.5 G#1*.5`, { at: RISE, loud: 0.84, fills: 32 }),
  ...line("A1*2 E2*.5 A2*1.5 | E2*2 C#2 B1 | E1*4 | E1*4", { at: HOME, loud: 0.66, fills: 16 }),
];

const verse = `- G#5*1.5 F#5*.5~ E5 | C#5*3 - | - G#5*1.5 F#5*.5~ E5 | B4*2 E5~ F#5
  | - B5*1.5 G#5*.5~ F#5 | G#5*3 - | - A5*1.5 G#5*.5~ F#5 | E5*2 F#5*2`;
const lift = `E5*1.5! F#5*1.5 G#5 | B5*3.5! B5*.5, | C#6*1.5! B5*1.5~ G#5 | B5*3.5! -*.5
  | E5*1.5! F#5*1.5 G#5 | F#5*1.5 A5*1.5 B5 | E6*3.5! D#6*.5~ | B5*4~`;
const tune = [
  ...line(verse, { at: SING, loud: 0.74, fills: 32 }),
  ...line(lift, { at: RISE, loud: 0.86, fills: 32 }),
  ...line("G#5*3 E5~ | C#5*4 | B4*6 -*2", { at: HOME, loud: 0.6, fills: 16 }),
];

const BEAT = {
  kick: "x.....x...x..... x.....x.x.x.....", snare: "....X..-.-..X... ....X..-.-..X.-.", hat: "x.o.x.o.x.o.x.o. x.o.x.o.x.o.x...", open: "................ ..............o.",
};
const DRIVE = {
  kick: "x..x..x.x.x...x. x..x..x...x...x.", snare: "....X..-.-..X..- ....X..-.-..X.-o", ride: "x.-.o.-.x.-.o.-. x.-.o.-.x.-.o.o-", bell: "................ ....x.......x...",
};
const less = (rows, ...gone) => Object.fromEntries(Object.entries(rows).map(([drum, row]) => [drum, gone.includes(drum) ? "." : row]));
const cut = (hits, from, to) => hits.filter(hit => hit.at < from || hit.at >= to);
const drums = [
  ...grid({ hat: "-...o...-...o... -.-.o.-.-.o.o.oo", kick: "o.......o....... o...o...o.o.o.o." }, { at: 8 }),
  ...grid({ snare: "........-.o.oxxX", tom3: "..............x." }, { at: 12 }),
  ...cut([0, 8, 16, 24].flatMap(at => grid(BEAT, { at: SING + at })), SING + 30, SING + 32),
  ...grid({ kick: "x...x...", snare: "x.xxX.oo", tom1: "...x....", tom2: "......x.", tom3: ".......x" }, { at: SING + 30 }),
  ...cut([0, 8, 16, 24].flatMap(at => grid(DRIVE, { at: RISE + at })), RISE + 28, RISE + 32),
  ...grid({ kick: "x.......x.......", snare: "x..xX..x.xX.xxXX", tom1: ".x....x.........", tom2: "..x....x...x....", tom3: ".....x..x....x.x", ride: "x...x...x......." }, { at: RISE + 28 }),
  ...[SING, RISE, RISE + 16, HOME].flatMap(at => grid({ crash: "X" }, { at })),
  ...grid({ kick: "x", hat: "." }, { at: HOME }),
  ...grid({ kick: "o.......o....... o...............", ride: "o...-...o...-... o...-...-...-..." }, { at: HOME }).filter(hit => hit.at > HOME),
];

const close = closing({
  drums: [
    ...again(grid({ shaker: "x-o-x-o-x-o-x-o-", clap: "....x.......x..." }), 4, 4),
    ...grid({ tom3: "o.......o....... o...o...o...o... x..x..x.x..x..x. x.x...x.x.x....." }),
    ...grid({ tom2: "...x.x.....x.x..", tom1: "..............xX" }, { at: 12 }),
  ],
  pulse: again(line("E5! E4, E4, E5! E4, E4, E5! E4, E5! E4, E4, E5! E4, E4, E5! E4,", { step: 0.25, loud: 0.65, fills: 4 }), 4, 4),
  duel: { // Two guitars up where the neck ends, in the picking's three, three and two.
    notes: trade([
      ["E6!*3 B5*3 C#6*2", "B5!*3 F#5*3 B5*2"], ["E6!*3 B5*3 C#6*2", "E6!*3 F#6*3 E6*2"],
      ["F#6!*3 C#6*3 E6*2", "C#6!*3 B5*3 C#6*2"], ["F#6!*3 C#6*3 E6*2", "F#6!*3 G#6*3 B6*2"],
    ], { step: 0.25, loud: 0.8 }),
    play: (random, notes, seconds) => amp(guitar(random, notes, seconds, { at: 0.1, pickup: 0.16, long: 1.6, high: 0.35 }), { push: 0.8, chime: 6, top: 7500, thin: 400 }),
  },
});

export default {
  title: "First Light",
  tempo: 105,
  beats: HOME + 16,
  tail: 3.5,
  sections: [["Guitars", INTRO], ["Full band", SING], ["Lift", RISE], ["Home", HOME]],
  chords: SONG.map((name, i) => [name, i * 4]),
  hall: { seconds: 3.3, dark: 4400 },
  echo: { beats: 0.75, back: 0.42, dark: 2900 },
  master: { loud: -15, low: -0.8, air: 0.6 },
  loops: [{ beats: [[SING, HOME]], loud: -18, hop: 1 / 4, layers: { calm: ["chime", "shimmer", "pad"], band: ["drums", "bass", "chug", "lead"] } }, close],
  parts: {
    drums: {
      notes: drums, level: -20.5, hall: -21,
      play: (random, notes, seconds) => {
        const dry = drummer(random, kit(random), notes, seconds, { trim: { kick: -2.2, tom1: -3, tom2: -3, tom3: -3, hat: -1, ride: 1, bell: -2, crash: 1, open: -1 } });
        send(glue(room(random, dry), { threshold: -30, ratio: 4, attack: 0.005, release: 0.12 }), [[dry, -6]]);
        return dry;
      },
    },
    bass: { notes: low, level: -21.5, hall: -30, play: (random, notes, seconds) => both(bass(random, notes, seconds)) },
    chime: {
      notes: chime, level: -22.5, hall: -11, echo: -8, eq: [[900, -4.5, 0.8]],
      play: (random, notes, seconds) => pan(amp(guitar(random, notes, seconds)), -0.45),
    },
    chug: {
      notes: chug, level: -25, hall: -19, echo: -20, eq: [[900, -4, 0.8]],
      play: (random, notes, seconds) => pan(amp(guitar(random, notes, seconds, { pickup: 0.12 }), { push: 1.7, thin: 120 }), 0.55),
    },
    shimmer: {
      notes: shimmer, level: -30, hall: -4, echo: -7,
      play: (random, notes, seconds) => chorus(pan(filter(amp(guitar(random, notes.map(note => ({ ...note, string: 0 })), seconds, { loose: 0.008 })), "high", 420), 0.3)),
    },
    pad: {
      notes: chords(SONG.map(name => `${HELD[name]}*4`).join(" | "), { loud: 0.6 }), level: -27, hall: -7, eq: [[900, -5, 0.7]],
      ride: beat => beat < SING ? -6 + 6 * beat / SING : beat >= RISE && beat < HOME ? 2 : 0,
      play: (random, notes, seconds) => each(pad(random, notes, seconds, { attack: 0.5 }), side => filter(side, "high", 150)),
    },
    lead: {
      notes: tune, level: -22, hall: -9, echo: -11, eq: [[850, -2, 0.7], [2400, 4, 0.7]],
      play: (random, notes, seconds) => {
        const one = lead(random, notes, seconds, { wave: [1, 0.45, 0], open: 2100 }), two = lead(random, notes, seconds, { wave: [0.2, 1, 0], open: 1900, pluck: 2600, wander: 9, glide: 0.05 });
        const sound = both(one.map((x, i) => x + two[i] * level(-6)));
        return chorus(sound, { wet: 0.35 });
      },
    },
  },
};
