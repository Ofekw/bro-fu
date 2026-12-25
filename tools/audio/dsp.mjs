// The building blocks every sound in Bro-Fu is made from. Nothing here loads a recording.
//
// A sound is a Float64Array of samples at RATE, and a stereo one is [left, right]. Every random
// choice comes from seeded(), so rendering twice gives the same file.
export const RATE = 48000;
export const TAU = Math.PI * 2;

// --- Time and chance ---

export const samples = seconds => Math.round(seconds * RATE);
export const blank = seconds => new Float64Array(samples(seconds));
export const clamp = (x, low, high) => Math.min(high, Math.max(low, x));
export const mix = (from, to, amount) => from + (to - from) * amount;
export const level = db => 10 ** (db / 20);
export const hertz = midi => 440 * 2 ** ((midi - 69) / 12);

/** 1 at the start, 1/e after `tau` seconds. */
export const fall = (t, tau) => t < 0 ? 0 : Math.exp(-t / tau);

/** 0 to 1 over `seconds`, with no corner at either end. */
export const rise = (t, seconds) => t <= 0 ? 0 : t >= seconds ? 1 : 0.5 - 0.5 * Math.cos(Math.PI * t / seconds);

/** Random numbers that repeat for the same seed, which is a number or a name. */
export function seeded(seed) {
  const start = typeof seed === "string" ? [...seed].reduce((hash, letter) => (Math.imul(hash, 31) + letter.charCodeAt(0)) >>> 0, 7) : seed;
  let state = Math.imul(start, 2654435761) >>> 0;
  const next = () => { // mulberry32
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  next.between = (low, high) => low + (high - low) * next();
  next.noise = () => next() * 2 - 1;
  next.octaves = (low, high) => low * (high / low) ** next(); // Even across pitch, not across hertz.
  next.pick = list => list[Math.floor(next() * list.length)];
  next.wait = mean => -Math.log(1 - next()) * mean; // The gap between two raindrops.
  return next;
}

export function make(seconds, sample) {
  const out = blank(seconds);
  for (let i = 0; i < out.length; i++) out[i] = sample(i / RATE, i);
  return out;
}

export function add(into, from, at = 0, gain = 1) {
  const start = samples(at);
  const last = Math.min(from.length, into.length - start);
  for (let i = Math.max(0, -start); i < last; i++) into[start + i] += from[i] * gain;
  return into;
}

/** Adds a mono sound to a stereo one. -1 is hard left, 1 hard right, at equal power. */
export function place(into, from, at, gain = 1, pan = 0) {
  const angle = (clamp(pan, -1, 1) + 1) * Math.PI / 4;
  add(into[0], from, at, gain * Math.cos(angle) * Math.SQRT2);
  add(into[1], from, at, gain * Math.sin(angle) * Math.SQRT2);
  return into;
}

/** Silence in stereo, and one stereo sound added to another. */
export const pair = seconds => [blank(seconds), blank(seconds)];
export const blend = (into, from, at = 0, gain = 1) => into.map((side, i) => add(side, from[i], at, gain));

/** Stereo down to mono. */
export const fold = ([left, right]) => sum(left, right).map(x => x * 0.5);

/** Moves a mono sound from side to side. `where` gives -1 (left) to 1 (right) at a time in seconds. */
export function swing(sound, where) {
  const out = [new Float64Array(sound.length), new Float64Array(sound.length)];
  sound.forEach((x, i) => {
    const angle = (clamp(where(i / RATE), -1, 1) + 1) * Math.PI / 4;
    out[0][i] = x * Math.cos(angle) * Math.SQRT2;
    out[1][i] = x * Math.sin(angle) * Math.SQRT2;
  });
  return out;
}

export const scale = (sound, gain) => sound.map(x => x * gain);
export const shape = (sound, gain) => sound.map((x, i) => x * gain(i / RATE));
export const sum = (...sounds) =>
  sounds.reduce((into, sound) => add(into, sound), new Float64Array(Math.max(...sounds.map(s => s.length))));

export function peak(...channels) {
  let top = 0;
  for (const channel of channels) for (const x of channel) top = Math.max(top, Math.abs(x));
  return top;
}

/** Four-point interpolation at a fractional position. Outside the sound it is silent. */
export function read(sound, at) {
  const i = Math.floor(at);
  if (i < -2 || i > sound.length) return 0;
  const f = at - i;
  const a = sound[i - 1] ?? 0, b = sound[i] ?? 0, c = sound[i + 1] ?? 0, d = sound[i + 2] ?? 0;
  return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
}

/** Plays a sound faster or slower, like a tape. `speed` can be a function of time. */
export function tape(sound, speed, seconds = sound.length / RATE) {
  const moving = typeof speed === "function";
  let at = 0;
  return make(seconds, t => {
    const value = read(sound, at);
    at += moving ? speed(t) : speed;
    return value;
  });
}

// --- Sources ---

/** Noise that falls 3 dB an octave, closer to real rubbish than white noise is. */
export function pink(random) {
  let a = 0, b = 0, c = 0;
  return () => {
    const white = random.noise();
    a = 0.99765 * a + white * 0.0990460;
    b = 0.96300 * b + white * 0.2965164;
    c = 0.57000 * c + white * 1.0526913;
    return (a + b + c + white * 0.1848) * 0.22;
  };
}

/** The phase, in radians, of a tone whose frequency moves. Call it once per sample. */
export function turning(start = 0) {
  let phase = start;
  return frequency => {
    const now = phase;
    phase += TAU * frequency / RATE;
    return now;
  };
}

// Rounds the corner of a saw or square, so it doesn't fold back down as a whistle.
function corner(phase, step) {
  if (phase < step) { const x = phase / step; return x + x - x * x - 1; }
  if (phase > 1 - step) { const x = (phase - 1) / step; return x * x + x + x + 1; }
  return 0;
}

export function saw(start = 0) {
  let phase = start;
  return frequency => {
    const step = frequency / RATE;
    const value = 2 * phase - 1 - corner(phase, step);
    phase = (phase + step) % 1;
    return value;
  };
}

export function square(start = 0) {
  let phase = start;
  return (frequency, width = 0.5) => {
    const step = frequency / RATE;
    const value = (phase < width ? 1 : -1) + corner(phase, step) - corner((phase + 1 - width) % 1, step);
    phase = (phase + step) % 1;
    return value;
  };
}

export function triangle(start = 0) {
  const source = square(start);
  let value = 0;
  return frequency => {
    const step = frequency / RATE;
    value = value * (1 - step * 0.25) + source(frequency) * 4 * step;
    return value;
  };
}

/** Something struck. Each mode is [hertz, seconds to fall to 1/e, gain, start phase]. */
export function ring(seconds, modes) {
  const out = blank(seconds);
  for (const [frequency, tau, gain, phase = 0] of modes) {
    if (frequency > RATE * 0.46) continue;
    // Rotating a pair of numbers is far cheaper than taking a sine for every sample.
    const turn = TAU * frequency / RATE, shrink = Math.exp(-1 / (tau * RATE));
    const c = Math.cos(turn) * shrink, s = Math.sin(turn) * shrink;
    let x = Math.cos(phase) * gain, y = Math.sin(phase) * gain;
    for (let i = 0; i < out.length; i++) {
      out[i] += y;
      const next = x * c - y * s;
      y = x * s + y * c;
      x = next;
    }
  }
  return out;
}

/**
 * A bubble of air closing up inside a liquid. Its size sets its pitch, which climbs as it nears the
 * surface (Minnaert 1933, van den Doel 2005). `radius` is in millimetres.
 */
export function bubble(radius, climb = 0.1) {
  const metres = radius / 1000;
  const frequency = 3 / metres;
  const loss = 0.13 / metres + 0.0072 * metres ** -1.5;
  const turn = turning();
  return make(Math.min(0.25, 6 / loss), t =>
    Math.sin(turn(frequency * (1 + climb * loss * t))) * Math.exp(-loss * t) * rise(t, 0.0006));
}

// --- Filters ---

/** A filter whose cutoff can move on every sample without blowing up. */
export class Filter {
  low = 0;
  band = 0; // Peaks at 1 whatever the q.
  high = 0;
  #a = 0;
  #b = 0;
  #cutoff = -1;
  #q = -1;
  #damp = 0;
  #g1 = 0;
  #g2 = 0;
  #g3 = 0;

  step(x, cutoff, q = Math.SQRT1_2) {
    if (cutoff !== this.#cutoff || q !== this.#q) {
      const g = Math.tan(Math.PI * clamp(cutoff, 5, RATE * 0.47) / RATE);
      this.#damp = 1 / q;
      this.#g1 = 1 / (1 + g * (g + this.#damp));
      this.#g2 = g * this.#g1;
      this.#g3 = g * this.#g2;
      this.#cutoff = cutoff;
      this.#q = q;
    }
    const gap = x - this.#b;
    const band = this.#g1 * this.#a + this.#g2 * gap;
    const low = this.#b + this.#g2 * this.#a + this.#g3 * gap;
    this.#a = 2 * band - this.#a;
    this.#b = 2 * low - this.#b;
    this.low = low;
    this.band = band * this.#damp;
    this.high = x - this.band - low;
    return this;
  }
}

/** `kind` is low, band or high. `cutoff` and `q` can be functions of time. */
export function filter(sound, kind, cutoff, q = Math.SQRT1_2) {
  const state = new Filter();
  const at = typeof cutoff === "function" ? cutoff : () => cutoff;
  const sharp = typeof q === "function" ? q : () => q;
  return sound.map((x, i) => state.step(x, at(i / RATE), sharp(i / RATE))[kind]);
}

/** Lifts or cuts one region. `kind` is peak, lowshelf or highshelf. */
export function tilt(sound, kind, frequency, db, q = Math.SQRT1_2) {
  const a = 10 ** (db / 40), w = TAU * frequency / RATE, cos = Math.cos(w), alpha = Math.sin(w) / (2 * q);
  const root = 2 * Math.sqrt(a) * alpha;
  const up = a + 1, down = a - 1;
  const [b0, b1, b2, a0, a1, a2] = {
    peak: [1 + alpha * a, -2 * cos, 1 - alpha * a, 1 + alpha / a, -2 * cos, 1 - alpha / a],
    lowshelf: [a * (up - down * cos + root), 2 * a * (down - up * cos), a * (up - down * cos - root),
      up + down * cos + root, -2 * (down + up * cos), up + down * cos - root],
    highshelf: [a * (up + down * cos + root), -2 * a * (down + up * cos), a * (up + down * cos - root),
      up - down * cos + root, 2 * (down - up * cos), up - down * cos - root],
  }[kind];
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  return sound.map(x => {
    const y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    return y;
  });
}

// --- Colour ---

const HALF = (() => { // A low-pass at a quarter of the rate, for going up and down by two.
  const taps = 63, middle = 31;
  const kernel = Float64Array.from({ length: taps }, (_, i) => {
    const x = i - middle, turn = TAU * i / (taps - 1);
    return (x ? Math.sin(Math.PI * x / 2) / (Math.PI * x) : 0.5) * (0.42 - 0.5 * Math.cos(turn) + 0.08 * Math.cos(2 * turn));
  });
  const total = kernel.reduce((a, b) => a + b, 0);
  return kernel.map(x => x / total);
})();

function twice(sound) {
  const out = new Float64Array(sound.length * 2);
  for (let i = 0; i < out.length; i++) {
    let value = 0;
    for (let j = (i + 31) & 1; j < 63; j += 2) {
      const from = (i + 31 - j) >> 1;
      if (from >= 0 && from < sound.length) value += sound[from] * HALF[j];
    }
    out[i] = value * 2;
  }
  return out;
}

/** Halves the sample rate, or the number of samples at the same rate. */
export function half(sound) {
  const out = new Float64Array(sound.length >> 1);
  for (let i = 0; i < out.length; i++) {
    let value = 0;
    for (let j = 0; j < 63; j++) {
      const from = 2 * i + 31 - j;
      if (from >= 0 && from < sound.length) value += sound[from] * HALF[j];
    }
    out[i] = value;
  }
  return out;
}

/** Bends a sound through `curve` at four times the rate, so the new harmonics stay clean. */
export const bend = (sound, curve) => half(half(twice(twice(sound)).map(curve)));

/** Overload. More `push` is dirtier. `lean` makes it lopsided, which adds the even harmonics. */
export function drive(sound, push = 2, lean = 0) {
  const rest = Math.tanh(lean), top = Math.tanh(push + lean) - rest;
  return bend(sound, x => (Math.tanh(x * push + lean) - rest) / top);
}

// --- Space ---

export function fft(re, im, back = false) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) {
      let swap = re[i]; re[i] = re[j]; re[j] = swap;
      swap = im[i]; im[i] = im[j]; im[j] = swap;
    }
  }
  for (let size = 2; size <= n; size <<= 1) {
    const reach = size >> 1, angle = (back ? TAU : -TAU) / size;
    const cos = new Float64Array(reach), sin = new Float64Array(reach);
    for (let k = 0; k < reach; k++) { cos[k] = Math.cos(angle * k); sin[k] = Math.sin(angle * k); }
    for (let i = 0; i < n; i += size) {
      for (let k = 0; k < reach; k++) {
        const a = i + k, b = a + reach;
        const x = re[b] * cos[k] - im[b] * sin[k], y = re[b] * sin[k] + im[b] * cos[k];
        re[b] = re[a] - x; im[b] = im[a] - y;
        re[a] += x; im[a] += y;
      }
    }
  }
  if (back) for (let i = 0; i < n; i++) { re[i] /= n; im[i] /= n; }
}

