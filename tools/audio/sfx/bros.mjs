// The bros' voices. Each of them only ever says one word, "bro", in his own way, so everybody knows by ear who it was.
// Major Broblem overdoes it. The Chosen Bro stays calm whatever happens, and time waits for him. Officer Brotocol says it
// over the police radio, and his joints click and whir. The Bro-800 says it in exactly the same way every single time.
import {
  Filter, RATE, TAU, add, blank, drive, fall, filter, make, mix, peak, rise, scale, seeded, shape, sum, tape, turning,
} from "../dsp.mjs";
import { clunk, lump, takes, thump } from "../parts.mjs";
import { along, throat } from "../voices.mjs";

// Their mouths. A search found the numbers: it tried a few thousand mouths until a speech recogniser read the right word.
// `r`, `o` and `shut` are the resonances of the r, of the o and of lips that close again, in hertz; `q` is how narrow they are
// and `bright` how loud the upper ones are.
// Major Broblem shouts, so his jaw hangs open and his voice is all edge. `cry` is how much lower his sobs begin.
export const MOUTHS = {
  chosen: {
    hz: 116, pop: 0.273, push: 1.59, lips: 0.0467, hum: 0.158, curl: 0.0522, glide: 0.0843,
    r: [381, 1110, 1330, 0.9], o: [495, 914, 2190], shut: [440, 826], q: [5.02, 13, 5.66], bright: [1.4, 0.336, 0.229], width: 0.0781, breath: 0.549, jitter: 0.003,
  },
  brotocol: {
    hz: 140, pop: 0.282, push: 1.23, lips: 0.0163, hum: 0.03, curl: 0.015, glide: 0.101,
    r: [373, 1270, 1340, 0.444], o: [668, 954, 2700], shut: [435, 620], q: [8.25, 11, 8.76], bright: [0.631, 0.769, 0.281], width: 0.0502, breath: 0.281, jitter: 0.00392,
  },
  broblem: {
    hz: 180, cry: 0.895, pop: 0.102, push: 3.67, lips: 0.03, hum: 0.03, curl: 0.0736, glide: 0.0834, rough: 0.305,
    r: [576, 1350, 1770, 0.9], o: [788, 1100, 2740], shut: [371, 833], q: [3.82, 7.35, 14.5], bright: [1.5, 2.52, 0.47], width: 0.0363, breath: 0.7, jitter: 0.00497,
  },
  bro800: {
    hz: 82.41, pop: 0.9, push: 2.91, lips: 0.0255, hum: 0.126, curl: 0.0705, glide: 0.0673, can: 0.382, late: 0.00309,
    r: [462, 1340, 1560, 0.797], o: [660, 1200, 2720], shut: [300, 755], q: [4.23, 9.99, 14.8], bright: [1.43, 1.4, 0.159], width: 0.0596, breath: 0.4, jitter: 0,
  },
};

/** Moves a mouth through rows of [seconds, first resonance, second, third, how loud] at the pitch `hz`. */
function speak(random, { q, bright, width, breath, jitter, push, rough }, long, hz, gain, rows) {
  const line = k => along(rows.map(row => [row[0], row[k]])), level = line(4);
  const mouth = [[line(1), q[0], 1.1], [line(2), q[1], bright[0]], [line(3), q[2], bright[1]], [3450, 10, bright[2]], [4300, 8, 0.6 * bright[2]]];
  return drive(throat(random, long, hz, mouth, { gain: t => level(t) * gain(t), width, breath, jitter, rough }), push, 0.18);
}

/** "Bro": lips shut, lips open, a tongue curled back for the r, and an oh that closes on its way out. */
function bro(random, who, long, hz, gain) {
  const { lips, hum, curl, glide, pop, r, o, shut } = who, open = lips + 0.014, back = open + curl, oh = back + glide;
  const said = speak(random, who, long, hz, gain, [
    [0, 230, 650, 1900, 0], [0.006, 230, 650, 1890, hum], [lips, 240, 680, 1800, hum], [open, 0.9 * r[0], 0.88 * r[1], 1.02 * r[2], r[3]], [back, ...r],
    [oh, ...o, 1], [mix(oh, long, 0.35), o[0], 0.97 * o[1], 0.993 * o[2], 1], [long, ...shut, 0.98 * o[2], 1],
  ]);
  const burst = add(make(0.03, t => Math.sin(TAU * (190 - 1500 * t) * t) * fall(t, 0.006) * rise(t, 0.001)), filter(make(0.012, t => random.noise() * fall(t, 0.002)), "band", 850, 0.9), 0, 1.2);
  return add(said, burst, lips - 0.002, pop);
}

