// The song of a match: trumpets and guitars over a church that has been cut to pieces and the dirtiest bass in the canyon. It climbs
// for eight bars, and in the next eight it stomps, builds up, opens wide and punches its way back to the top. A round can start on
// any half of a phrase, so each of them opens with a bang. Every `winner` is what somebody plays for whoever wins the match.
import { glue } from "../desk.mjs";
import { flatten } from "../electro.mjs";
import { PLAYERS, carved, growls, held, strum } from "../players.mjs";
import { grid, rhythm } from "../score.mjs";
import { BELOW, CHORDS, FANFARE, FANFARE_BELOW, FANFARE_CHORDS, TEMPO, TUNE } from "../theme.mjs";

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
/** A line of text for every bar, with the beat it starts on and its chord. */
const bars = (texts, play) => texts.flatMap((text, bar) => play(text, bar * 4, CHORDS[bar], bar));
const [WINS, , SUN] = FANFARE_CHORDS, E = SUN.bass;

const drums = {
  notes: [
    ...grid({
      kick: `X...X...X...X...|X...X...X...X..X|X...X...X...X...|X...X...X.......|X...X...X...X...|X...X...X...X..X|X...X...X.X.X.X.|X...X...X...X...
             X...X.X.......X.|X...X.X.......X.|X...X.X.......X.|X...X.X.....X...|X..X..X.X...X...|X...X...X...X.X.|X...X...X...X.X.|X...X...X.......`,
      clap: `....X.......X...|....X.......X...|....X.......X...|....X....xxxxxx.|....X.......X...|....X.......X...|x...x...x.x.xxxx|....X.....x.xx..
             ........X.......|........X.......|........X.......|........X.......|X..X..X.....X...|....X.......X...|....X.......X.x.|X...X...X.......`,
      snare: `................|................|................|................|................|................|................|................
              ........X.......|........X.......|........X.......|........X.......|................|................|................|X...X...X.......`,
      tom1: `................|................|................|................|................|................|................|................
             ................|....X.X.X.......|....X...........|....X.X.X.....XX|X..X..X.........|................|................|X...X...X.......`,
      tom2: `................|................|................|................|................|................|................|................
             ................|................|................|............xx..|................|................|................|................`,
      tom3: `................|................|................|................|................|................|................|................
             ................|................|................|..........xx....|................|................|................|................`,
      hat: `x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-........|x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|xxxxxxxxxxxxxxxx|x-x-x-x-x-x-....
            x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-......|x...x...x-x-x-x-|x-x-x-x-x-x-x-x-|xxxxxxxxxxxxxxxx|............x...`,
      open: `..x...x...x...x.|..x...x...x...x.|..x...x...x...x.|..x...x.........|..x...x...x...x.|..x...x...x...x.|................|..x...x...x.....
             ..............x.|..............x.|..............x.|................|..........x...x.|..x...x...x...x.|................|................`,
      ride: `................|................|................|................|................|................|................|................
             ................|................|................|................|........x...x...|x...x...x...x...|X...X...X...X...|................`,
      crash: `................|................|................|................|................|................|................|x...............
              x...............|................|x...............|................|x...............|................|X...............|................`,
    }),
    ...grid({ kick: "....x...", clap: "..x...xx" }, { at: 31, step: 0.125 }),
    ...[0, 16].map(at => ({ at, long: 0.25, drum: "crash", loud: 0.9 })),
  ],
  winner: [
    ...grid({
      kick: "X...X...X...X...|X..X..X.X.......|X", clap: "....X.......X...|X..X..X.X.xxxxx.|X", hat: "x-x-x-x-x-x-x-x-", open: "..x...x...x...x.", ride: "x...x...x...x...|X..X..X.X.......",
    }),
    ...[0, 8].map(at => ({ at, long: 0.25, drum: "crash", loud: 0.9 })),
  ],
};

const march = {
  notes: [
    ...grid({ snare: "X.ooX.ooX.oox.X.|X.ooX.ooXoxoXxXx|X.ooX.ooX.oox.X.|X.ooX.ooXoxoXxXx|X.oX.oX.X.X.Xoxo|X.oX.oX.X.X.Xoxo" }), ...grid({ snare: "o.oxo.oxoxoxxxxxxxXxXXXX" }, { at: 24, step: 1 / 6 }),
    ...grid({ snare: "X.ooX.ooX.o....." }, { at: 28 }), ...grid({ snare: "--ooooxx" }, { at: 30.75, step: 0.125 }),
    ...grid({ snare: "X.....o.X.....oo|X...X.X.XoxoXxXx|X.....o.X.....oo|X...X.X.Xoxoxxxx|X..X..X.X.oxX.ox" }, { at: 32 }), ...grid({ snare: "o.oxo.oxoxoxxxxxxxXxXXXX" }, { at: 52, step: 1 / 6 }),
    ...grid({ snare: "X.ooX.ooXoxoXxXx|X...X...X......." }, { at: 56 }), ...grid({ snare: "ooxX" }, { at: 63.5, step: 0.125 }),
  ],
  winner: grid({ snare: "X.ooX.ooXoxoXxXx|X..X..X.X.--ooxX|X" }),
};

