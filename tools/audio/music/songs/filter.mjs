// The disco record and the robot in a match: the second sketch, going round and round.
import film, { VOICES, WORDS, said, scratch, stab, swung } from "../sketches/filter.mjs";
import { grid } from "../score.mjs";
import { BELOW, CHORDS, FORM, ROUND, TEMPO, TUNE, fromFilm, rhythm, stretch, turned, turnedBelow } from "../theme.mjs";

const LAST = 28, part = fromFilm(film), before = (name, beat) => stretch(film.parts[name].notes, 0, beat);
const down = notes => notes.map(note => ({ ...note, pitch: note.pitch - 12 }));

const drums = [
  ...before("drums", LAST).filter(hit => hit.drum !== "crash" || hit.at % 16 === 0),
  ...swung(grid({ kick: "X...X...X...X...", clap: "....X.......X...", open: "..x...x...x...x.", shaker: "o-x-o-x-o-x-o-x-", crash: "x..............." }, { at: LAST })), ...grid({ clap: "o.o.xxXX" }, { at: 30.5, step: 0.125 }),
];
const slap = [...before("slap", LAST), ...swung(rhythm("X.xO.xO.X.xO.OxO", LAST).map(hit => ({
  at: hit.at, long: Math.min(hit.gap, 0.5) * 0.8, pitch: CHORDS[7].bass - 12 + (hit.sign === "O" ? 12 : 0), loud: hit.loud, open: hit.sign === "O" ? 0.9 : 0.5 })))];
const on = (name, notes) => swung(notes).map(note => ({ ...note, on: name }));
const record = [
  ...before("record", LAST), ...on("stabs", stab(VOICES[7], LAST, 4)), ...on("chank", scratch(VOICES[7], LAST, 4)), ...on("bows", [0, 12].map(steps => ({ at: LAST, long: 3.84, pitch: VOICES[7].at(-1) + steps, loud: steps ? 0.7 : 0.9 }))),
  ...on("loop", grid({ kick: "x.....x.x.......", snare: "....X..-.-..X..-", hat: "xoxoxoxoxoxoxoxo", open: "..............x." }, { at: LAST })),
];

/** The filter nods along with the beat, and before the first bar comes round again it dives and opens up. */
const PATH = [[-4, 9000], [0, 12500], [24, 11000], [28, 3200], [30, 900], [31.8, 9000], [32, 12500], [60, 12500]];
const open = beat => {
  const next = PATH.findIndex(([at]) => at > beat), [a, from] = PATH[next - 1], [b, to] = PATH[next];
  return from * (to / from) ** ((beat - a) / (b - a)) * 2 ** (0.35 * Math.sin(2 * Math.PI * (beat * 2 - 0.25)));
};

export default {
  title: "Filter in a match", tempo: TEMPO, beats: ROUND, hop: 0.5, hall: film.hall, echo: film.echo, master: film.master,
  layers: { band: ["drums", "slap", "record"], tune: ["robot"], close: ["robots", "line", "air"] },
  parts: {
    drums: part("drums", { notes: drums }), slap: part("slap", { notes: slap }),
    // The film counts from a bar before GO, and a turn from one beat before its first.
    record: part("record", { notes: record, play: (random, notes, seconds) => film.parts.record.play(random, notes, seconds, { open: beat => open(beat - FORM.intro - 1), whistle: beat => beat - FORM.intro - 1 > 24 ? 0.5 : 0.18, turns: 3 * TEMPO / 60 / ROUND }) }),
    robot: part("robot", { bow: 1.5, notes: swung(down(turned(said(TUNE, WORDS)))) }),
    robots: part("robots", { notes: swung(down(turnedBelow(said(BELOW, WORDS)))) }), line: part("line", { notes: swung(turned(TUNE)) }),
    air: part("air"),
  },
};