/** Plays `sound` in a space, given that space's echo of a single click. Includes the tail. */
export function convolve(sound, impulse) {
  let size = 1024;
  while (size < impulse.length * 2) size <<= 1;
  const block = size - impulse.length + 1;
  const hr = new Float64Array(size), hi = new Float64Array(size);
  hr.set(impulse);
  fft(hr, hi);
  const out = new Float64Array(sound.length + impulse.length - 1);
  for (let start = 0; start < sound.length; start += block) {
    const re = new Float64Array(size), im = new Float64Array(size);
    re.set(sound.subarray(start, start + block));
    fft(re, im);
    for (let i = 0; i < size; i++) {
      const x = re[i] * hr[i] - im[i] * hi[i];
      im[i] = re[i] * hi[i] + im[i] * hr[i];
      re[i] = x;
    }
    fft(re, im, true);
    for (let i = 0, end = Math.min(size, out.length - start); i < end; i++) out[start + i] += re[i];
  }
  return out;
}

/** How an open canyon answers a click: a few hard slaps off the walls, then a dark wash. */
export function canyon(random, { seconds = 1.2, near = 0.055, slaps = 5, bright = 3200, wash = 0.35 } = {}) {
  const out = blank(seconds);
  for (let i = 0, at = near; i < slaps; i++, at += random.between(0.03, 0.075)) {
    const slap = filter(make(0.012, t => random.noise() * fall(t, 0.0025)), "low", bright * 0.75 ** i);
    add(out, slap, at, 0.9 * 0.62 ** i * (random() < 0.5 ? -1 : 1));
  }
  const tail = make(seconds, t => random.noise() * fall(t - near, seconds / 6) * rise(t - near, 0.05));
  add(out, filter(tail, "low", t => bright * 0.5 * fall(t, seconds) + 200), 0, wash);
  return filter(out, "high", 160);
}

