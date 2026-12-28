// Everything at once: the hero's trumpets and guitars over the chopped church and its bass. This one is twice as long as the
// others. It climbs for eight bars, and in the next eight it stomps, builds up, opens wide and punches its way back to the top.
import { RATE, clamp } from "../../dsp.mjs";
import { knob } from "../electro.mjs";
import { grid } from "../score.mjs";
import { ANSWER, ANSWER_BELOW, ANSWER_CHORDS, BELOW, CHORDS, ROUND, TUNE, rhythm, turned, turnedBelow, whole } from "../theme.mjs";
import { KNIFE } from "../sketches/grind.mjs";
import { clipped } from "../sketches/hero.mjs";
import grind, { ENDING, carved } from "./grind.mjs";
import hero, { strum } from "./hero.mjs";

/** The guitars hit what the knife leaves: whole chords on its loud cuts, and one muted string where it stutters. */
const guitars = CHORDS.flatMap(({ bass }, bar) => {
  const cuts = (KNIFE[bar] ?? ENDING).replaceAll("X", "S").replaceAll("t", "m").replaceAll(/[xb]/g, "."); // Its own m, the middle of a chord, stays a muted string as well.
  return strum(cuts, bar * 4, bar === 7 ? bass - 12 : bass, { 1: 50, 4: 52 }[bar] ?? bass, 0.75);
});

/**
 * The second half, bar by bar. Four bars stomp at half the speed, and when the tune holds a note, everybody answers. A round can
 * start on the third of them as well, so the horns, the choir and a second voice come in there. Then comes a bar of the chant, one
 * that builds up, one where the church rings out in one piece, and three punches.
 */
const bars = (rows, play) => rows.flatMap((text, i) => play(text, ROUND + i * 4, ANSWER_CHORDS[i], i));
const drums = grid({
  kick:  "X...X.X.......X.|X...X.X.......X.|X...X.X.......X.|X...X.X.....X...|X..X..X.X...X...|X...X...X...X.X.|X...X...X...X.X.|X...X...X.......",
  clap:  "........X.......|........X.......|........X.......|........X.......|X..X..X.....X...|....X.......X...|....X.......X.x.|X...X...X.......",
  snare: "........X.......|........X.......|........X.......|........X.......|................|................|................|X...X...X.......",
  tom1:  "................|....X.X.X.......|....X...........|....X.X.X.....XX|X..X..X.........|................|................|X...X...X.......",
  tom2:  "................|................|................|............xx..|................|................|................|................",
  tom3:  "................|................|................|..........xx....|................|................|................|................",
  hat:   "x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-......|x...x...x-x-x-x-|x-x-x-x-x-x-x-x-|xxxxxxxxxxxxxxxx|............x...",
  open:  "..............x.|..............x.|..............x.|................|..........x...x.|..x...x...x...x.|................|................",
  ride:  "................|................|................|................|........x...x...|x...x...x...x...|X...X...X...X...|................",
  crash: "x...............|................|x...............|................|x...............|................|X...............|................",
}, { at: ROUND });
const march = [
  ...grid({ snare: "X.....o.X.....oo|X...X.X.XoxoXxXx|X.....o.X.....oo|X...X.X.Xoxoxxxx|X..X..X.X.oxX.ox" }, { at: ROUND }), ...grid({ snare: "o.oxo.oxoxoxxxxxxxXxXXXX" }, { at: ROUND + 20, step: 1 / 6 }),
  ...grid({ snare: "X.ooX.ooXoxoXxXx|X...X...X......." }, { at: ROUND + 24 }), ...grid({ snare: "ooxX" }, { at: ROUND + 31.5, step: 0.125 }),
];
const dirt = bars(["R...R.R.R.rR..O.", "R...R.R.R.RrOrOO", "R...R.R.R.rR..O.", "R...R.R.R.O.O.O.", "R..R..R.R.OrR.O.", "R.O.R.O.R.OrRrOO", "R.rOR.rORrOORrOO", "R...R...R.....rO"], (text, at, { bass }, bar) =>
  rhythm(text, at).map((hit, i) => ({
    at: hit.at, long: hit.sign === "r" ? 0.16 : Math.min(hit.gap, bar < 4 ? 1.3 : 0.75) * 0.82, pitch: bass - 12 + (hit.sign === "O" ? 12 : 0), loud: hit.sign === "r" ? 0.74 : 1, open: [0.45, 0.7, 1, 0.6][i % 4],
  })));