const dirt = {
  notes: bars([
    "R..rR.O.r.RO.rO.", "R..rR.O.r.R.OrOO", "R..rR.O.r.RO.rO.", "R..rR.O.r.R.OrOO", "R..rR.O.r.RO.rO.", "R..rR.O.r.R.OrOO", "R.rOR.rORrOORrOO", "R..rR.O.",
    "R...R.R.R.rR..O.", "R...R.R.R.RrOrOO", "R...R.R.R.rR..O.", "R...R.R.R.O.O.O.", "R..R..R.R.OrR.O.", "R.O.R.O.R.OrRrOO", "R.rOR.rORrOORrOO", "R...R...R.....rO",
  ], (text, at, { bass }, bar) => [
    ...growls(text, at, bass - 12, bar >= 8 && bar < 12 ? 1.3 : 0.75),
    ...(bar === 7 ? [0, 2, 4, 7] : []).map((steps, i) => ({ at: 30 + i / 2, long: 0.36, pitch: bass - 12 + steps, loud: 1, open: 0.55 + i * 0.15 })), // It climbs out of the hole, so that it can drop back in.
  ]),
  winner: [...growls("R..rR.O.", 0, E - 12), ...growls("R..rR.O.", 2, E - 14), ...growls("R..R..R.R.rO.OrO", 4, E - 12), { ...growls("R", 8, E - 12)[0], long: 3 }],
};

const pieces = {
  notes: [
    ...CHORDS.flatMap((chord, bar) => held(bar * 4, chord, 4)),
    ...bars([
      "X.xX.xXX.xm.X.bb", "X.xX.xX.ttX.xXtt", "X.xX.xXX.xm.Xmbb", "X..X..X.ttttttt.", "X..X..X.X.X.X.tt", "X..X..X.X.X.X.tt", "X..X..X.X.X.tttt", "X.xX.xX.tttttt..",
      "X..x..X.X..x..bb", "X...X.X.X...tttt", "X..x..X.X..x..bb", "X...X.X.X.tttttt", "X..X..X.X.X.X...", "X.x.X.x.XxXxXxXx", "H...............", "Xx..Xx..Xx..bbbb",
    ], (text, at, _, bar) => carved(text, at).map(cut => ({ ...cut, opens: bar === 13 }))),
  ],
  winner: [...FANFARE_CHORDS.flatMap((chord, i) => held([0, 2, 4, 8][i], chord, [2, 2, 4, 2][i])), ...carved("X.xX.xXX", 0), ...carved("X.xX.xXX", 2), ...carved("X..X..X.X.ttttt.", 4), { piece: true, at: 8, shift: 0, long: 3.2 }],
};

/** The guitars hit what the knife leaves: whole chords on its loud cuts, and one muted string where it stutters. */
const ROOTS = [40, 50, 43, 45, 52, 48, 50, 52, 48, 43, 45, 43, 50, 40, 45, 47]; // The bass isn't always on a chord's own root. They are.
const guitars = {
  notes: bars([
    "S..S..SS..m.S...", "S..S..S.mmS..Smm", "S..S..SS..m.Sm..", "S..S..S.mmmmmmm.", "S..S..S.S.S.S.mm", "S..S..S.S.S.S.mm", "S..S..S.S.S.mmmm", "S..S..S.mmmmmm..",
    "S.....S.S.......", "S...S.S.S...mmmm", "S.....S.S.......", "S...S.S.S.mmmmmm", "S..S..S.S.mmS.mm", "S.mmm.mmS.mmm.mm", "S.......S.mmS.mm", "S...S...S.......",
  ], (text, at, { bass }, bar) => strum(text, at, bar === 7 ? E : bass, ROOTS[bar], bar < 8 ? 0.75 : bar < 15 ? 2 : 0.55)),
  winner: [...strum("S.mmm.mm", 0, E), ...strum("S.mmm.mm", 2, E - 2), ...strum("S..S..S.S.......", 4, E), ...strum("S", 8, E).map(note => ({ ...note, long: 4 }))],
};

