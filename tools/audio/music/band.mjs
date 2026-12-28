// The band. Every instrument is worked out from how the real one behaves, with no recordings.
//
// Each player takes notes from score.mjs with their times already in seconds, and returns a sound.
import {
  Filter, RATE, TAU, add, blank, clamp, drive, fall, filter, hertz, level, make, mix, place, pink, ring, rise, samples,
  saw, scale, square, sum, tilt, triangle, turning,
} from "../dsp.mjs";

// --- Strings ---

/** What a loop's filters do to a tone: how much gets through, and by how many samples it's late. */
function through(w, { damp, thin, bend, bends }) {
  const cos = Math.cos(w), sin = Math.sin(w);
  let re = 1 - damp * cos, im = damp * sin; // Low-pass: (1 - damp) / (1 - damp z^-1)
  let size = (1 - damp) / Math.hypot(re, im), turn = -Math.atan2(im, re);
  re = 1 - thin * cos; im = thin * sin; // High-pass: (1 - z^-1) / (1 - thin z^-1)
  size *= Math.hypot(1 - cos, sin) / Math.hypot(re, im);
  turn += Math.atan2(sin, 1 - cos) - Math.atan2(im, re);
  turn += bends * (Math.atan2(-sin, bend + cos) - Math.atan2(-bend * sin, 1 + bend * cos)); // All-pass
  return { size, late: -turn / w };
}

/** Sends `input` round a string of a given pitch. `tau` is its fall to 1/e, `high` the same at 4 kHz. */
function loop(input, length, hz, tau, high, bend, bends) {
  const period = RATE / hz, w = TAU / period, treble = TAU * 4000 / RATE, thin = 1 - w * 0.01;
  const want = Math.exp(-period / RATE * Math.max(0, 1 / high - 1 / tau));
  let low = 0, top = 0.97;
  for (let i = 0; i < 40; i++) { // The low-pass that makes the treble die in time.
    const damp = (low + top) / 2, parts = { damp, thin, bend, bends };
    if (through(treble, parts).size / through(w, parts).size > want) low = damp; else top = damp;
  }
  const parts = { damp: low, thin, bend, bends }, { size, late } = through(w, parts);
  const gain = Math.exp(-period / (tau * RATE)) / size;
  const left = period - late, whole = Math.max(1, Math.floor(left - 0.4));
  let part = left - whole, c = 0;
  for (let i = 0; i < 4; i++) { // An all-pass carries the fraction of a sample that keeps it in tune.
    c = (1 - part) / (1 + part);
    const turn = Math.atan2(-Math.sin(w), c + Math.cos(w)) - Math.atan2(-c * Math.sin(w), 1 + c * Math.cos(w));
    part += left - whole - -turn / w;
  }
  const line = new Float64Array(whole), out = new Float64Array(length);
  const inX = new Float64Array(bends), inY = new Float64Array(bends);
  let x1 = 0, y1 = 0, soft = 0, held = 0, clean = 0;
  for (let i = 0, at = 0; i < length; i++) {
    const x = line[at];
    let y = c * x + x1 - c * y1;
    x1 = x; y1 = y;
    for (let k = 0; k < bends; k++) {
      const next = bend * y + inX[k] - bend * inY[k];
      inX[k] = y; inY[k] = next; y = next;
    }
    soft = (1 - low) * y + low * soft;
    clean = soft - held + thin * clean;
    held = soft;
    const value = clean * gain + (i < input.length ? input[i] : 0);
    line[at] = value;
    out[i] = value;
    if (++at === whole) at = 0;
  }
  return out;
}

/** Takes away the harmonics that have a still point where the string is touched, `share` along it. */
function comb(sound, delay) {
  const whole = Math.floor(delay), part = delay - whole;
  return sound.map((x, i) => x - (1 - part) * (sound[i - whole] ?? 0) - part * (sound[i - whole - 1] ?? 0));
}

/**
 * One plucked string, as a pickup hears it. `hard` is the pick's attack, `at` and `pickup` are how far
 * along the string the pick and the pickup are, `long` is its fall to 1/e and `high` the same at 4 kHz.
 */