const even = (sound, to = 0.7) => scale(sound, to / Math.max(1e-9, peak(sound)));

// --- The Chosen Bro ---

/** Nothing makes him raise his voice. He lets the word go, and the last of his breath goes after it. */
function easy(random, who, long, hz) {
  const left = 0.18, out = blank(long + left), low = new Filter(), high = new Filter();
  add(out, even(bro(random, who, long, hz, t => mix(1, 0.6, t / long) * rise(long - t, 0.2)), 1));
  // It leaves between the same lips, so it's his breath and not the wind.
  return add(out, make(long + left, t => {
    const x = random.noise();
    return (low.step(x, who.shut[0], 2.5).band + 0.6 * high.step(x, who.o[1], 2.5).band) * rise(t - 0.5 * long, 0.3 * long) * rise(long + left - t, left) ** 1.5;
  }), 0, 0.5);
}

/** Somebody has just come apart in front of him. "Bro." */
export function shrug(random, who, k = 0) {
  const [long, from, to] = [[0.5, 1.06, 0.78], [0.44, 1, 0.8], [0.6, 1.02, 0.74]][k], pitch = along([[0, from], [0.4 * long, 0.95 * from], [long, to]]);
  return easy(random, who, long, t => who.hz * pitch(t));
}

/** They got his sword. Not bad. "Brooo." */
export function accepts(random, who, k = 0) {
  const [long, top, curl] = [[0.72, 1.28, who.curl], [0.62, 1.2, 0.065]][k], pitch = along([[0, 0.9], [0.14, 0.98], [0.5 * long, top], [long, 0.84]]);
  return easy(random, { ...who, curl }, long, t => who.hz * pitch(t));
}

/** Time waits for him, voice and all, and the more he's won the longer: "Brooooo..." By the end it only goes this `slow`. */
export function waits(random, who, long, slow) {
  const from = 0.272 * long, speed = along([[0, 1], [from, 1], [0.592 * long, mix(1, slow, 0.655)], [long, slow]]), out = blank(long), beat = turning(), air = new Filter();
  let heard = 0; // How much of the word fits into that time.
  for (let t = 0; t < long; t += 0.01) heard += 0.01 * speed(t);
  const word = bro(random, { ...who, curl: 1.6 * who.curl, glide: 1.3 * who.glide }, heard + 0.02, t => 1.05 * who.hz * (1 + 0.08 * Math.exp(-(((t - 0.13) / 0.07) ** 2))), () => 1);
  add(out, even(shape(tape(word, speed, long), t => mix(1, 0.8, t / long) * rise(long - t, 0.12))));
  // The air goes past him in slower and slower strokes.
  return add(out, make(long, t => air.step(random.noise(), 260 + 1500 * speed(t) ** 2, 1.2).band * (0.5 - 0.5 * Math.cos(beat(1.5 + 8 * (speed(t) - slow) / (1 - slow)))) ** 1.6 * rise(t - from, 0.2) * rise(long - t, 0.08)), 0, 0.35);
}

/** He's won the match, and time nearly stands still. Then it lets go again. "Bro." */
function wins(random, who) {
  const long = 1.25, out = blank(long + 0.24 + 0.5);
  add(out, waits(random, who, long, 0.42));
  return add(out, even(shrug(random, who, 1)), long + 0.24);
}

// --- Officer Brotocol ---

