// The church and the chainsaw in a match: the third sketch, going round and round.
import film, { KNIFE } from "../sketches/grind.mjs";
import { flatten } from "../electro.mjs";
import { glue } from "../desk.mjs";
import { grid } from "../score.mjs";
import { BEAT, CHORDS, FORM, ROUND, TEMPO, TUNE, fromFilm, rhythm, stretch, turned } from "../theme.mjs";

const LAST = 28, E = CHORDS[7].bass - 12;

/** A piece cut out of the church comes from a moment in the film. In a match it comes from so many beats before or after itself. */
const loose = { ...film, parts: { ...film.parts, pieces: { ...film.parts.pieces, notes: film.parts.pieces.notes.map(note => note.piece ? { ...note, shift: note.from - FORM.intro - note.at } : note) } } };
const part = fromFilm(loose), before = (name, beat) => stretch(loose.parts[name].notes, 0, beat);
const up = (notes, steps, loud = 1) => notes.map(note => ({ ...note, pitch: note.pitch + steps, loud: note.loud * loud }));

const drums = [
  ...before("drums", LAST).filter(hit => hit.drum !== "crash" || hit.at % 16 === 0),
  ...grid({ kick: "X...X...X...X...", clap: "....X.....x.xx..", hat: "x-x-x-x-x-x-....", open: "..x...x...x.....", crash: "x..............." }, { at: LAST }),
  ...grid({ kick: "....x...", clap: "..x...xx" }, { at: 31, step: 0.125 }),
];

/** In the last bar the bass climbs out of the hole, so that it can drop back in. */
const dirt = [
  ...before("dirt", LAST), ...rhythm("R..rR.O.", LAST).map((hit, i) => ({ at: hit.at, long: hit.sign === "r" ? 0.16 : Math.min(hit.gap, 0.75) * 0.82, pitch: E + (hit.sign === "O" ? 12 : 0), loud: hit.sign === "r" ? 0.74 : 1, open: [0.45, 0.7, 1, 0.6][i] })),
  ...[0, 2, 4, 7].map((steps, i) => ({ at: 30 + i / 2, long: 0.36, pitch: E + steps, loud: 1, open: 0.55 + i * 0.15 })),
];

/** One more bar for the knife, with the letters of KNIFE. H is a chord it leaves alone until the next letter. */
export const carved = (text, bar) => rhythm(text, bar).flatMap(({ at, sign, gap }) => {
  const from = bar + 0.01, piece = { piece: true, long: sign === "H" ? gap * 0.97 : 0.235, back: sign === "b", loud: "XH".includes(sign) ? 1 : 0.8 }, off = (when, where) => ({ at: when, shift: where - when });
  return sign === "t" ? [{ ...piece, ...off(at, from), long: 0.105 }, { ...piece, ...off(at + 0.125, from), long: 0.105, loud: 0.7 }] : [{ ...piece, ...off(at, from + ({ X: 0, H: 0, m: 1 }[sign] ?? 0.25)) }];
});
/** The last bar gets two stabs and a long stutter, which stops for the tune's run-up. */
export const ENDING = "X.xX.xX.tttttt..";
const pieces = [...before("pieces", LAST), ...before("pieces", ROUND).filter(note => note.at >= LAST && !note.piece), ...carved(ENDING, LAST)];

export default {
  title: "Grind in a match", tempo: TEMPO, beats: ROUND, hop: 0.5, hall: film.hall, echo: film.echo, master: film.master,
  finish: sound => flatten(glue(sound, { threshold: -16, ratio: 3, attack: 0.012, release: 0.1 }), 0.62),
  layers: { band: ["drums", "dirt", "pieces"], tune: ["organ"], close: ["choir", "saw", "toccata", "air"] },
  parts: {
    drums: part("drums", { notes: drums }), dirt: part("dirt", { notes: dirt }),
    pieces: part("pieces", { notes: pieces, play: (random, notes, seconds) => film.parts.pieces.play(random, notes.map(note => note.piece ? { ...note, from: note.at / BEAT + note.shift + FORM.intro } : note), seconds) }),
    organ: part("organ", { notes: [...turned(TUNE), ...up(turned(TUNE), -12), ...up(turned(TUNE), 12, 0.6)], ride: beat => beat >= 16 && beat < LAST ? -1.5 : 0 }),
    choir: part("choir", { notes: [-12, 0, 12].flatMap(steps => up(turned(TUNE), steps, steps > 0 ? 0.7 : 1).map(note => ({ ...note, long: note.long * 0.94, say: "ah" }))) }),
    saw: part("saw", { notes: turned(TUNE) }), toccata: part("toccata"), air: part("air"),
  },
};