const mass = bars(ANSWER_CHORDS.map(() => ""), (_, at, { bass, notes }) => [bass + 12, ...notes, notes[0] + 12].map(pitch => ({ at, long: 3.98, pitch, loud: 0.9 })));
const pieces = bars(["X..x..X.X..x..bb", "X...X.X.X...tttt", "X..x..X.X..x..bb", "X...X.X.X.tttttt", "X..X..X.X.X.X...", "X.x.X.x.XxXxXxXx", "H...............", "Xx..Xx..Xx..bbbb"], (text, at, _, bar) => carved(text, at).map(piece => ({ ...piece, opens: bar === 5 })));
const ROOTS = [48, 43, 45, 43, 50, 40, 45, 47]; // Over a bass that isn't the chord's own root, the guitars are on the root.
const riffs = bars(["S.....S.S.......", "S...S.S.S...mmmm", "S.....S.S.......", "S...S.S.S.mmmmmm", "S..S..S.S.mmS.mm", "S.mmm.mmS.mmm.mm", "S.......S.mmS.mm", "S...S...S......."], (text, at, { bass }, bar) => strum(text, at, bass, ROOTS[bar], bar === 7 ? 0.55 : 2));
const horns = bars(["", "....X.X.X.......", "X.....X.X.......", "....X.X.X.......", "X..X..X.X.......", "X...............", "X.......X.......", "X...X...X......."], (text, at, { bass, notes }, bar) =>
  rhythm(text, at).flatMap(({ at: when, gap }) => [bass, ...notes.slice(0, 2)].map(pitch => ({ at: when, long: gap > 1.5 && bar !== 7 ? gap * 0.8 : 0.36, pitch, loud: 0.95 }))));
const choir = bars(["", "", "ah", "ah", "D", "ah", "AH", "ah"], (say, at, { notes }, bar) => (say === "D" ? [62, 74] : say ? [...notes, notes[0] + 12, ...(say === "AH" ? [notes[1] + 12] : [])] : []).map(pitch => ({ at, long: bar === 7 ? 2.4 : 3.88, pitch, loud: 0.95 })));
const shouts = [38, 46, 51.5, 60, 61, 62].map(at => ({ at, long: 0.6, pitch: 60, loud: at < 60 ? 0.9 : 0.95 }));

/** The marked pieces are behind a filter, which opens up while they play. */
const opening = play => (random, notes, seconds) => {
  const sound = play(random, notes, seconds), some = notes.filter(note => note.opens);
  if (!some.length) return sound;
  const from = some[0].at - 0.01, to = some.at(-1).at + some.at(-1).long, behind = knob(sound, t => 380 * 24 ** clamp((t - from) / (to - from), 0, 1), () => 0.45);
  return sound.map((side, ear) => side.map((x, i) => i >= from * RATE && i < to * RATE ? behind[ear][i] : x));
};

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
const tune = whole(turned(TUNE), ANSWER), below = whole(turnedBelow(BELOW), ANSWER_BELOW);
/** A part on this song's own fader. It plays what it plays in its own song and then the second half, unless it gets all its `notes` here. */
const at = (part, level, answer, changes) => ({ ...part, level, notes: [...part.notes, ...answer], ...changes });
const { parts: church } = grind, { parts: band } = hero;

export default {
  ...grind, title: "Anthem", beats: 2 * ROUND, hall: { seconds: 2.3, size: 1.2, dark: 4900, low: 190, before: 0.019 }, echo: hero.echo,
  layers: { band: ["drums", "march", "dirt", "pieces", "guitars"], tune: ["trumpets", "french", "seconds", "horns"], close: ["twins", "choir", "shouts"] },
  parts: {
    drums: at(church.drums, church.drums.level, drums), dirt: at(church.dirt, church.dirt.level, dirt), pieces: at(church.pieces, church.pieces.level, [...mass, ...pieces], { play: opening(church.pieces.play) }),
    march: at(band.march, -25, march), guitars: { ...band.guitars, level: -19, notes: [...guitars, ...riffs] },
    trumpets: { ...band.trumpets, level: -13.5, notes: clipped(tune) }, french: { ...band.french, level: -17.5, notes: up(clipped(tune), -12) },
    seconds: { ...band.seconds, level: -18.5, notes: clipped(below).filter(note => (note.at > 15 && note.at < 31) || note.at > 38) }, horns: at(band.horns, -18, horns),
    twins: { ...band.twins, level: -14, notes: [...tune, ...below.map(note => ({ ...note, second: true }))] }, choir: at(band.choir, -15, choir), shouts: at(band.shouts, -15, shouts),
  },
};