// --- Level ---

/** How loud a stereo sound is over its loudest `window` seconds, in LUFS (ITU-R BS.1770). */
export function loudness(channels, window = 0.1) {
  const pair = channels.length > 1 ? channels : [channels[0], channels[0]]; // Mono comes out of both speakers.
  const heard = pair.map(c => filter(tilt(c, "highshelf", 1500, 4), "high", 38, 0.5));
  const span = samples(window);
  let running = 0, most = 0;
  for (let i = 0; i < heard[0].length; i++) {
    for (const c of heard) running += c[i] ** 2 - (i >= span ? c[i - span] ** 2 : 0);
    most = Math.max(most, running);
  }
  return -0.691 + 10 * Math.log10(most / span + 1e-12);
}

/** Holds peaks under `ceiling` by ducking just before they arrive, instead of clipping them. */
export function limit(channels, ceiling = 0.97, ahead = 0.0015, release = 0.06) {
  const span = samples(ahead), length = channels[0].length;
  const need = new Float64Array(length).fill(1);
  for (let i = 0; i < length; i++) {
    let top = 0;
    for (const c of channels) top = Math.max(top, Math.abs(c[i]));
    if (top > ceiling) for (let j = Math.max(0, i - span); j <= i; j++) need[j] = Math.min(need[j], ceiling / top);
  }
  let gain = 1;
  const down = Math.exp(-4 / span), back = Math.exp(-1 / (release * RATE));
  const gains = need.map(goal => gain = goal + (gain - goal) * (goal < gain ? down : back));
  return channels.map(c => c.map((x, i) => clamp(x * gains[i], -ceiling, ceiling)));
}

