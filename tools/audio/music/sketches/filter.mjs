// Sketch B: somebody found a disco record in the canyon and plays it through one big filter, and a robot sings along.
import { amp, drummer, guitar, kit, lead, sweep } from "../band.mjs";
import { both, chorus } from "../desk.mjs";
import { crush, growl, knob, machine, phaser, robot, stack, strings } from "../electro.mjs";
import { RATE, add, clamp, filter, level, mix } from "../../dsp.mjs";
import { grid, pitch } from "../score.mjs";
import { BELOW, FANFARE, FANFARE_BELOW, FORM, ROAD, TEMPO, TUNE, filmed as straight, rhythm, sung } from "../theme.mjs";

/** Every second sixteenth comes a touch late. That's what makes hips move. */
export const swung = notes => notes.map(note => Math.abs(note.at * 4 % 2) === 1 ? { ...note, at: note.at + 0.036 } : note);
const filmed = notes => straight(swung(notes));

const up = (notes, steps) => notes.map(note => ({ ...note, pitch: note.pitch + steps }));
const voiced = text => text.split(" ").map(pitch);

/** The chords of the theme, dressed for a night out: [beat, notes, beats]. */
export const VOICES = ["D4 F#4 G4 B4", "A3 D4 E4 F#4", "B3 D4 F#4 A4", "C4 E4 G4 B4", "B3 D4 E4 G4", "E4 G4 B4 D5", "F#4 A4 C5 E5", "E4 G#4 B4 E5"].map(voiced);
const RECORD = [
  [FORM.intro, VOICES[6], 4], ...VOICES.map((notes, i) => [i * 4, notes, 4]), [FORM.again, VOICES[0], 4], [FORM.again + 4, VOICES[1], 4],
  [FORM.fanfare, VOICES[0], 2], [FORM.fanfare + 2, voiced("D4 F#4 A4 E5"), 2], [FORM.fanfare + 4, voiced("E4 G#4 B4 D#5"), 4], [FORM.end, voiced("E4 G#4 B4 E5"), 3],
];
const played = make => RECORD.flatMap(([at, notes, beats]) => make(notes, at, beats));
const cut = (text, at, beats) => rhythm(text, at).filter(hit => hit.at < at + beats);

export const stab = (notes, at, beats) => cut("X..x..X...x.X.x.", at, beats).flatMap(hit => notes.map(p => ({ at: hit.at, long: Math.min(hit.gap, 0.75) * 0.8, pitch: p, loud: hit.loud })));
const stabs = played((notes, at, beats) => at === FORM.end || at === 28 ? notes.map(p => ({ at, long: beats * 0.9, pitch: p, loud: 0.95 })) : stab(notes, at, beats));
export const scratch = (notes, at, beats) => cut("--X-xo-X--x-Xo-x", at, beats).flatMap(hit => notes.slice(1).map((p, i) => ({
  at: hit.at, long: hit.loud < 0.4 ? 0.05 : 0.16, pitch: p + 12, loud: hit.loud, string: i, order: i, mute: hit.loud < 0.4 ? 0.95 : 0.25 })));
const chank = played((notes, at, beats) => at === 28 || at === FORM.end ? [] : scratch(notes, at, beats));
const bows = played((notes, at, beats) => [0, 12].map(steps => ({ at, long: beats * 0.96, pitch: notes.at(-1) + steps, loud: steps ? 0.7 : 0.9 })));

const slap = ROAD.flatMap(([at, chord, beats]) => (at === 28 || at === FORM.end ? cut("X...", at, beats) : cut(at % 8 === 4 ? "X.xO.xO.X.xO.OxO" : "X.xO.xO.X.xO.xO.", at, beats)).map(hit => ({
  at: hit.at, long: at === 28 ? 2.2 : at === FORM.end ? 3 : Math.min(hit.gap, 0.5) * 0.8, pitch: chord.bass - 12 + (hit.sign === "O" ? 12 : 0), loud: hit.loud, open: hit.sign === "O" ? 0.9 : 0.5 })));