/** One of his joints moves: a small motor runs up, holds and stops, and there's a latch at both ends. */
export function servo(random, seconds, hz = 760, to = 1.2) {
  const out = blank(seconds + 0.13), turn = turning(), speed = along([[0, 0.3], [0.03, 1], [seconds - 0.03, to], [seconds, 0.55]]);
  const motor = make(seconds, t => {
    const p = turn(hz * speed(t));
    // The teeth of its gears: the note, its harmonics, and a slower wheel that they all wobble with.
    return (Math.sin(p) + 0.7 * Math.sin(2 * p + 1) + 0.6 * Math.sin(3 * p + 2) + 0.35 * Math.sin(5 * p)) * (0.7 + 0.3 * Math.sin(p / 8)) * rise(t, 0.012) * rise(seconds - t, 0.014);
  });
  add(out, clunk(random, 1900, { tau: 0.004, bright: 0.6 }), 0, 0.3);
  add(out, filter(motor, "band", 2100, 0.7), 0.004, 0.3);
  return add(out, clunk(random, 1150, { tau: 0.008, bright: 0.8 }), seconds, 0.75);
}

/** Only the middle of a voice gets through a police radio, hard and in steps. */
export function radio(word) {
  let x = word;
  for (let pass = 0; pass < 2; pass++) x = filter(filter(x, "high", 430), "low", 3200);
  return filter(drive(even(x, 1), 3, 0.1).map(v => Math.round(v * 22) / 22), "low", 3600);
}

/** What a radio does when somebody presses its button and when they let go. */
export function squelch(random, seconds, hz = 2100) {
  const band = new Filter(), low = new Filter();
  return make(seconds, t => low.step(band.step(random.noise(), hz * (1 + 0.5 * fall(t, 0.02)), 0.8).band, 4200, 0.7).low * rise(t, 0.002) * rise(seconds - t, 0.012) * (0.55 + 0.45 * fall(t, 0.03)));
}

/** "Bro." For the record. */
export const states = (random, who, k = 0) => {
  const long = [0.27, 0.25, 0.31][k], hz = who.hz * [1, 1.05, 0.95][k];
  return bro(random, who, long, t => hz * (t < 0.62 * long ? 1 : 0.94), t => rise(long - t, 0.03));
};

/** The radio opens, he turns to the one he's caught, and speaks. Close to the word nothing else may sound, or nobody understands it. */
function notes(random, who, k) {
  const word = radio(states(random, who, k)), move = [0.1, 0.12, 0.09][k], from = move + 0.12, said = from + word.length / RATE, out = blank(said + 0.34);
  add(out, squelch(random, 0.07), 0, 0.4);
  add(out, servo(random, move, [760, 690, 840][k], [1.25, 0.8, 1.15][k]), 0, 1.5);
  add(out, word, from);
  return add(out, squelch(random, 0.085, 1700), said + 0.14, 0.3);
}

/** He keeps count of the rounds he's won, for the record and on his steel fingers: "Bro? Bro? Bro." */
export function counts(random, who, times) {
  const words = Array.from({ length: times }, (_, i) => {
    const done = i === times - 1, long = done ? 0.32 : 0.23, pitch = done ? along([[0, 1.02], [0.5 * long, 0.98], [long, 0.8]]) : along([[0, 0.98], [0.4 * long, 1.02], [long, 1.16]]);
    return radio(bro(random, who, long, t => who.hz * pitch(t), t => rise(long - t, 0.03)));
  });
  const starts = [];
  let at = 0.19;
  for (const word of words) at = starts[starts.push(at) - 1] + word.length / RATE + 0.17;
  const out = blank(at + 0.03);
  add(out, squelch(random, 0.07), 0, 0.4);
  for (const [i, word] of words.entries()) {
    add(out, clunk(random, 1300 * 1.12 ** i, { tau: 0.004, bright: 0.8 }), starts[i] - 0.085, 0.75);
    add(out, word, starts[i]);
  }
  return add(out, squelch(random, 0.085, 1700), at - 0.07, 0.3);
}

/** There's police property missing. "Bro?" */
export function asks(random, who, k = 0) {
  const long = [0.32, 0.36][k], up = [1.42, 1.3][k], pitch = along([[0, 0.94], [0.5 * long, 1], [long, up]]);
  return bro(random, who, long, t => who.hz * pitch(t), t => rise(long - t, 0.04));
}