export function string(random, hz, seconds, { hard = 0.7, at = 0.14, pickup = 0.21, long = 2, high = 0.2, bend = -0.35, bends = 1, scrape = 0.12 } = {}) {
  const period = RATE / hz;
  let pulse = new Float64Array(Math.ceil(period * 5) + 400);
  pulse[2] = 1;
  pulse = filter(filter(pulse, "low", mix(1700, 9500, hard), 0.6), "low", 14000);
  const leak = Math.exp(-TAU * hz * 0.5 / RATE);
  let held = 0;
  pulse = pulse.map(x => held = held * leak + x); // A plucked shape has less in each higher harmonic.
  pulse = comb(comb(pulse, period * at), period * pickup);
  const pick = filter(make(0.012, t => random.noise() * fall(t, 0.0022)), "band", random.octaves(2300, 4300), 0.8);
  add(pulse, pick, 0, scrape * hard);
  const length = samples(seconds);
  // A string swings two ways at once, slightly apart in pitch, and one of them lasts longer.
  const main = loop(pulse, length, hz, long, high, bend, bends);
  const other = loop(pulse, length, hz * 2 ** (random.between(0.5, 1.3) / 1200), long * 2.1, high * 1.3, bend, bends);
  const out = main.map((x, i) => x * 0.72 + other[i] * 0.36);
  return add(out, pick, 0, scrape * hard * 0.6);
}

/** Lets go of a note: a finger stops it over a few hundredths of a second. */
const stop = (sound, seconds, over) => {
  const from = samples(seconds), span = samples(over);
  return sound.map((x, i) => i < from ? x : x * Math.exp(-(i - from) / span * 3.2));
};

export const human = (random, spread) => random.between(-spread, spread) * 0.6 + random.between(-spread, spread) * 0.4;

/** An electric guitar, before its amplifier. `loose` is how far a pick lands from the beat, in seconds. */
export function guitar(random, notes, seconds, { at = 0.14, pickup = 0.21, long = 2, high = 0.2, loose = 0.005, strum = 0.011, detune = 1.5 } = {}) {
  const out = blank(seconds);
  const tuning = Array.from({ length: 6 }, () => human(random, detune));
  for (const note of notes) {
    const length = Math.min(note.long, long * 3.2);
    const muted = note.mute ?? 0;
    const hard = clamp(note.loud * random.between(0.86, 1.1), 0.05, 1);
    const hz = hertz(note.pitch + (tuning[note.string ?? 0] + muted * 5) / 100);
    const sound = string(random, hz, length + 0.12, {
      hard, at: at * random.between(0.85, 1.18), pickup,
      long: mix(long * (330 / Math.max(330, hz)) ** 0.5, 0.085, muted), high: mix(high, 0.035, muted), scrape: mix(0.12, 0.2, muted),
    });
    add(out, stop(sound, length, 0.05), Math.max(0, note.at + (note.order ?? 0) * strum + human(random, loose)), note.loud ** 1.25);
  }
  return out;
}

/** Sets how hard a part hits its amplifier, from its usual level while it's playing. */
export function gauge(sound, want) {
  const span = samples(0.05), powers = [];
  for (let i = 0; i + span <= sound.length; i += span) {
    let power = 0;
    for (let j = i; j < i + span; j++) power += sound[j] * sound[j];
    powers.push(power / span);
  }
  const most = Math.max(...powers), busy = powers.filter(power => power > most * 0.003);
  return scale(sound, want / Math.sqrt(busy.reduce((a, b) => a + b, 0) / busy.length + 1e-12));
}

/** The bumps and gaps of a twelve-inch speaker in a wooden box: [Hz, dB, narrowness]. */
const CABINET = [[118, 2.5, 1.2], [205, -1.5, 1.5], [430, -3.5, 0.9], [830, 1.5, 2], [1350, -2, 2.2], [2350, 3.5, 1.4], [3300, 4, 2], [4200, -3, 3], [5100, 2.5, 3]];

