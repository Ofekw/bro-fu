// Neon Strata: driving the canyon at night, with the rock glowing in stripes on both sides.
//
// The kick drives and everything breathes round it. The arpeggio comes in groups of three over a
// beat of four, so it's always arriving somewhere new, and its filter opens like a bend in the road.
import { again, chords, grid, line, pick } from "../score.mjs";
import { closing, trade } from "../closing.mjs";
import { amp, drummer, guitar, kit, lead, pad, pluck, sweep } from "../band.mjs";
import { both, chorus, each, glue, pan, room, send } from "../desk.mjs";
import { filter } from "../../dsp.mjs";

// The arpeggio's notes from low to high, the pad's chord, the guitar's stab and the bass's root.
const SHAPES = {
  "F#m9": ["F#3 A3 C#4 E4 G#4 C#5", "F#2 C#3 A3 E4 G#4", "x x 4 2 2 x", "F#1"], "Dmaj9": ["F#3 A3 C#4 E4 F#4 C#5", "D3 A3 C#4 E4 F#4", "x x 4 2 3 x", "D2"],
  "F#m7": ["F#3 A3 C#4 E4 F#4 C#5", "F#2 C#3 A3 C#4 E4", "x x 4 2 2 x", "F#1"], "Bm9": ["F#3 B3 C#4 D4 A4 C#5", "B2 F#3 A3 C#4 D4", "x x 4 4 3 x", "B1"], "C#m7": ["G#3 B3 C#4 E4 G#4 B4", "C#3 G#3 B3 E4 G#4", "x x 6 6 5 x", "C#2"],
  "E6": ["G#3 B3 C#4 E4 G#4 B4", "E3 B3 C#4 G#4", "x x 6 4 5 x", "E2"], "A/C#": ["A3 C#4 E4 A4 B4 E5", "C#3 A3 C#4 E4", "x x 7 6 5 x", "C#2"],
};
const ROAD = ["F#m9", "F#m9", "Dmaj9", "Dmaj9", "Bm9", "Bm9", "C#m7", "C#m7"];
const RISE = ["Dmaj9", "E6", "F#m9", "A/C#", "Dmaj9", "E6", "F#m7", "A/C#"];
const SONG = [...ROAD, ...ROAD, "Dmaj9", "E6", ...RISE, "F#m9", "F#m9"];
const [DARK, DRIVE, HUSH, LIFT, END] = [0, 8, 16, 18, 26].map(bar => bar * 4);
const over = (from, count, play) => SONG.slice(from / 4, from / 4 + count).flatMap((name, i) => play(name, from + i * 4, i));

/** How far the arpeggio's filter is open, by the bar. */
const opening = [[0, 330], [8, 1500], [8.01, 620], [16, 1000], [16.01, 420], [18, 1500], [26, 2300], [28, 700]];
const bend = beat => {
  const bar = beat / 4, i = Math.max(1, opening.findIndex(([at]) => at > bar)), [[a, low], [b, high]] = [opening[i - 1], opening[i]];
  return bar >= 28 ? 700 : low * (high / low) ** ((bar - a) / (b - a));
};
const CLIMB = [0, 2, 4, 1, 3, 5, 0, 2, 4, 1, 3, 5, 0, 2, 4, 5], ACCENTS = new Set([0, 3, 6, 9, 12]);
const arp = [...over(DARK, 26, (name, at) => {
  const notes = SHAPES[name][0].split(" ");
  return CLIMB.flatMap((n, i) => line(notes[n], { at: at + i / 4, step: 0.25, loud: ACCENTS.has(i) ? 0.86 : 0.58 }));
}), ...line("F#3 C#4 G#4 A3 E4 C#5", { at: END, step: 0.25 })].map(note => ({ ...note, open: bend(note.at) }));

// An octave up and only here and there, like signs going past.
const glints = [...over(DRIVE, 8, (name, at, i) => i % 2 ? line(`-*2.5 ${SHAPES[name][0].split(" ")[5]}*.5 ${SHAPES[name][0].split(" ")[4]}*.5 -*.5`, { at, up: 12, loud: 0.6 }) : []),
  ...over(LIFT, 8, (name, at) => [3, 6, 11, 14].flatMap((step, i) => line(SHAPES[name][0].split(" ")[[5, 4, 3, 5][i]], { at: at + step / 4, step: 0.25, up: 12, loud: 0.55 })))];