/** He turns his head and asks, or he asks first and then looks for it on one side and on the other. */
function looks(random, who, k) {
  const word = radio(asks(random, who, k)), from = [0.23, 0][k], said = from + word.length / RATE, out = blank(said + [0.1, 0.76][k]);
  add(out, word, from);
  if (k === 0) add(out, squelch(random, 0.07), 0, 0.4);
  const moves = [[[0, 0.11, 700, 1.3, 1.4]], [[said + 0.2, 0.11, 700, 1.3, 0.8], [said + 0.46, 0.14, 910, 0.72, 0.8]]][k];
  for (const [at, long, hz, to, loud] of moves) add(out, servo(random, long, hz, to), at, loud);
  return out;
}

/** Three quick turns of the wrist, the sword goes into its holster, click by click, and the case is closed. "Bro." */
function closes(random, who) {
  const word = radio(states(random, who, 2)), at = 1.12, said = at + word.length / RATE, out = blank(said + 0.36);
  for (const [i, t] of [0, 0.15, 0.3].entries()) add(out, servo(random, 0.085, 700 * 1.12 ** i, 1.3), t);
  // Nothing slides down in pitch here: that would be a siren, or a blade going out.
  add(out, clunk(random, 980, { tau: 0.007, bright: 0.9 }), 0.52, 0.7);
  for (let i = 0; i < 6; i++) add(out, clunk(random, random.between(1450, 1650), { tau: 0.003, bright: 1 }), 0.575 + 0.018 * i, 0.3 + 0.04 * i);
  add(out, clunk(random, 420, { tau: 0.012, bright: 0.7 }), 0.69, 0.9);
  add(out, clunk(random, 235, { tau: 0.03, bright: 0.5 }), 0.76, 1.1);
  add(out, thump(0.16, { floor: 75, drop: 110, sag: 20, hold: 0.006, tau: 0.035, push: 2 }), 0.76, 0.6);
  add(out, word, at);
  return add(out, squelch(random, 0.1, 1700), said + 0.12, 0.3);
}

// --- Major Broblem ---

const rasp = who => ({ ...who, rough: t => who.rough * rise(t - 0.07, 0.12) });

/** "BROOOOO!" */
export function roar(random, who, k = 0) {
  const [long, top] = [[0.64, 1.12], [0.56, 1.2], [0.76, 1.06]][k], pitch = along([[0, 0.78], [0.1, 1], [0.45 * long, top], [0.75 * long, 0.96 * top], [long, 0.7]]);
  return bro(random, rasp(who), long, t => who.hz * pitch(t), t => rise(long - t, 0.14));
}

/** A voice, and the canyon that answers it. */
export function echoed(word, after = 0.36, times = 2) {
  const out = blank(word.length / RATE + after * times + 0.05);
  add(out, word);
  let back = word;
  for (let i = 1; i <= times; i++) {
    back = filter(filter(back, "low", 2100 / i), "high", 300);
    add(out, even(back, peak(word)), after * i * (1 + 0.06 * i), 0.34 * 0.42 ** (i - 1));
  }
  return out;
}

/** He takes a breath for it that the whole canyon can hear. */
export function inhales(random, seconds) {
  const low = new Filter(), high = new Filter(), top = new Filter();
  return make(seconds, t => {
    const x = random.noise(), s = t / seconds;
    return (low.step(x, mix(480, 900, s), 3).band + 0.8 * high.step(x, mix(1200, 2300, s), 3).band + 0.35 * top.step(x, mix(3000, 4200, s), 2).band) * rise(t, 0.3 * seconds) * mix(0.35, 1, s) * rise(seconds - t, 0.03);
  });
}

/** One breath, and then all of it at once. "Hhh... BROOOOOOO!" */
function bellows(random, who) {
  const breath = 0.3, long = 0.92, pitch = along([[0, 0.78], [0.1, 1], [0.3, 1.16], [0.62, 1.26], [0.78, 1.18], [long, 0.72]]), out = blank(breath + 0.05 + long);
  add(out, even(inhales(random, breath)), 0, 0.42);
  return add(out, even(bro(random, rasp(who), long, t => who.hz * pitch(t) * (1 + 0.02 * Math.sin(38 * t) * rise(t - 0.3, 0.2)), t => rise(long - t, 0.16))), breath + 0.05);
}

