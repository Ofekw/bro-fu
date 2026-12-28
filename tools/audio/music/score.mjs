// Writing music down. Times are in beats here, and turn into seconds only when a part is played.
//
// A note is { at, long, pitch, loud }: when it starts, how many beats it lasts, a MIDI number and how
// hard it is played, from 0 to 1. Parts add what they need, such as which string a guitar plays it on.
const LETTERS = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };

/** "F#4" to 66. Middle C is C4. */
export function pitch(name) {
  const parts = /^([A-G])([#b]?)(-?\d)$/.exec(name);
  if (!parts) throw new Error(`"${name}" isn't a note.`);
  return 12 * (Number(parts[3]) + 1) + LETTERS[parts[1]] + (parts[2] === "#" ? 1 : parts[2] === "b" ? -1 : 0);
}

const MARKS = { "!": 1.22, ",": 0.72 }; // Harder and softer than the notes around it.
const loudness = (marks, usual) => Math.min(1, [...marks].reduce((loud, mark) => loud * (MARKS[mark] ?? 1), usual));

/**
 * One note after another: "E5*1.5 F#5*.5 -*2 G#5~*4". The number is how many beats it lasts, - is a
 * rest, ~ slides from the note before, ! is harder, and , is softer. Bar lines are only for reading.
 * `fills` is how many beats it should come to, and `step` how many beats one count lasts.
 */
export function line(text, { at = 0, loud = 0.78, up = 0, step = 1, fills } = {}) {
  const notes = [];
  let now = at;
  for (const word of text.split(/[\s|]+/).filter(Boolean)) {
    const [, name, before, beats = "1", after] = /^(-|[A-G][#b]?-?\d)([~!,]*)(?:\*(\d*\.?\d+))?([~!,]*)$/.exec(word) ?? [];
    if (!name) throw new Error(`"${word}" isn't a note.`);
    const long = Number(beats) * step, marks = before + after;
    if (name !== "-") notes.push({ at: now, long, pitch: pitch(name) + up, loud: loudness(marks, loud), slide: marks.includes("~") });
    now += long;
  }
  if (fills && Math.abs(now - at - fills) > 1e-6) throw new Error(`"${text}" lasts ${now - at} beats, not ${fills}.`);
  return notes;
}

/** Chords held under everything: "A2 E3 B3 C#4*8 | ...". The number is how many beats the chord lasts. */
export function chords(text, { at = 0, loud = 0.7 } = {}) {
  let now = at;
  return text.split("|").flatMap(bar => {
    const [names, beats] = bar.trim().split("*");
    const start = now, long = Number(beats);
    now += long;
    return names.trim().split(/\s+/).map(name => ({ at: start, long, pitch: pitch(name), loud }));
  });
}

const OPEN = ["E2", "A2", "D3", "G3", "B3", "E4"].map(pitch);

/**
 * A guitar part. `shape` is six frets from the low string up, such as "x 0 7 6 0 0", and `pattern` says
 * which strings to pick on each step: 6 is the lowest, 1 the highest, 21 both at once, . a rest. A
 * string rings until it's picked again or the shape changes.
 */
export function pick(shape, pattern, { at = 0, step = 0.5, loud = 0.7, up = 0, open = OPEN, long, mute = 0 } = {}) {
  const frets = shape.trim().split(/\s+/);
  const steps = pattern.trim().split(/[\s|]+/);
  const end = at + steps.length * step, ringing = {}, notes = [];
  steps.forEach((word, i) => {
    const [, strings, marks] = /^([1-6.]+)([!,]*)$/.exec(word) ?? [];
    if (!strings) throw new Error(`"${word}" isn't a pick.`);
    const now = at + i * step;
    [...strings.replaceAll(".", "")].forEach((digit, order) => {
      const string = 6 - Number(digit), fret = frets[string];
      if (fret === "x") throw new Error(`Nothing is held on string ${digit} of "${shape}".`);
      if (ringing[string]) ringing[string].long = now - ringing[string].at;
      const note = { at: now, long: long ?? end - now, pitch: open[string] + Number(fret) + up, loud: loudness(marks, loud), string, order, mute };
      if (long === undefined) ringing[string] = note;
      notes.push(note);
    });
  });
  return notes;
}

const HITS = { X: 1, x: 0.8, o: 0.55, "-": 0.3 };

/**
 * Drums on a grid, one row for each: { kick: "x...x...", snare: "....X..-" }. X is hardest, then x, o
 * and -, a dot is silence, and spaces and bar lines are only for reading.
 */
export function grid(rows, { at = 0, step = 0.25 } = {}) {
  return Object.entries(rows).flatMap(([drum, row]) => [...row.replace(/[\s|]/g, "")].flatMap((mark, i) => {
    if (mark === ".") return [];
    if (!(mark in HITS)) throw new Error(`"${mark}" isn't a hit.`);
    return [{ at: at + i * step, long: step, drum, loud: HITS[mark] }];
  }));
}

/**
 * A rhythm in sixteenths, "X.xx x.xx": X is loud, x normal, o soft and - barely there. Any other letter is a sound of its
 * own, and spaces are only for the eye. Gives [{at, sign, loud, gap}], where `gap` is how many beats it is to the next one.
 */
export function rhythm(text, at = 0, step = 0.25) {
  const signs = [...text.replaceAll(/[ |]/g, "")], hits = [];
  signs.forEach((sign, i) => sign !== "." && hits.push({ at: at + i * step, sign, loud: { X: 1, x: 0.78, o: 0.56, "-": 0.34 }[sign] ?? 0.85 }));
  return hits.map((hit, i) => ({ ...hit, gap: (hits[i + 1]?.at ?? at + signs.length * step) - hit.at }));
}

/** The same notes again and again, every `beats`. */
export const again = (notes, times, beats) =>
  Array.from({ length: times }, (_, i) => notes.map(note => ({ ...note, at: note.at + i * beats }))).flat();

export const later = (notes, beats) => notes.map(note => ({ ...note, at: note.at + beats }));
