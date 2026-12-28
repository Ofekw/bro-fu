// The hero in a match: the first sketch, going round and round. The guitars only play the tune once it gets close.
import film, { clipped } from "../sketches/hero.mjs";
import { grid } from "../score.mjs";
import { BELOW, CHORDS, ROUND, TEMPO, TUNE, fromFilm, rhythm, stretch, turned, turnedBelow } from "../theme.mjs";

const part = fromFilm(film), up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
const before = (name, beat) => stretch(film.parts[name].notes, 0, beat);
const LAST = 28, E = CHORDS[7].bass; // In a match the drums don't stop for the last bar. They roll back into the first one.

/** Whole chords on S, and one muted string on m. */
export const strum = (text, at, root, top = root, longest = 1.6) => rhythm(text, at).flatMap(hit => hit.sign === "m"
  ? [{ at: hit.at, long: 0.22, pitch: root, loud: 0.66, string: 0, mute: 0.92 }]
  : [0, 7, 12].map((steps, i) => ({ at: hit.at, long: Math.min(hit.gap, longest) * 0.92, pitch: top + steps, loud: 0.95, string: i, order: i })));

const drums = [
  ...before("drums", LAST).filter(hit => hit.drum !== "crash" || hit.at % 16 === 0),
  ...grid({ kick: "X...X...X...X...", clap: "....X.......x...", open: "..x...x...x.....", hat: "x.-ox.-ox.-o....", crash: "x..............." }, { at: LAST }),
  ...grid({ tom3: "xx......", tom2: "..xx....", tom1: "....XX.." }, { at: 30.75, step: 0.125 }),
];
const march = [...before("march", LAST), ...grid({ snare: "X.ooX.ooX.o....." }, { at: LAST }), ...grid({ snare: "--ooooxx" }, { at: 30.75, step: 0.125 })];
const low = [...before("low", LAST), ...rhythm("X.xo X.xo X.xo X.xo", LAST).map(hit => ({
  at: hit.at, long: hit.gap * 0.86, pitch: E - 12 + (hit.sign === "x" ? 12 : 0), loud: hit.loud, open: hit.sign === "X" ? 0.55 : 0.8,
}))];

/** They sing the whole way round here, and so do the guitars. */
const choir = CHORDS.flatMap((chord, bar) => [...chord.notes, chord.notes[0] + 12].map(pitch => ({ at: bar * 4, long: 3.88, pitch, loud: bar < 4 ? 0.85 : 0.95 })));
const shouts = [[3, 0.85], [7, 0.85], [11, 0.9], [19.5, 0.9], [23.5, 0.95], [27.5, 1]].map(([at, loud]) => ({ at, long: 0.6, pitch: 60, loud }));

export default {
  title: "Hero in a match", tempo: TEMPO, beats: ROUND, hop: 0.5, hall: film.hall, echo: film.echo, master: film.master,
  layers: { band: ["drums", "march", "low", "guitars"], tune: ["trumpets", "french", "seconds", "horns"], close: ["twins", "choir", "shouts"] },
  parts: {
    drums: part("drums", { notes: drums }), march: part("march", { notes: march }), low: part("low", { notes: low }),
    guitars: part("guitars", { notes: [...before("guitars", LAST), ...strum("S..S ..S. S.mm mmmm", LAST, E - 12, E)] }),
    trumpets: part("trumpets", { notes: clipped(turned(TUNE)) }), french: part("french", { notes: up(clipped(turned(TUNE)), -12) }),
    seconds: part("seconds", { notes: clipped(turnedBelow(BELOW)).filter(note => note.at > 15 && note.at < 31) }), horns: part("horns"),
    choir: part("choir", { notes: choir }), shouts: part("shouts", { notes: shouts }),
    twins: part("twins", { bow: -4, notes: [...turned(TUNE), ...turnedBelow(BELOW).map(note => ({ ...note, second: true }))] }),
  },
};