/** In the chant everybody plays short, so that there's room for a HEY! after the last note of each bar. */
const clipped = notes => notes.map(note => note.at >= 16 && note.at < 28 ? { ...note, long: note.long * (note.at % 4 === 3 ? 0.42 : 0.62) } : note);
const trumpets = { notes: clipped(TUNE), winner: FANFARE };
const french = { notes: up(clipped(TUNE), -12), winner: up(FANFARE, -12) };
const seconds = { notes: clipped(BELOW).filter(note => (note.at > 15 && note.at < 31) || note.at > 38), winner: FANFARE_BELOW };
const twins = { notes: [...TUNE, ...BELOW.map(note => ({ ...note, second: true }))], winner: [...FANFARE, ...FANFARE_BELOW.map(note => ({ ...note, second: true }))] };

/** The trombones wait for the chant. In the second half they answer whenever the tune holds a note. */
const stabs = (text, at, { bass, notes }, long, loud = 0.95) => rhythm(text, at).flatMap(hit => [bass, ...notes.slice(0, 2)].map(pitch => ({ at: hit.at, long: long(hit.gap), pitch, loud })));
const horns = {
  notes: [
    ...stabs("X", 14, CHORDS[3], () => 1.9, 0.85), ...[4, 5, 6].flatMap(bar => stabs("X..X..X.X.X.X...", bar * 4, CHORDS[bar], gap => Math.min(gap, 1.9) * 0.5)), ...stabs("X", 28, CHORDS[7], () => 2.7, 0.8),
    ...["", "....X.X.X.......", "X.....X.X.......", "....X.X.X.......", "X..X..X.X.......", "X...............", "X.......X.......", "X...X...X......."].flatMap((text, i) =>
      stabs(text, 32 + i * 4, CHORDS[8 + i], gap => gap > 1.5 && i < 7 ? gap * 0.8 : 0.36)),
  ],
  winner: [...stabs("X", 0, WINS, () => 1.88, 0.8), ...stabs("X", 2, FANFARE_CHORDS[1], () => 1.88, 0.8), ...stabs("X..X..X.X.......", 4, SUN, gap => Math.min(gap, 1.9) * 0.85), ...stabs("X", 8, SUN, () => 3.6, 0.8)],
};

const sings = (at, { notes }, long, loud = 0.95) => [...notes, notes[0] + 12].map(pitch => ({ at, long, pitch, loud }));
const choir = {
  notes: [
    ...CHORDS.slice(0, 8).flatMap((chord, bar) => sings(bar * 4, chord, 3.88, bar < 4 ? 0.85 : 0.95)), ...sings(40, CHORDS[10], 3.88), ...sings(44, CHORDS[11], 3.88),
    ...[62, 74].map(pitch => ({ at: 48, long: 3.88, pitch, loud: 0.95 })), ...sings(52, CHORDS[13], 3.88), ...sings(56, CHORDS[14], 3.88), { at: 56, long: 3.88, pitch: 76, loud: 0.95 }, ...sings(60, CHORDS[15], 2.4),
  ],
  winner: FANFARE_CHORDS.flatMap((chord, i) => sings([0, 2, 4, 8][i], chord, [1.94, 1.94, 3.88, 3.8][i])),
};

const hey = (at, loud) => ({ at, long: 0.6, pitch: 60, loud });
const shouts = {
  notes: [hey(3, 0.85), hey(7, 0.85), hey(11, 0.9), hey(19.5, 0.9), hey(23.5, 0.95), hey(27.5, 1), hey(38, 0.9), hey(46, 0.9), hey(51.5, 0.9), hey(60, 0.95), hey(61, 0.95), hey(62, 0.95)],
  winner: [hey(3.5, 0.9), hey(8, 1)],
};

const scores = { drums, dirt, pieces, march, guitars, trumpets, french, seconds, horns, twins, choir, shouts };

export default {
  title: "Anthem", tempo: TEMPO, beats: 64, hop: 0.5,
  hall: { seconds: 2.3, size: 1.2, dark: 4900, low: 190, before: 0.019 }, echo: { beats: 0.75, back: 0.3, dark: 3200, thin: 350 }, master: { loud: -14, low: 0.6, air: 1.4 },
  finish: sound => flatten(glue(sound, { threshold: -16, ratio: 3, attack: 0.012, release: 0.1 }), 0.62),
  layers: { band: ["drums", "march", "dirt", "pieces", "guitars"], tune: ["trumpets", "french", "seconds", "horns"], close: ["twins", "choir", "shouts"] },
  parts: Object.fromEntries(Object.entries(scores).map(([name, score]) => [name, { ...PLAYERS[name], ...score }])),
};