/** The amplifier and its speaker: a chime at the top, a dip in the middle, and little above 6 kHz. */
export function amp(sound, { push = 1.1, chime = 5, top = 5900, thin = 95 } = {}) {
  let out = tilt(filter(sound, "high", thin), "peak", 3000, chime, 0.8);
  out = drive(gauge(out, 0.2), push, 0.12);
  for (const [hz, db, narrow] of CABINET) out = tilt(out, "peak", hz, db, narrow);
  return filter(filter(out, "low", top, 0.9), "low", top * 1.5, 0.6);
}

/** A bass guitar and its amplifier. */
export function bass(random, notes, seconds, { at = 0.17, pickup = 0.13, long = 1.7, high = 0.1, push = 2, top = 3400, loose = 0.004, hard: base = 0.8 } = {}) {
  const out = blank(seconds);
  for (const note of notes) {
    const muted = note.mute ?? 0, hz = hertz(note.pitch);
    const sound = string(random, hz, note.long + 0.12, {
      hard: clamp(base * note.loud * random.between(0.9, 1.1), 0.05, 1), at: at * random.between(0.9, 1.1), pickup,
      long: mix(long, 0.16, muted), high: mix(high, 0.03, muted), bend: -0.5, bends: 4, scrape: 0.07,
    });
    add(out, stop(sound, note.long - 0.012, 0.035), Math.max(0, note.at + human(random, loose)), note.loud);
  }
  let sound = drive(gauge(filter(out, "high", 34), 0.24), push, 0.25);
  sound = tilt(tilt(sound, "peak", 780, 3.5, 0.8), "peak", 260, -2.5, 0.9);
  return filter(filter(sound, "low", top, 0.7), "low", top * 1.7, 0.6);
}

// --- Synthesizers ---

/** Four poles and feedback, like a Moog's. It overloads softly as `ring` nears 1. */
export class Ladder {
  #s = [0, 0, 0, 0];

  step(x, cutoff, ring = 0) {
    const g = Math.tan(Math.PI * clamp(cutoff, 20, RATE * 0.42) / RATE), k = ring * 4, G = g / (1 + g), s = this.#s;
    const left = 1 / (1 + g);
    const held = ((s[0] * G + s[1]) * G + s[2]) * G + s[3];
    let y = Math.tanh((x * (1 + k * 0.5) - k * held * left) / (1 + k * G ** 4));
    for (let i = 0; i < 4; i++) {
      const v = (y - s[i]) * G;
      y = v + s[i];
      s[i] = y + v;
    }
    return y;
  }
}

/** Slow, aimless drift, like the pitch of an old oscillator. Swings about -1 to 1. */
export function drift(random, hz = 0.5) {
  let from = random.noise(), to = random.noise(), at = random();
  return () => {
    at += hz / RATE;
    if (at >= 1) { at -= 1; from = to; to = random.noise(); }
    return mix(from, to, 0.5 - 0.5 * Math.cos(Math.PI * at));
  };
}

/**
 * A synthesizer that plays one note at a time and slides between them, singing the tune.
 * `wave` mixes [triangle, saw, square], and `open` and `pluck` are the filter's rest and its opening.
 * `breath` adds air at the note's own pitch, which turns a triangle into a whistle.
 */
