// The tune, the voice under it and the chords: everything that makes the soundtrack one song, whoever plays it. Times are in beats.
import { line, pitch } from "./score.mjs";

export const TEMPO = 126, BEAT = 60 / TEMPO;

const sixteenths = { step: 0.25 };

/**
 * Sixteen bars that go round and round. For four bars it climbs, for three it chants, and then the sun comes out. In the second
 * half it holds on to long notes, chants once more and goes on up, higher than it has ever been. A round starts on any half of a
 * phrase, so there's a note on the first beat of each. The last half a beat before a phrase is its run-up.
 */
export const TUNE = line(`
  B4*6 A4*2 B4*2 D5*4 D5*2 | A4*6 G4*2 A4*2 B4*4 G4*2 | B4*6 A4*2 B4*2 D5*4 D5*2 | C5*6 B4*2 C5*2 E5*4 E4*2 |
  B4*3 B4*3 B4*2 A4*2 B4*2 D5*4 | C5*3 C5*3 C5*2 B4*2 C5*2 E5*4 | D5*3 D5*3 D5*2 C5*2 D5*2 F#5*4 | E5*8 -*6 B4*2 |
  E5*6 D5*2 E5*4 G5*4 | D5*10 -*2 A4*2 B4*2 | C5*6 B4*2 C5*4 E5*4 | B4*10 -*2 F#4*2 G4*2 |
  D5*2 -*1 D5*1 -*2 D5*2 C5*2 D5*2 F#5*2 -*2 | E5*6 F#5*2 G5*8 | A5*6 G5*2 E5*4 C5*4 | B4*2 -*2 F#4*2 -*2 D#4*2 -*4 E4*2`, { fills: 64, ...sixteenths });

/** A second voice right under it, note for note. */
export const BELOW = line(`
  G4*6 F#4*2 G4*2 B4*4 B4*2 | F#4*6 E4*2 F#4*2 G4*4 D4*2 | G4*6 F#4*2 G4*2 B4*4 B4*2 | A4*6 G4*2 A4*2 C5*4 C4*2 |
  G4*3 G4*3 G4*2 F#4*2 G4*2 B4*4 | G4*3 G4*3 G4*2 G4*2 G4*2 C5*4 | A4*3 A4*3 A4*2 A4*2 A4*2 D5*4 | B4*8 -*6 G4*2 |
  C5*6 B4*2 C5*4 E5*4 | B4*10 -*2 F#4*2 G4*2 | A4*6 G4*2 A4*4 C5*4 | G4*10 -*2 D4*2 E4*2 |
  A4*2 -*1 A4*1 -*2 A4*2 A4*2 A4*2 D5*2 -*2 | B4*6 D5*2 E5*8 | E5*6 E5*2 C5*4 A4*4 | F#4*2 -*2 D#4*2 -*2 B3*2 -*4 C4*2`, { fills: 64, ...sixteenths });

const chord = (bass, notes) => ({ bass: pitch(bass), notes: notes.split(" ").map(pitch) });

/** One chord a bar. The bass climbs a whole octave under the tune, up to E major, and takes the stairs back down in the second half. */
export const CHORDS = [
  chord("E2", "B3 E4 G4"), chord("F#2", "A3 D4 F#4"), chord("G2", "B3 D4 G4"), chord("A2", "C4 E4 A4"),
  chord("B2", "B3 E4 G4"), chord("C3", "C4 E4 G4"), chord("D3", "D4 F#4 A4"), chord("E3", "E4 G#4 B4"),
  chord("C3", "C4 E4 G4"), chord("B2", "B3 D4 G4"), chord("A2", "C4 E4 A4"), chord("G2", "B3 D4 G4"),
  chord("F#2", "A3 D4 F#4"), chord("E2", "B3 E4 G4"), chord("A2", "C4 E4 A4"), chord("B2", "B3 D#4 F#4"),
];

/** The winner's version: two bars and one last chord. */
export const FANFARE = line("B4*6 A4*2 B4*2 D5*4 D5*2 | B4*3 G#4*3 B4*2 E5*8 | E5*8", sixteenths);
export const FANFARE_BELOW = line("G4*6 F#4*2 G4*2 A4*4 A4*2 | G#4*3 E4*3 G#4*2 B4*8 | B4*8", sixteenths);
export const FANFARE_CHORDS = [chord("E2", "B3 E4 G4"), chord("D2", "A3 D4 F#4"), chord("E2", "B3 E4 G#4"), chord("E2", "B3 E4 G#4")]; // On beats 0, 2, 4 and 8.
