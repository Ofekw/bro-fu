// The hero's tune, and the chords under it. Times are in beats, and GO is beat 0.
import { line, pitch } from "./score.mjs";

export const TEMPO = 126, BEAT = 60 / TEMPO;

const sixteenths = { step: 0.25 };

/** The hero's tune, eight bars. It starts half a beat early. */
export const TUNE = line(`E4*2 |
  B4*6 A4*2 B4*2 D5*4 D5*2 | A4*6 G4*2 A4*2 B4*4 G4*2 | B4*6 A4*2 B4*2 D5*4 D5*2 | C5*6 B4*2 C5*2 E5*4 -*2 |
  B4*3 B4*3 B4*2 A4*2 B4*2 D5*4 | C5*3 C5*3 C5*2 B4*2 C5*2 E5*4 | D5*3 D5*3 D5*2 C5*2 D5*2 F#5*4 | E5*8`, { at: -0.5, fills: 30.5, ...sixteenths });

/** A second voice right under it, note for note. */
export const BELOW = line(`B3*2 |
  G4*6 F#4*2 G4*2 B4*4 B4*2 | F#4*6 E4*2 F#4*2 G4*4 D4*2 | G4*6 F#4*2 G4*2 B4*4 B4*2 | A4*6 G4*2 A4*2 C5*4 -*2 |
  G4*3 G4*3 G4*2 F#4*2 G4*2 B4*4 | G4*3 G4*3 G4*2 G4*2 G4*2 C5*4 | A4*3 A4*3 A4*2 A4*2 A4*2 D5*4 | B4*8`, { at: -0.5, fills: 30.5, ...sixteenths });

/** A match goes round the eight bars again and again. */
export const ROUND = 32;

/** In a match the tune takes its run-up twice: into the first bar, and into the chant at beat 16, where a round can start as well. */
const turning = ([first, ...rest], before) => [...rest, { ...first, at: 15.5, pitch: pitch(before) }, { ...first, at: ROUND - 0.5 }].sort((a, b) => a.at - b.at);
export const turned = tune => turning(tune, "E4"), turnedBelow = tune => turning(tune, "C4");

const chord = (bass, notes) => ({ bass: pitch(bass), notes: notes.split(" ").map(pitch) });

/** One chord a bar. The bass climbs a whole octave under the tune, and the last chord is E major: the sun comes out. */
export const CHORDS = [
  chord("E2", "B3 E4 G4"), chord("F#2", "A3 D4 F#4"), chord("G2", "B3 D4 G4"), chord("A2", "C4 E4 A4"),
  chord("B2", "B3 E4 G4"), chord("C3", "C4 E4 G4"), chord("D3", "D4 F#4 A4"), chord("E3", "E4 G#4 B4"),
];

/**
 * The second half of a song that's twice as long. The bass takes the stairs back down, and the tune holds on to long notes. Then it
 * chants once more, but this time it goes on up, higher than it has ever been. It starts half a beat early as well, and ends with the
 * run-up into the first bar.
 */
export const ANSWER = line(`B4*2 |
  E5*6 D5*2 E5*4 G5*4 | D5*10 -*2 A4*2 B4*2 | C5*6 B4*2 C5*4 E5*4 | B4*10 -*2 F#4*2 G4*2 |
  D5*2 -*1 D5*1 -*2 D5*2 C5*2 D5*2 F#5*2 -*2 | E5*6 F#5*2 G5*8 | A5*6 G5*2 E5*4 C5*4 | B4*2 -*2 F#4*2 -*2 D#4*2 -*4 E4*2`, { at: ROUND - 0.5, fills: 32.5, ...sixteenths });
export const ANSWER_BELOW = line(`G4*2 |
  C5*6 B4*2 C5*4 E5*4 | B4*10 -*2 F#4*2 G4*2 | A4*6 G4*2 A4*4 C5*4 | G4*10 -*2 D4*2 E4*2 |
  A4*2 -*1 A4*1 -*2 A4*2 A4*2 A4*2 D5*2 -*2 | B4*6 D5*2 E5*8 | E5*6 E5*2 C5*4 A4*4 | F#4*2 -*2 D#4*2 -*2 B3*2 -*4 C4*2`, { at: ROUND - 0.5, fills: 32.5, ...sixteenths });