export function lead(random, notes, seconds, {
  wave = [1, 0.3, 0], open = 1700, pluck = 4200, close = 0.4, ring = 0.12, glide = 0.035, attack = 0.012, release = 0.16,
  sustain = 0.78, shake = 14, rate = 5.1, wander = 4, later = 0.3, octave = 0, breath = 0,
} = {}) {
  const sources = [triangle(random()), saw(random()), square(random()), saw(random())];
  const wobble = drift(random, 0.7), ladder = new Ladder(), turn = turning(), air = new Filter();
  const line = [...notes].sort((a, b) => a.at - b.at);
  let index = -1, hz = 0, env = 0, since = 0, filterEnv = 0, bright = 0, touch = 0, holding = false, gate = 0;
  const slide = 1 - Math.exp(-1 / (glide * RATE)), quick = 1 - Math.exp(-1 / (0.004 * RATE));
  return make(seconds, t => {
    if (index + 1 < line.length && t >= line[index + 1].at) {
      const last = line[index], next = line[++index];
      const joined = last && next.at - (last.at + last.long) < 0.03;
      if (!joined || !next.slide) { filterEnv = next.loud; since = 0; }
      if (!hz || (!joined && !next.slide)) hz = Math.log2(hertz(next.pitch));
      gate = next.at + next.long;
      touch = next.loud;
    }
    if (index < 0) return 0;
    const note = line[index];
    holding = t < gate - 0.004;
    hz += (Math.log2(hertz(note.pitch)) - hz) * (note.slide || t - note.at > 0.001 ? slide : quick);
    since += 1 / RATE;
    const goal = holding ? touch * mix(1, sustain, clamp(since / 0.8, 0, 1)) : 0;
    env += (goal - env) * (1 - Math.exp(-1 / ((goal > env ? attack : release) * RATE)));
    filterEnv *= Math.exp(-1 / (close * RATE));
    bright += (filterEnv - bright) * quick;
    const vibrato = shake * rise(since - later, 0.5) * Math.sin(turn(rate * (1 + 0.05 * wobble())));
    const f = 2 ** (hz + (vibrato + wander * wobble()) / 1200);
    let x = wave[0] * sources[0](f) + wave[1] * sources[1](f * 1.0011) + wave[2] * sources[2](f * 0.9992);
    if (octave) x += octave * sources[3](f * 2.002);
    const sung = ladder.step(x * 0.6, open * (f / 440) ** 0.35 + pluck * bright, ring) * env;
    return breath ? sung + air.step(random.noise(), f, 14).band * breath * env * (1 + 1.6 * bright) : sung;
  });
}

/** Chords on a warm old polysynth: slightly out-of-tune saws behind a filter that breathes. Stereo. */
export function pad(random, notes, seconds, { open = 900, swell = 700, attack = 0.7, release = 1.4, spread = 7, ring = 0.08, breathe = 0.13, sub = 0.25 } = {}) {
  const out = [blank(seconds), blank(seconds)];
  for (const note of notes) {
    const hz = hertz(note.pitch), length = note.long + release * 3;
    for (const [side, away] of [[0, -1], [1, 1]]) {
      const one = saw(random()), two = saw(random()), low = triangle(random());
      const a = drift(random, 0.4), b = drift(random, 0.33), ladder = new Ladder(), turn = turning(random() * TAU);
      let env = 0;
      const up = 1 - Math.exp(-1 / (attack * RATE)), down = 1 - Math.exp(-1 / (release * RATE));
      const sound = make(Math.min(length, seconds - note.at), t => {
        const goal = t < note.long ? 1 : 0;
        env += (goal - env) * (goal ? up : down);
        const x = one(hz * 2 ** ((away * spread + 3 * a()) / 1200)) + two(hz * 2 ** ((-away * spread * 0.6 + 3 * b()) / 1200)) * 0.8 + low(hz * 0.5) * sub;
        return ladder.step(x * 0.35, open + swell * env * (0.75 + 0.25 * Math.sin(turn(breathe))), ring) * env;
      });
      add(out[side], sound, note.at, note.loud * 0.4);
    }
  }
  return out;
}

/** Short electronic notes for a pattern. A note can have an `open` of its own, so a filter can move along it. */
export function pluck(random, notes, seconds, { wave = [0, 1, 0.4], open = 700, snap = 2600, close = 0.09, ring = 0.55, tau = 0.16, width = 0.32, squiggle = 0 } = {}) {
  const out = blank(seconds);
  for (const note of notes) {
    const hz = hertz(note.pitch), long = Math.min(note.long + 0.1, tau * 6), base = note.open ?? open;
    const a = triangle(random()), b = saw(random()), c = square(random()), ladder = new Ladder(), wrong = 2 ** (random.between(-3, 3) / 1200);
    const turn = turning(random() * TAU);
    const sound = make(long, t => {
      const f = hz * wrong * 2 ** (squiggle * Math.sin(turn(6.3)) * rise(t, 0.12) / 1200);
      const x = wave[0] * a(f) + wave[1] * b(f) + wave[2] * c(f, width);
      return ladder.step(x * 0.5, base + snap * note.loud * fall(t, close), ring) * rise(t, 0.0015) * fall(t, tau) * rise(long - t, 0.02);
    });
    add(out, sound, note.at, note.loud);
  }
  return out;
}