/** What the robot sings. It's the only thing it knows. */
export const WORDS = "bro | fu go go oh bro | fu go go oh bro | fu go go oh bro | fu go go yeah | go go go bro fu yeah | go go go bro fu yeah | go go go go go bro | fu".replaceAll("|", " ").split(/\s+/);
const CHEER = "fu go go oh bro | go go go fu | fu".replaceAll("|", " ").split(/\s+/);
export const said = (notes, words) => notes.map((note, i) => ({ ...note, say: words[i] }));
/** The robot's mouth, sound by sound: three resonances in Hz each. Found by trying some 1300 mouths on a speech recogniser. */
const MOUTH = { shut: [269, 982, 2000], r: [385, 1081, 1655], o: [473, 1060, 2403], O: [330, 742, 2403], f: [388, 1635, 2480], u: [323, 945, 2368], g: [302, 2300, 2332] };
const VOICE = { mouth: MOUTH, hiss: 0.7, lips: 1.43, air: 0.1, bright: 4.3, wide: 1.13, pace: 0.93, push: 1.03 };
const verse = said(TUNE, WORDS), voices = up(sung(verse, said(FANFARE, CHEER)), -12), harmony = up(sung(said(BELOW, WORDS), said(FANFARE_BELOW, CHEER)), -12);

const beat = (at, extra = {}) => grid({ kick: "X...X...X...X...", clap: "....X.......X...", open: "..x...x...x...x.", shaker: "o-x-o-x-o-x-o-x-", ...extra }, { at });
const drums = [
  ...grid({ kick: "X...X...X.......", clap: "....X..........." }, { at: FORM.intro }),
  ...[0, 1, 2, 3, 4, 5].flatMap(bar => beat(bar * 4, bar === 3 ? { kick: "X...X...X...X.X.", clap: "....X.......X..x" } : {})),
  ...grid({ kick: "X...X...X...X...", clap: "x...x...x.x.xxxx", open: "..x...x...x...x." }, { at: 24 }), ...grid({ kick: "X", clap: "X" }, { at: 28 }), ...grid({ clap: "o.o.xxXX" }, { at: 30.5, step: 0.125 }),
  ...beat(FORM.again, { ride: "..x...x...x...x." }), ...beat(FORM.again + 4, { ride: "..x...x...x...x." }), ...beat(FORM.fanfare, { ride: "..x...x...x...x." }),
  ...grid({ kick: "X..X..X.X...X...", clap: "X..X..X.X...x.xX", open: "..............x." }, { at: FORM.fanfare + 4 }), ...grid({ kick: "X", clap: "X" }, { at: FORM.end }),
  ...[0, 7, 16, 18, 28, FORM.again, FORM.fanfare, FORM.end].map(at => ({ at, long: 0.25, drum: "crash", loud: at === 7 || at === 18 ? 0.6 : 0.85 })),
];
const loop = ROAD.filter(([at]) => at !== 28 && at !== FORM.end).flatMap(([at, , beats]) => grid({ kick: "x.....x.x.......", snare: "....X..-.-..X..-", hat: "xoxoxoxoxoxoxoxo", open: "..............x." }, { at }).filter(hit => hit.at < at + beats));

/** Where the filter stands: it opens from GO on, nods along with the beat, dives in the build-up and is wide open after it. */
const opened = beat => {
  const path = [[-4, 9000], [0, 900], [4, 2300], [8, 5200], [15, 9500], [24, 11000], [27.8, 1500], [28, 5000], [30, 420], [31.9, 5200], [32, 13000], [60, 13000]];
  const next = path.findIndex(([at]) => at > beat), [a, from] = path[next - 1], [b, to] = path[next];
  return from * (to / from) ** ((beat - a) / (b - a)) * 2 ** (0.35 * Math.sin(2 * Math.PI * (beat * 2 - 0.25)));
};