/** He overdoes it so much that his voice breaks. He clears his throat, and says it again like a man: "BROOO-EEK! ... Hrm. Bro." */
export function breaks(random, who) {
  const snap = 0.52, long = 0.72, out = blank(1.72), low = 0.36;
  const pitch = along([[0, 0.8], [0.1, 1], [0.3, 1.24], [snap, 1.52], [snap + 0.012, 2.7], [0.62, 2.95], [long, 2.3]]);
  const shout = bro(random, { ...who, rough: t => who.rough * rise(t - 0.07, 0.12) * rise(snap - t, 0.02) }, long, t => who.hz * pitch(t), t => (t < snap ? 1 : 0.62) * rise(long - t, 0.05));
  add(out, even(shout));
  // The canyon heard that, too.
  add(out, filter(filter(shape(even(shout), t => rise(t - snap + 0.04, 0.03)), "low", 2100), "high", 300), 0.3, 0.2);
  const hrm = throat(random, 0.3, t => 92 - 40 * Math.abs(t - 0.14), [[260, 2.5, 1], [820, 4, 0.3], [2300, 6, 0.12]], { gain: t => fall(Math.abs(t - 0.05), 0.022) + 1.1 * fall(Math.abs(t - 0.17), 0.045), width: 0.12, breath: 0.6, jitter: 0.03, rough: () => 0.55 });
  add(out, even(hrm), 0.98, 0.5);
  return add(out, even(bro(random, { ...who, rough: undefined }, low, t => 0.6 * who.hz * (1.04 - 0.2 * t / low), t => rise(low - t, 0.1))), 1.32, 0.8);
}

/** They have taken his sword, and his heart with it. "Bro! Ho-ho-hooo!" No echo here: nobody answers. */
export function sobs(random, who, k = 0) {
  const [high, rate, count] = [[1.5, 0.17, 3], [1.7, 0.21, 2]][k], word = 0.42, starts = Array.from({ length: count }, (_, i) => word + 0.05 + i * rate), long = word + 0.05 + count * rate + 0.3;
  const breath = new Filter(), wide = new Filter(), points = [[0, 0.85], [0.1, 1.05], [word - 0.05, 1.15], [word, 0.95 * high]];
  for (const [i, s] of starts.entries()) points.push([s, high * 0.9 ** i], [s + 0.8 * rate, 0.84 * high * 0.9 ** i]);
  points.push([long, 0.42 * high]);
  // His voice shuts before every sob, and a breath bursts it open.
  const pitch = along(points), open = t => starts.reduce((all, s) => all * (t < s - 0.05 || t > s + 0.035 ? 1 : Math.max(rise(s - 0.02 - t, 0.03), rise(t - s, 0.035))), 1);
  const said = bro(random, { ...who, rough: t => who.rough * rise(word - t, 0.02) }, long, t => who.cry * who.hz * pitch(t) * (1 + 0.035 * Math.sin(41 * t) * rise(t - long + 0.3, 0.1)), t => open(t) * rise(long - t, 0.2));
  const puffs = make(long, t => {
    const x = random.noise() * starts.reduce((all, s) => all + rise(t - s + 0.03, 0.02) * fall(t - s, 0.03), 0);
    return breath.step(x, who.o[0] * 1.2, 2).band + 0.6 * wide.step(x, who.o[1] * 1.5, 1.5).band;
  });
  return sum(even(said, 1), scale(puffs, 0.4));
}

/** He beats his chest, and it shakes the word: "Bro-o-o-o-o-oh!" */
export function pounds(random, who) {
  const long = 1.3, every = 0.135, from = 0.2, pitch = along([[0, 0.8], [0.1, 1], [0.6, 1.16], [1.1, 1.1], [long, 0.72]]);
  const beat = t => t < from ? 1 : 0.42 + 0.58 * Math.abs(Math.cos(Math.PI * (t - from) / every)) ** 1.5;
  const out = bro(random, rasp(who), long, t => who.hz * pitch(t) * (0.95 + 0.05 * beat(t)), t => beat(t) * rise(long - t, 0.2));
  for (let t = from; t < long - 0.15; t += every) add(out, thump(0.09, { floor: 95, drop: 120, sag: 10, hold: 0.004, tau: 0.024, push: 1.6 }), t, 0.34);
  return out;
}

// --- The Bro-800 ---