/** A music box: steel teeth that each hum one note, and tick as a pin lets go of them. */
export function musicBox(random, notes, seconds, { long = 0.55 } = {}) {
  const out = blank(seconds);
  for (const note of notes) {
    const hz = hertz(note.pitch) * 2 ** (random.between(-5, 5) / 1200), tau = long * (1400 / hz) ** 0.5;
    const tooth = ring(tau * 6, [[hz, tau, 1], [hz * 1.0024, tau * 1.4, 0.35], [hz * 2.01, tau * 0.3, 0.16], [hz * 3.9, 0.05, 0.12], [hz * 6.27, 0.018, 0.35]]);
    const pin = filter(make(0.012, t => random.noise() * fall(t, 0.0012)), "band", random.octaves(3000, 4600), 0.9);
    add(out, add(tooth, pin, 0, 0.7), note.at, note.loud);
  }
  return out;
}

// --- Drums ---

/** A drum skin's ways of moving, as multiples of its lowest note. */
const SKIN = [1, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.5];

function kick(random, loud, { low = 52, drop = 84, tau = 0.062, click = 0.55 } = {}) {
  const turn = turning(), second = turning();
  const body = make(0.5, t => {
    const f = low + drop * fall(t, 0.011) + 13 * fall(t, 0.055);
    return Math.sin(turn(f)) * rise(t, 0.0012) * fall(Math.max(0, t - 0.018), tau) + 0.42 * Math.sin(second(f * 1.93)) * rise(t, 0.001) * fall(t, 0.026);
  });
  const beater = filter(make(0.03, t => random.noise() * fall(t, 0.0035)), "band", random.between(2600, 3300), 0.7);
  const felt = filter(make(0.05, t => random.noise() * fall(t, 0.009)), "low", 420);
  return scale(drive(sum(body, scale(felt, 0.9)), 1.7, 0.1), loud).map((x, i) => x + (beater[i] ?? 0) * click * loud ** 1.6);
}

function snare(random, loud, { low = 186, wires = 1, tau = 0.075, tight = 1 } = {}) {
  const wrong = random.between(0.992, 1.008) * (1 + 0.02 * loud);
  const head = ring(0.35, SKIN.slice(0, 7).map((times, i) =>
    [low * times * wrong, 0.062 * tight * (0.85 ** i), [1, 0.62, 0.34, 0.3, 0.2, 0.14, 0.1][i] * random.between(0.75, 1.2)]));
  let buzz = make(0.42, (t, i) => random.noise() * (0.55 + 0.9 * Math.abs(head[i] ?? 0)) * (fall(t, tau * mix(0.55, 1, loud)) + 0.12 * fall(t, 0.16)) * rise(t, 0.0012));
  buzz = filter(tilt(filter(buzz, "high", 1150), "peak", 4700, 4, 0.7), "low", mix(5200, 11500, loud));
  const stick = filter(make(0.01, t => random.noise() * fall(t, 0.0011)), "band", 3000, 0.6);
  const out = sum(scale(head, 0.5), scale(buzz, 0.95 * wires * mix(0.6, 1, loud)), scale(stick, 1.1 * loud));
  return scale(drive(out, 1.5, 0.08), loud);
}

/** A cymbal is hundreds of notes at once. Its mode list is fixed, and each hit wakes them differently. */
function metal(random, { count, from, to, tau, lean = 0.6, bright = 6000, dull = 1.2 }) {
  return Array.from({ length: count }, () => {
    const hz = from * (to / from) ** (random() ** 0.62); // Crowded towards the top, like a plate.
    return [hz, tau * (hz / 2000) ** -lean * random.octaves(0.6, 1.6), (hz < bright ? (hz / bright) ** dull : (bright / hz) ** 0.6) * random.between(0.3, 1)];
  });
}