/** Evens out a mix. The channels share one gain, so the stereo picture stays put. */
export function squeeze(channels, { threshold = -18, ratio = 3, attack = 0.01, release = 0.12, makeup = 0 } = {}) {
  const up = Math.exp(-1 / (attack * RATE)), down = Math.exp(-1 / (release * RATE));
  let follow = -90;
  const gains = channels[0].map((_, i) => {
    let top = 1e-6;
    for (const c of channels) top = Math.max(top, Math.abs(c[i]));
    const db = 20 * Math.log10(top);
    follow = db + (follow - db) * (db > follow ? up : down);
    return level(Math.min(0, (threshold - follow) * (1 - 1 / ratio)) + makeup);
  });
  return channels.map(c => c.map((x, i) => x * gains[i]));
}

/** Drops the silent end and fades what is left, so the voice playing it is free again sooner. */
export function trim(channels, floor = -60, fade = 0.012) {
  const quiet = level(floor) * peak(...channels);
  let last = channels[0].length;
  while (last > 1 && channels.every(c => Math.abs(c[last - 1]) < quiet)) last--;
  const length = Math.min(channels[0].length, last + samples(fade));
  return channels.map(c => c.slice(0, length).map((x, i) => x * rise((length - i) / RATE, fade)));
}

// --- Files ---

/** A 16-bit WAV. */
export function wav(channels, rate = RATE) {
  const count = channels[0].length, width = channels.length * 2;
  const file = Buffer.alloc(44 + count * width);
  file.write("RIFF", 0); file.writeUInt32LE(36 + count * width, 4); file.write("WAVEfmt ", 8);
  file.writeUInt32LE(16, 16); file.writeUInt16LE(1, 20); file.writeUInt16LE(channels.length, 22);
  file.writeUInt32LE(rate, 24); file.writeUInt32LE(rate * width, 28);
  file.writeUInt16LE(width, 32); file.writeUInt16LE(16, 34);
  file.write("data", 36); file.writeUInt32LE(count * width, 40);
  for (let i = 0; i < count; i++) {
    channels.forEach((c, k) => file.writeInt16LE(Math.round(clamp(c[i], -1, 1) * 32767), 44 + i * width + k * 2));
  }
  return file;
}