// Low and high, low and high, until the tune holds a note. Then the bass answers in the tune's own rhythm.
const low = [
  ...over(DARK + 16, 4, (name, at) => line(`${SHAPES[name][3]}*4`, { at, loud: 0.55 })),
  ...line(`F#1*.5 F#2*.5, F#1*.5 F#2*.5, A1*.75! C#2*.75 E2*.5! | F#2*.5! F#1*.5 F#2*.5, F#1*.5 F#2*.5, F#1*.5 E2*.5 C#2*.5
    | D2*.5 D3*.5, D2*.5 D3*.5, A2*.75! F#2*.75 E2*.5! | D2*.5! D3*.5, D2*.5 D3*.5, D2*.5 D3*.5, C#2*.5 A1*.5
    | B1*.5 B2*.5, B1*.5 B2*.5, D2*.75! F#2*.75 A2*.5! | B2*.5! B1*.5 B2*.5, B1*.5 B2*.5, B1*.5 A1*.5 B1*.5
    | C#2*.5 C#3*.5, C#2*.5 C#3*.5, E2*.75! G#2*.75 B2*.5! | C#3*.5! C#2*.5 C#3*.5, C#2*.5 B2*.5 G#2*.5 E2*.5 C#2*.5`, { at: DRIVE, loud: 0.8, fills: 32 }),
  ...over(HUSH, 2, (name, at) => line(`${SHAPES[name][3]}*4`, { at, loud: 0.6 })),
  ...line(`D2*.5! D3*.5, D2*.5 D3*.5, D2*.5 D3*.5, F#2*.5 D2*.5 | E2*.5! E3*.5, G#2*.75! B2*.75 C#3*.5! B2*.5 G#2*.5
    | F#2*.5! F#1*.5 F#2*.5, F#1*.5 F#2*.5, F#1*.5 A1*.5 B1*.5 | C#2*.5! C#3*.5, E2*.75! A2*.75 C#3*.5! A2*.5 E2*.5
    | D2*.5! D3*.5, D2*.5 D3*.5, D2*.5 D3*.5, F#2*.5 D2*.5 | E2*.5! E3*.5, G#2*.75! B2*.75 E3*.5! C#3*.5 B2*.5
    | F#2*.5! F#1*.5 F#2*.5, F#1*.5 F#2*.5, F#1*.5 A1*.5 B1*.5 | C#2*.75! E2*.75 A2*.5 C#3*.5! A2*.5 E2*.5 C#2*.5`, { at: LIFT, loud: 0.86, fills: 32 }),
  ...line("F#1*6", { at: END, loud: 0.8 }),
].map(note => note.long < 0.6 ? { ...note, long: note.long * 0.86 } : note);

const stab = [...over(DRIVE, 8, (name, at) => pick(SHAPES[name][2], ". . . 432 . . 432, . . . . 432! . . 432, .", { at, step: 0.25, long: 0.2, mute: 0.55 })),
  ...over(LIFT, 8, (name, at) => pick(SHAPES[name][2], ". . 432 . . 432, . . 432! . . 432, . . 432 .", { at, step: 0.25, long: 0.24, mute: 0.4 }))];

const tune = [
  ...line(`C#5!*.75 E5*.75 F#5*2.5 | - E5*.5 F#5~*.5 E5*.5 C#5*1.5 | A4!*.75 C#5*.75 E5*2.5 | - C#5*.5 E5~*.5 C#5*.5 A4*1.5
    | D5!*.75 F#5*.75 A5*2.5 | - F#5*.5 A5~*.5 F#5*.5 C#5*1.5 | E5!*.75 F#5*.75 G#5*2.5 | - G#5*.5 B5~*.5 G#5*.5 E5*1.5`, { at: DRIVE, loud: 0.74, fills: 32 }),
  ...line("F#5*4, | E5*3, -", { at: HUSH, loud: 0.6, fills: 8 }),
  ...line(`F#5!*2 E5 C#5 | B5!*3 A5~ | G#5!*2 F#5 E5 | E5*3 F#5~ | F#5!*2 A5 C#6 | B5!*3 G#5~ | A5!*2 G#5 F#5~ | C#6!*4`, { at: LIFT, loud: 0.84, fills: 32 }),
  ...line("G#5*1.5 F#5~*4.5", { at: END, loud: 0.7 }),
];