const strike = (random, modes, seconds, loud, { bloom = 0, damp = 1 } = {}) => {
  const top = mix(3200, 16000, loud);
  const hit = modes.map(([hz, tau, gain]) => [hz * random.between(0.9994, 1.0006), tau * damp, gain * random.between(0.35, 1) / (1 + (hz / top) ** 3), random() * TAU]);
  const out = ring(seconds, hit);
  if (!bloom) return out;
  const wait = ring(seconds, hit.map(([hz, tau, gain, phase]) => [hz, Math.min(tau, bloom * (hz / 3000) ** 0.7), gain, phase]));
  return out.map((x, i) => x - wait[i]);
};

/** A whole kit. kit(drum, loud) gives one hit, never the same twice. Drums can be tuned for a song. */
export function kit(random, { kick: low = 52, snare: skin = 186, toms = [78, 104, 139], thud = {}, crack = {} } = {}) {
  const hats = metal(random, { count: 90, from: 2300, to: 15500, tau: 0.05, lean: 0.35, bright: 8200, dull: 1.5 });
  const ride = metal(random, { count: 130, from: 420, to: 14000, tau: 0.95, lean: 0.75, bright: 5200, dull: 0.9 });
  const bell = [[742, 1.1, 0.5], [1187, 0.9, 0.55], [1893, 0.7, 0.5], [2690, 0.5, 0.4], [3411, 0.35, 0.3]];
  const crash = metal(random, { count: 260, from: 300, to: 15000, tau: 1.15, lean: 0.55, bright: 4300, dull: 0.7 });
  const hiss = (seconds, tau, low) => filter(make(seconds, t => random.noise() * fall(t, tau) * rise(t, 0.0008)), "high", low);
  const drums = {
    kick: loud => kick(random, loud, { low, ...thud }),
    snare: loud => snare(random, loud, { low: skin, ...crack }),
    rim: loud => filter(ring(0.12, [[410, 0.012, 0.8], [1180, 0.014, 0.7], [1730, 0.012, 0.9], [2570, 0.008, 0.5], [3890, 0.005, 0.35]].map(([hz, ...rest]) =>
      [hz * random.between(0.985, 1.015), ...rest])), "high", 260).map(x => x * loud * 0.5),
    hat: loud => sum(scale(strike(random, hats, 0.16, loud, { damp: mix(0.35, 0.75, loud) }), 0.09), scale(hiss(0.09, mix(0.009, 0.021, loud), 7200), 0.28)).map(x => x * loud),
    open: loud => sum(scale(strike(random, hats, 0.75, loud, { damp: 4.2 }), 0.075), scale(hiss(0.5, 0.13, 6800), 0.16)).map(x => x * loud),
    ride: loud => sum(scale(strike(random, ride, 2.4, loud), 0.028), scale(hiss(0.05, 0.006, 5200), 0.22)).map(x => x * loud),
    bell: loud => sum(scale(strike(random, ride, 2.4, loud), 0.02), scale(ring(2, bell.map(([hz, tau, gain]) => [hz, tau, gain * random.between(0.7, 1)])), 0.085)).map(x => x * loud),
    crash: loud => sum(scale(strike(random, crash, 4.2, loud, { bloom: 0.012 }), 0.03), scale(hiss(1.4, 0.24, 3600), 0.12)).map(x => x * loud),
    shaker: loud => filter(make(0.1, t => random.noise() * (rise(t, 0.028) * fall(t - 0.028, 0.017))), "band", 6900, 0.8).map(x => x * loud * 0.8),
    clap: loud => filter(sum(...[0, 0.0095, 0.0185, 0.029].map((at, i) => add(blank(0.32), make(0.28, t => random.noise() * fall(t, i < 3 ? 0.0045 : 0.055)), at + random.between(-0.001, 0.001), i < 3 ? 0.8 : 0.75))), "band", 1450, 0.75)
      .map(x => x * loud * 0.95),
  };
  toms.forEach((hz, i) => {
    drums[`tom${i + 1}`] = loud => {
      const turns = SKIN.slice(0, 5).map(() => turning()), wrong = random.between(0.99, 1.01);
      const body = make(1, t => turns.reduce((x, turn, k) =>
        x + [1, 0.5, 0.26, 0.2, 0.13][k] * Math.sin(turn(hz * wrong * SKIN[k] * (1 + 0.075 * loud * fall(t, 0.045)))) * fall(t, [0.27, 0.13, 0.08, 0.07, 0.05][k] * (90 / hz) ** 0.3), 0) * rise(t, 0.001));
      const stick = filter(make(0.03, t => random.noise() * fall(t, 0.004)), "band", 1900, 0.6);
      return scale(drive(sum(body, scale(stick, 0.7 * loud)), 1.6, 0.1), loud * 0.95);
    };
  });
  return (drum, loud) => {
    if (!drums[drum]) throw new Error(`The kit has no "${drum}".`);
    return drums[drum](loud);
  };
}