/** A voice inside a steel skull: it comes back off the walls, and there's no life in it. */
export function tinny(word, { can, late }) {
  const out = blank(word.length / RATE + 0.05), hold = Math.round(late * RATE), other = Math.round(1.62 * late * RATE);
  add(out, word);
  for (let i = other; i < out.length; i++) out[i] += can * out[i - hold] - 0.5 * can * out[i - other];
  return filter(even(out, 1).map(v => Math.round(v * 40) / 40), "low", 5200);
}

/** "BRO." One note. He has no other. */
export const reports = (random, who, long = 0.42) => tinny(bro(random, who, long, () => who.hz, t => rise(long - t, 0.012)), who);

/** A piston in his arm lets its air out and locks. */
export function piston(random, seconds, hz = 190) {
  const out = blank(seconds + 0.2), air = new Filter(), low = new Filter();
  add(out, make(seconds, t => {
    const x = random.noise(), s = t / seconds;
    return (air.step(x, mix(5200, 3400, s), 0.8).band + 0.5 * low.step(x, mix(1900, 1100, s), 1.2).band) * rise(t, 0.006) * (0.35 + 0.65 * fall(t, 0.3 * seconds)) * rise(seconds - t, 0.02);
  }), 0, 0.5);
  add(out, lump(random, { low: hz, high: 9 * hz, count: 9, tau: 0.035, slope: 0.6, long: 0.18 }), seconds, 0.5);
  return add(out, thump(0.14, { floor: 70, drop: 130, sag: 15, hold: 0.004, tau: 0.03, push: 2 }), seconds, 0.6);
}

/** Whatever happens, he says the very same thing: every clip starts with this one. Only his arm knows how it went, and counts along. */
function works(random, who, ...moves) {
  const word = reports(seeded("says_bro800"), who), said = word.length / RATE, out = blank(said + moves.reduce((last, [at, long]) => Math.max(last, at + long), 0) + 0.2);
  add(out, word);
  for (const [at, long, hz] of moves) add(out, piston(random, long, hz), said + at, 0.6);
  return out;
}

const { chosen, brotocol, broblem, bro800 } = MOUTHS;
export default [
  ...takes("says_chosen_ko", 3, (random, k) => shrug(random, chosen, k)),
  ...takes("says_chosen_robbed", 2, (random, k) => accepts(random, chosen, k)),
  ...takes("says_chosen_two", 1, random => waits(random, chosen, 0.85, 0.7)),
  ...takes("says_chosen_three", 1, random => waits(random, chosen, 1.15, 0.54)),
  ...takes("says_chosen_win", 1, random => wins(random, chosen)),
  ...takes("says_brotocol_ko", 3, (random, k) => notes(random, brotocol, k)),
  ...takes("says_brotocol_robbed", 2, (random, k) => looks(random, brotocol, k)),
  ...takes("says_brotocol_two", 1, random => counts(random, brotocol, 2)),
  ...takes("says_brotocol_three", 1, random => counts(random, brotocol, 3)),
  ...takes("says_brotocol_win", 1, random => closes(random, brotocol)),
  ...takes("says_broblem_ko", 3, (random, k) => echoed(roar(random, broblem, k), 0.46, 1)),
  ...takes("says_broblem_robbed", 2, (random, k) => sobs(random, broblem, k)),
  ...takes("says_broblem_two", 1, random => echoed(bellows(random, broblem), 0.46, 1)),
  ...takes("says_broblem_three", 1, random => breaks(random, broblem)),
  ...takes("says_broblem_win", 1, random => echoed(pounds(random, broblem))),
  ...takes("says_bro800_ko", 2, (random, k) => works(random, bro800, [[0.12, 0.1, 190], [0.16, 0.07, 170]][k])),
  ...takes("says_bro800_robbed", 1, random => works(random, bro800)),
  ...takes("says_bro800_two", 1, random => works(random, bro800, [0.12, 0.1, 190], [0.36, 0.1, 190])),
  ...takes("says_bro800_three", 1, random => works(random, bro800, [0.12, 0.1, 190], [0.36, 0.1, 190], [0.6, 0.1, 190])),
  ...takes("says_bro800_win", 1, random => works(random, bro800, [0.12, 0.12, 190], [0.55, 0.6, 140])),
];