const FLOOR = { kick: "X...X...X...X...", snare: "....x.......x...", clap: "....X.......X...", hat: "o-.-o-.-o-.-o-.-", open: "..x...x...x...x." };
const FAST = { ...FLOOR, hat: "x-o-x-o-x-o-x-o-", shaker: "-o-x-o-x-o-x-o-x", ride: "x...x...x...x..." };
const DROPS = { 1: "X...X...X.....X.", 3: "X...X...X......." }; // The fourth kick comes late, or leaves room for a fill.
const PUSHES = { 1: "X...X...X..oX...", 3: "X...X...X.....x.", 5: "X...X..oX...X...", 7: "X...X...X......." };
const drums = [
  ...over(DARK + 8, 2, (_, at) => grid({ kick: "o...o...o...o..." }, { at })),
  ...over(DARK + 16, 4, (_, at, i) => grid({ kick: "x...x...x...x...", hat: i < 2 ? "..-...-...-...-." : "-.o.-.o.-.o.-.o.", shaker: i < 2 ? "................" : "-.-.-.-.-.-.-.-." }, { at })),
  ...grid({ snare: "........--oooxxX", clap: "............x.x." }, { at: DRIVE - 4 }),
  ...over(DRIVE, 8, (_, at, i) => grid({ ...FLOOR, kick: DROPS[i % 4] ?? FLOOR.kick, snare: i % 4 === 3 ? "....x..-...-x.oo" : FLOOR.snare }, { at })),
  ...grid({ shaker: "-.-.-.-.-.-.-.-." }, { at: HUSH }), ...grid({ snare: "----ooooooxxxxXX", kick: "x...x...x.x....." }, { at: HUSH + 4 }),
  ...over(LIFT, 8, (_, at, i) => grid({ ...FAST, kick: PUSHES[i] ?? FLOOR.kick, snare: i % 4 === 3 ? "....x..-..o.x.xx" : "....x..-..-.x..-" }, { at })),
  ...[DRIVE, LIFT, LIFT + 16, END].flatMap(at => grid({ crash: "X" }, { at })), ...grid({ kick: "X" }, { at: END }),
];

const TUNED = { kick: 51, snare: 205, thud: { drop: 128, tau: 0.07, click: 0.5 }, crack: { tau: 0.055, wires: 0.9 } };
const close = closing({
  drums: [
    ...again(grid({ shaker: "-o-x-o-x-o-x-o-x", rim: "...x..x....x..x." }), 4, 4),
    ...grid({ tom3: "x.xx............", tom2: "....x.xx........", tom1: "........x.xx....", clap: "............xxxX" }, { at: 12 }),
  ],
  pulse: again(line("E4, E5! E4, E5! E4, E5! E4, E5!", { step: 0.5, loud: 0.65, fills: 4 }), 4, 4),
  duel: { // Bright stabs in fourths that hit with the rim.
    notes: trade([
      ["B5!*3 B5*3 C#6!*2", "-*2 B5!*3 F#5*3"], ["B5!*3 B5*3 C#6!*2", "-*2 B5!*3 C#6*3"],
      ["C#6!*3 C#6*3 F#6!*2", "-*2 C#6!*3 B5*3"], ["C#6!*3 C#6*3 F#6!*2", "-*2 F#6!*3 F#6!*3"],
    ], { step: 0.25, loud: 0.75, up: 5 }),
    play: (random, notes, seconds) => pluck(random, notes, seconds, { wave: [0, 1, 0.6], open: 1300, snap: 5200, close: 0.07, ring: 0.35, tau: 0.13 }),
  },
  tuned: TUNED,
});