const SEATS = { kick: 0, snare: 0.06, rim: 0.12, hat: 0.34, open: 0.34, ride: -0.42, bell: -0.42, crash: 0.55, shaker: -0.3, clap: 0, tom1: -0.4, tom2: 0, tom3: 0.4 };
const WIDE = new Set(["hat", "open", "ride", "bell", "crash", "shaker", "clap"]); // Two microphones hear these differently.
const LATE = { snare: 0.005, clap: 0.004, hat: -0.001, ride: 0.001 }; // A drummer's snare sits a hair behind.

/** Plays a drum part. Stereo, as someone facing the kit would hear it. `loose` is in seconds. */
export function drummer(random, play, hits, seconds, { loose = 0.0035, seats = SEATS, trim = {} } = {}) {
  const out = [blank(seconds), blank(seconds)];
  for (const hit of [...hits].sort((a, b) => a.at - b.at)) {
    const at = Math.max(0, hit.at + (LATE[hit.drum] ?? 0) + human(random, loose)), pan = seats[hit.drum] ?? 0;
    const loud = clamp(hit.loud * random.between(0.9, 1.08), 0.05, 1), gain = level(trim[hit.drum] ?? 0);
    const strike = () => {
      const sound = play(hit.drum, loud);
      if (hit.drum !== "open") return sound;
      const shut = hits.filter(other => other.drum === "hat" && other.at > hit.at).reduce((soonest, other) => Math.min(soonest, other.at), Infinity);
      return shut - hit.at < sound.length / RATE ? stop(sound, shut - hit.at, 0.03) : sound; // The next closed hat shuts it.
    };
    if (WIDE.has(hit.drum)) {
      place(out, strike(), at, gain * 0.75, clamp(pan - 0.6, -1, 1));
      place(out, strike(), at + 0.0004, gain * 0.75, clamp(pan + 0.6, -1, 1));
    } else place(out, strike(), at, gain, pan);
  }
  return out;
}

/** Noise that climbs to the end of each note, to lead into something big. Stereo. */
export function sweep(random, notes, seconds, { from = 300, to = 9000, narrow = 1.4 } = {}) {
  const out = [blank(seconds), blank(seconds)];
  for (const note of notes) {
    for (const side of out) {
      const state = new Filter();
      add(side, make(note.long + 0.15, t => {
        const through = clamp(t / note.long, 0, 1);
        return state.step(random.noise(), from * (to / from) ** through, narrow).band * through ** 1.6 * (t < note.long ? 1 : fall(t - note.long, 0.03));
      }), note.at, note.loud);
    }
  }
  return out;
}

/** Air and grit under a song: wind across the canyon. Stereo. */
export function wind(random, seconds, { low = 260, high = 900 } = {}) {
  return [0, 1].map(() => {
    const source = pink(random), sway = drift(random, 0.11), gust = drift(random, 0.23), state = new Filter();
    return make(seconds, () => state.step(source(), mix(low, high, 0.5 + 0.5 * sway()), 1.1).band * (0.65 + 0.35 * gust()));
  });
}