export const ANSWER_CHORDS = [
  chord("C3", "C4 E4 G4"), chord("B2", "B3 D4 G4"), chord("A2", "C4 E4 A4"), chord("G2", "B3 D4 G4"),
  chord("F#2", "A3 D4 F#4"), chord("E2", "B3 E4 G4"), chord("A2", "C4 E4 A4"), chord("B2", "B3 D#4 F#4"),
];

/** Both halves in a row. */
export const whole = (tune, answer) => [...tune.filter(note => note.at < ROUND - 1), ...answer];

/** The winner's version: two bars and one last chord. */
export const FANFARE = line("B4*6 A4*2 B4*2 D5*4 D5*2 | B4*3 G#4*3 B4*2 E5*8 | E5*8", sixteenths);
export const FANFARE_BELOW = line("G4*6 F#4*2 G4*2 A4*4 A4*2 | G#4*3 E4*3 G#4*2 B4*8 | B4*8", sixteenths);
export const FANFARE_CHORDS = [ // [beat, chord, beats]
  [0, chord("E2", "B3 E4 G4"), 2], [2, chord("D2", "A3 D4 F#4"), 2], [4, chord("E2", "B3 E4 G#4"), 4], [8, chord("E2", "B3 E4 G#4"), 2],
];

/**
 * A rhythm in sixteenths, "X.xx x.xx": X is loud, x normal, o soft and - barely there. Any other letter is a sound of its
 * own, and spaces are only for the eye. Gives [{at, sign, loud, gap}], where `gap` is how many beats it is to the next one.
 */
export function rhythm(text, at = 0, step = 0.25) {
  const signs = [...text.replaceAll(/[ |]/g, "")], hits = [];
  signs.forEach((sign, i) => sign !== "." && hits.push({ at: at + i * step, sign, loud: { X: 1, x: 0.78, o: 0.56, "-": 0.34 }[sign] ?? 0.85 }));
  return hits.map((hit, i) => ({ ...hit, gap: (hits[i + 1]?.at ?? at + signs.length * step) - hit.at }));
}

/** Where everything is in the film, in beats from GO: a bar from behind a wall, eight bars of tune, its second time, the fanfare. */
export const FORM = { intro: -4, again: 32, fanfare: 40, end: 48, over: 53 };

/** The same tune for the second time, as far as the last kill lets it get. */
export const ENCORE = 8;

/** Every chord of the film: [beat, chord, beats]. */
export const ROAD = [
  [FORM.intro, CHORDS[6], 4], ...CHORDS.map((c, i) => [i * 4, c, 4]), [FORM.again, CHORDS[0], 4], [FORM.again + 4, CHORDS[1], 4],
  ...FANFARE_CHORDS.map(([at, c, beats]) => [FORM.fanfare + at, c, beats]),
];

/** The tune, its second time and the fanfare in a row, for whoever carries it. */
export const sung = (tune, fanfare) => [
  ...tune, ...tune.filter(note => note.at < ENCORE - 0.6).map(note => ({ ...note, at: note.at + FORM.again })), ...fanfare.map(note => ({ ...note, at: note.at + FORM.fanfare })),
];

/** What a part of a film plays between two moments, in beats from GO. The times are counted from the first of them. */
export const stretch = (notes, from, to) => notes.filter(note => note.at >= from - FORM.intro && note.at < to - FORM.intro).map(note => ({ ...note, at: note.at + FORM.intro - from }));

/**
 * Makes the parts of a match out of those of a film: `part("drums", {...})` goes round the film's eight bars, or plays the `notes`
 * it's given, and has the film's fanfare for the `winner`. Faders that move with the film stay behind.
 */
export const fromFilm = film => (name, changes = {}) => {
  const { ride, ...part } = film.parts[name];
  return { ...part, notes: stretch(part.notes, 0, ROUND), winner: stretch(part.notes, FORM.fanfare, FORM.over), ...changes };
};

/** A song starts at 0, and the film's first bar comes before GO. */
export const filmed = notes => notes.map(note => ({ ...note, at: note.at - FORM.intro })).sort((a, b) => a.at - b.at);