export default {
  title: "Neon Strata",
  tempo: 122,
  beats: END + 8,
  tail: 3,
  sections: [["Dark road", DARK], ["Drive", DRIVE], ["Hush", HUSH], ["Lift", LIFT], ["End", END]],
  chords: SONG.map((name, i) => [name, i * 4]),
  hall: { seconds: 3.6, dark: 3900 },
  echo: { beats: 0.75, back: 0.5, dark: 3000 },
  master: { loud: -15, low: -1.5, air: 0.8 },
  loops: [{ beats: [[DRIVE, HUSH], [LIFT, END]], loud: -18, hop: 1 / 4, layers: { calm: ["arp", "pad", "glints"], band: ["drums", "bass", "stab", "lead"] } }, close],
  parts: {
    drums: {
      notes: drums, level: -20.5, hall: -22, eq: [[51, -3.5, 1.3]],
      play: (random, notes, seconds) => {
        const dry = drummer(random, kit(random, TUNED), notes, seconds, { loose: 0.0015, trim: { kick: -2.5, snare: -4.5, clap: -1, hat: -2, open: -1, shaker: -5, ride: -1, crash: 1 } });
        send(glue(room(random, dry, { seconds: 0.4 }), { threshold: -30, ratio: 4, attack: 0.005, release: 0.12 }), [[dry, -10]]);
        return dry;
      },
    },
    bass: {
      notes: low, level: -21, pump: { depth: 0.55, back: 0.16 }, eq: [[47, -6, 1.2], [140, 1.5, 0.8]],
      play: (random, notes, seconds) => both(filter(lead(random, notes, seconds, { wave: [0.7, 1, 0.5], open: 420, pluck: 2300, close: 0.12, ring: 0.3, glide: 0.018, attack: 0.004, release: 0.03, sustain: 0.6, shake: 0, wander: 2 }), "high", 44)),
    },
    arp: {
      notes: arp, level: -24.5, hall: -12, echo: -9, eq: [[850, -4.5, 0.8]], pump: { depth: 0.35 },
      play: (random, notes, seconds) => chorus(both(pluck(random, notes, seconds, { snap: 2200, ring: 0.6 })), { wet: 0.6 }),
    },
    glints: {
      notes: glints, level: -31, hall: -3, echo: -3,
      play: (random, notes, seconds) => pan(pluck(random, notes, seconds, { wave: [1, 0.3, 0], open: 2600, snap: 3000, tau: 0.22, ring: 0.2, squiggle: 12 }), -0.35),
    },
    pad: {
      notes: chords(SONG.map(name => `${SHAPES[name][1]}*4`).join(" | "), { loud: 0.6 }), level: -26, hall: -8, eq: [[850, -5, 0.7]], pump: { depth: 0.7, back: 0.3 },
      ride: beat => beat < DRIVE ? -8 + 8 * beat / DRIVE : beat >= LIFT && beat < END ? 1.5 : 0,
      play: (random, notes, seconds) => each(pad(random, notes, seconds, { open: 700, swell: 900, attack: 0.35 }), side => filter(side, "high", 170)),
    },
    stab: {
      notes: stab, level: -26.5, hall: -14, echo: -5, eq: [[850, -4, 0.8]],
      play: (random, notes, seconds) => pan(amp(guitar(random, notes, seconds, { pickup: 0.1, high: 0.12 }), { push: 1.4, thin: 180 }), 0.5),
    },
    air: {
      notes: [{ at: DRIVE - 8, long: 8, loud: 0.6 }, { at: HUSH, long: 8, loud: 1 }], level: -29, hall: -12,
      play: (random, notes, seconds) => sweep(random, notes, seconds),
    },
    lead: {
      notes: tune, level: -22.5, hall: -8, echo: -8, eq: [[850, -2, 0.7], [2400, 4, 0.7]],
      play: (random, notes, seconds) => chorus(both(lead(random, notes, seconds, { wave: [1, 0.7, 0.2], open: 2600, pluck: 3800, glide: 0.05, shake: 20, wander: 7, octave: 0.12, ring: 0.2 })), { wet: 0.4 }),
    },
  },
};