export default {
  title: "Filter", tempo: TEMPO, beats: FORM.end - FORM.intro + 4, tail: 1.2,
  hall: { seconds: 1.5, size: 0.9, dark: 5600, low: 220, before: 0.012 },
  echo: { beats: 0.75, back: 0.38, dark: 3600, thin: 400 },
  master: { loud: -14, low: 0.4, air: 2.4 },
  stutters: [
    { until: 7, cuts: [[7, 0.25, 6.5]] }, { until: 18, cuts: [[17.5, 0.25, 17], [18, 0.125, 17]] },
    { until: FORM.fanfare, rise: 1.6, loud: 2, cuts: [[38, 0.5, 35.75], [39, 0.25, 36], [39.5, 0.125, 36], [39.75, 0.0625, 36]] },
  ],
  parts: {
    drums: { level: -14.5, hall: -22, notes: filmed(drums), play: (random, notes, seconds) => drummer(random, machine(random, { kick: { low: 50, high: 230, push: 2.6, click: 0.7, tau: 0.09 }, clap: { shut: 0.15, room: 0.45, low: 210 }, cymbals: {} }), notes, seconds, { loose: 0, trim: { shaker: -1.5, ride: 0, open: 2 } }) },
    slap: { level: -18, notes: filmed(slap), pump: { depth: 0.6, hold: 0.02, back: 0.17 }, eq: [[95, 1.5, 0.9], [300, -2, 1]], play: (random, notes, seconds) => both(growl(random, notes, seconds, { deep: 0.5, slap: 0.9, gain: 6, bite: 2600, ring: 0.5, top: 5600 })) },
    record: {
      level: -17.5, hall: -20, pump: { depth: 0.8, hold: 0.035, back: 0.24 }, eq: [[480, -2.5, 0.8], [2700, 3, 0.7]],
      notes: filmed([...stabs.map(n => ({ ...n, on: "stabs" })), ...chank.map(n => ({ ...n, on: "chank" })), ...bows.map(n => ({ ...n, on: "bows" })), ...loop.map(n => ({ ...n, on: "loop" }))]),
      play: (random, notes, seconds, { open = opened, whistle = b => b < 8 ? mix(0.5, 0.3, clamp(b / 8, 0, 1)) : b > 24 && b < 32 ? 0.55 : 0.18, turns = 0.18 } = {}) => {
        const on = name => notes.filter(note => note.on === name), beat = 60 / TEMPO;
        const old = kit(random, { kick: 58, snare: 190 });
        const band = [
          [stack(random, on("stabs"), seconds, { apart: 16, open: 4200, snap: 5200 }), 0], [chorus(both(filter(amp(guitar(random, on("chank"), seconds, { pickup: 0.11, high: 0.4 }), { push: 1.3, thin: 260 }), "band", 1700, 0.35)), { wet: 0.4 }), -1],
          [strings(random, on("bows"), seconds, { attack: 0.03, players: 6 }), -5], [drummer(random, old, on("loop"), seconds, { loose: 0.004, trim: { open: -3 } }), -5],
        ];
        const loudest = side => Math.sqrt(side.reduce((sum, x) => sum + x * x, 0) / side.length) + 1e-9, out = [0, 1].map(() => new Float64Array(Math.round(seconds * RATE)));
        for (const [sound, db] of band) { const gain = level(db - 20) / loudest(sound[0]); sound.forEach((side, i) => add(out[i], side, 0, gain)); }
        const swirl = phaser(crush(out, { bits: 12 }), { rate: turns, wet: 0.45 });
        return knob(swirl, t => clamp(open(t / beat + FORM.intro), 120, 16000), t => whistle(t / beat + FORM.intro));
      },
    },
    robot: { level: -15, hall: -15, echo: -15, notes: filmed(voices), ride: beat => beat >= FORM.again - FORM.intro - 1 ? 1.5 : 0, play: (random, notes, seconds) => robot(random, notes, seconds, { ...VOICE, under: [[0, 1], [12, 0.43], [-12, 0.92]] }) },
    robots: { level: -20, hall: -12, notes: filmed(harmony.filter(note => note.at > 15.9)), eq: [[300, -2, 0.9]], play: (random, notes, seconds) => robot(random, notes, seconds, { ...VOICE, under: [[0, 1], [12, 0.5]], apart: 16 }) },
    line: { level: -20, hall: -12, echo: -12, eq: [[600, -4, 0.7], [2100, 3, 0.8]], notes: filmed(sung(TUNE, FANFARE).filter(note => note.at > 15.9)), pump: { depth: 0.25 }, play: (random, notes, seconds) => chorus(both(lead(random, notes, seconds, { wave: [0, 1, 0.5], open: 3200, pluck: 5200, close: 0.2, ring: 0.35, glide: 0.028, release: 0.05 })), { wet: 0.5 }) },
    air: { level: -25, hall: -12, notes: filmed([{ at: 24, long: 4, loud: 0.7 }, { at: 29, long: 3, loud: 1 }]), play: (random, notes, seconds) => sweep(random, notes, seconds) },
  },
};
