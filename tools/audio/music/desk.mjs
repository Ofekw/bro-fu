// The mixing desk: the rooms, echoes and machines a song is sent through. Sounds here are stereo.
import { Filter, RATE, TAU, add, blank, clamp, convolve, drive, fall, filter, level, loudness, make, mix, peak, place, read, ring, rise, samples, scale, sum, tilt } from "../dsp.mjs";

export const pair = seconds => [blank(seconds), blank(seconds)];
export const both = sound => [sound, sound];
export const each = (channels, change) => channels.map(change);

/** Puts one sound at a place between the speakers. */
export function pan(sound, where) {
  const angle = (clamp(where, -1, 1) + 1) * Math.PI / 4;
  return [scale(sound, Math.cos(angle) * Math.SQRT2), scale(sound, Math.sin(angle) * Math.SQRT2)];
}

/** Adds a sound to several buses at once: send(sound, [[mix, 0], [hall, -12]]), in dB. */
export function send(sound, buses) {
  for (const [bus, db] of buses) sound.forEach((side, i) => add(bus[i], side, 0, level(db)));
}

/** Wide and slowly swirling: two copies whose pitch drifts apart and back. */
export function chorus([left, right], { depth = 0.0022, base = 0.011, rate = 0.45, wet = 0.5 } = {}) {
  return [left, right].map((sound, side) => {
    const turn = side * Math.PI * 0.6;
    return sound.map((x, i) => {
      const t = i / RATE;
      const one = base + depth * Math.sin(TAU * rate * t + turn), two = base * 1.45 + depth * 0.8 * Math.sin(TAU * rate * 0.63 * t + turn + 2.1);
      return x * (1 - wet * 0.35) + wet * 0.62 * (read(sound, i - one * RATE) + read(sound, i - two * RATE));
    });
  });
}

/** The shudder of an old amplifier: `rate` times a second, by `depth`. */
export const tremble = (channels, rate, depth = 0.5) =>
  channels.map(c => c.map((x, i) => x * (1 - depth * (0.5 - 0.5 * Math.cos(TAU * rate * i / RATE)))));

const VOWELS = { ah: [[690, 7, 1], [1120, 9, 0.55], [2650, 11, 0.2], [3400, 12, 0.12]], oh: [[430, 7, 1], [820, 9, 0.5], [2600, 11, 0.12], [3300, 12, 0.07]] };

/** Shapes a chord like a mouth would, so a synthesizer sounds like a choir. */
export function sing(channels, vowel = "ah", dry = 0.12) {
  return channels.map(c => {
    const out = scale(c, dry);
    for (const [hz, narrow, gain] of VOWELS[vowel]) add(out, filter(c, "band", hz, narrow), 0, gain * 2);
    return out;
  });
}

/**
 * A worn tape echo. Each repeat is darker, thinner and a little out of tune. `cross` sends the repeats
 * from side to side. Returns only the echoes.
 */
export function echo(channels, { time, back = 0.45, dark = 2700, thin = 210, wow = 0.0011, cross = true } = {}) {
  const length = channels[0].length, size = samples(time * 1.2) + 8;
  const lines = [new Float64Array(size), new Float64Array(size)], out = [new Float64Array(length), new Float64Array(length)];
  const lows = [new Filter(), new Filter()], highs = [new Filter(), new Filter()];
  for (let i = 0; i < length; i++) {
    const t = i / RATE;
    const late = (time + wow * (Math.sin(TAU * 0.61 * t) + 0.35 * Math.sin(TAU * 1.37 * t + 1) + 0.1 * Math.sin(TAU * 6.1 * t))) * RATE;
    const wet = lines.map((line, side) => {
      const at = i - late, whole = Math.floor(at), part = at - whole;
      if (whole < 1) return 0;
      const a = line[whole % size], b = line[(whole + 1) % size];
      return Math.tanh(highs[side].step(lows[side].step(a + (b - a) * part, dark, 0.6).low, thin, 0.6).high * 1.05);
    });
    for (let side = 0; side < 2; side++) {
      out[side][i] = wet[side];
      const from = cross ? 1 - side : side;
      const dry = cross ? (side === 0 ? (channels[0][i] + channels[1][i]) * 0.5 : 0) : channels[side][i];
      lines[side][i % size] = dry + wet[from] * back;
    }
  }
  return out;
}

const LINES = [1433, 1601, 1867, 2053, 2251, 2399, 2617, 2797, 3001, 3203, 3407, 3607, 3803, 4001, 4211, 4409];
const SMEAR = [[229, 173, 613, 449], [241, 181, 601, 461]];

/**
 * A long, lush hall whose walls never sit still, so its tail shimmers and doesn't ring. `seconds` is how
 * long it takes to fall 60 dB. Returns only the hall.
 */
export function hall(channels, { seconds = 3.2, size = 1, dark = 4300, low = 170, before = 0.028, sway = 9 } = {}) {
  const length = channels[0].length, wait = samples(before);
  const spans = LINES.map(n => Math.round(n * size)), reach = 8192, mask = reach - 1; // Longer than any line.
  if (Math.max(...spans) + sway + 4 > reach) throw new Error("The hall is too big for its delay lines.");
  const lines = spans.map(() => new Float64Array(reach)), damp = new Float64Array(16);
  const loss = spans.map(n => 10 ** (-3 * n / (seconds * RATE)));
  const soft = Math.exp(-TAU * dark / RATE);
  const speed = spans.map((_, i) => TAU * (0.11 + 0.047 * i) / RATE), phase = spans.map((_, i) => i * 2.4);
  const thinned = channels.map(c => filter(c, "high", low));
  const smeared = thinned.map((c, side) => SMEAR[side].reduce((sound, span) => {
    const past = new Float64Array(span); let at = 0;
    return sound.map(x => { const old = past[at], y = old - 0.62 * x; past[at] = x + 0.62 * y; if (++at === span) at = 0; return y; });
  }, c));
  const out = [new Float64Array(length), new Float64Array(length)], v = new Float64Array(16);
  for (let i = 0; i < length; i++) {
    for (let k = 0; k < 16; k++) {
      const at = i - spans[k] - sway * (1 + Math.sin(phase[k] + speed[k] * i)) * 0.5, whole = Math.floor(at), part = at - whole;
      const a = lines[k][whole & mask], b = lines[k][(whole + 1) & mask];
      damp[k] = (a + (b - a) * part) * (1 - soft) + damp[k] * soft;
      v[k] = damp[k] * loss[k];
    }
    let l = 0, r = 0;
    for (let k = 0; k < 16; k += 2) { l += k & 4 ? -v[k] : v[k]; r += k & 4 ? -v[k + 1] : v[k + 1]; }
    out[0][i] = l * 0.35; out[1][i] = r * 0.35;
    for (let reachK = 1; reachK < 16; reachK <<= 1) { // Everything comes back through everything else.
      for (let k = 0; k < 16; k++) if (!(k & reachK)) { const a = v[k], b = v[k | reachK]; v[k] = a + b; v[k | reachK] = a - b; }
    }
    const inL = i >= wait ? smeared[0][i - wait] : 0, inR = i >= wait ? smeared[1][i - wait] : 0;
    for (let k = 0; k < 16; k++) lines[k][i & mask] = v[k] * 0.25 + (k & 1 ? inR : inL) * (k & 2 ? -0.5 : 0.5);
  }
  return out;
}

/** A small wooden room with the drums in it: close walls, then half a second of air. */
export function room(random, channels, { seconds = 0.55, bright = 6200 } = {}) {
  const walls = [0, 1].map(side => {
    const out = blank(seconds);
    for (let i = 0; i < 14; i++) out[samples(random.between(0.004, 0.045) + side * 0.0007)] += random.between(0.2, 0.7) * (random() < 0.5 ? -1 : 1) * 0.94 ** i;
    const tail = make(seconds, t => random.noise() * fall(t, seconds / 5.5) * rise(t - 0.006, 0.02) * 0.16);
    return filter(filter(add(out, tail), "low", bright, 0.6), "high", 120);
  });
  return channels.map((c, side) => convolve(c, walls[side]).slice(0, c.length));
}

/** Ducks a sound every time the kick lands, so the two breathe together. */
export function pump(channels, times, { depth = 0.6, hold = 0.03, back = 0.24 } = {}) {
  const length = channels[0].length, gains = new Float64Array(length).fill(1);
  for (const at of times) {
    for (let i = samples(at), t = 0; t < hold + back && i < length; i++, t += 1 / RATE) {
      const down = 1 - depth * rise(t, 0.004) * (1 - rise(t - hold, back));
      if (i >= 0) gains[i] = Math.min(gains[i], down);
    }
  }
  return channels.map(c => c.map((x, i) => x * gains[i]));
}

/** Sides wider or narrower. Everything under `low` stays in the middle. */
export function width([left, right], amount = 1, low = 140) {
  const middle = left.map((x, i) => (x + right[i]) * 0.5);
  const side = filter(left.map((x, i) => (x - right[i]) * 0.5 * amount), "high", low);
  return [middle.map((x, i) => x + side[i]), middle.map((x, i) => x - side[i])];
}

/** A compressor that listens to average level, for glue and not for punch. */
export function glue(channels, { threshold = -20, ratio = 2, attack = 0.03, release = 0.22, knee = 8, dry = 0 } = {}) {
  const heard = channels.map(c => filter(c, "high", 90));
  const span = 1 - Math.exp(-1 / (0.012 * RATE)), up = Math.exp(-1 / (attack * RATE)), down = Math.exp(-1 / (release * RATE));
  let power = 0, gain = 0;
  const gains = heard[0].map((_, i) => {
    let now = 0;
    for (const c of heard) now += c[i] * c[i];
    power += (now / channels.length - power) * span;
    const over = 10 * Math.log10(power + 1e-12) - threshold;
    const want = over < -knee / 2 ? 0 : over > knee / 2 ? over * (1 / ratio - 1) : (1 / ratio - 1) * (over + knee / 2) ** 2 / (2 * knee);
    gain = want + (gain - want) * (want < gain ? up : down);
    return 10 ** (gain / 20);
  });
  return channels.map(c => c.map((x, i) => x * mix(gains[i], 1, dry)));
}

/** Warmth, glue and a set loudness for layers that play together. The loudness is that of all of them at once. */
export function masters(layers, { loud = -15, warm = 1.15, low = 0.8, air = 1.2 } = {}) {
  const together = list => overall([0, 1].map(side => sum(...list.map(layer => layer[side]))));
  let out = layers.map(layer => layer.map(c => tilt(tilt(filter(c, "high", 28, 0.7), "lowshelf", 90, low), "highshelf", 9000, air)));
  out = out.map(layer => glue(layer, { threshold: 20 * Math.log10(rms(layer)) + 1, ratio: 1.7, attack: 0.04, release: 0.25 }));
  const before = level(-17 - together(out));
  out = out.map(layer => layer.map(c => drive(scale(c, before), warm, 0.04)));
  const gain = level(loud - together(out));
  return out.map(layer => layer.map(c => scale(c, gain)));
}

/** The last machine for a whole song, which also keeps it from clipping. */
export const master = (channels, { ceiling = 0.9, hold = limiter, ...settings } = {}) => hold(masters([channels], settings)[0], ceiling);

/**
 * A band with a canyon on top of it: they play on, and this is what gets through the rock. The pebbles up here hop on
 * every kick and come down again a `hop` later, so you can hear the beat where you can't hear the bass.
 */
export function buried(random, band, { kicks, hop, through = -3, pebbles = -12 }) {
  const under = band.map(side => tilt(filter(filter(side, "low", 460, 0.8), "low", 1000, 0.6), "peak", 230, 4, 0.8));
  const over = band.map(side => new Float64Array(side.length));
  for (const kick of kicks) {
    for (let i = 0; i < 5; i++) {
      const hz = random.octaves(1500, 3800), where = random.between(-0.8, 0.8), late = random.between(0, 0.012);
      const stone = ring(0.03, [[hz, 0.0035, 1], [hz * 1.62, 0.002, 0.5]]);
      place(over, stone, kick + late, random.between(0.4, 1), where);
      place(over, stone, kick + hop + late * 2, random.between(0.2, 0.55), where);
    }
  }
  const rock = level(through), stones = level(overall(under) + through + pebbles - overall(over));
  return under.map((side, i) => add(scale(side, rock), over[i], 0, stones));
}

const rms = channels => Math.sqrt(channels.reduce((sum, c) => sum + c.reduce((a, x) => a + x * x, 0) / c.length, 0) / channels.length);

/** Loudness over a whole song, in LUFS, leaving out its silences (ITU-R BS.1770). */
export function overall(channels) {
  const heard = channels.map(c => filter(tilt(c, "highshelf", 1500, 4), "high", 38, 0.5));
  const block = samples(0.4), hop = samples(0.1), powers = [];
  for (let start = 0; start + block <= heard[0].length; start += hop) {
    let power = 0;
    for (const c of heard) for (let i = start; i < start + block; i++) power += c[i] * c[i];
    powers.push(power / block);
  }
  const mean = list => list.reduce((a, b) => a + b, 0) / Math.max(1, list.length);
  const say = power => -0.691 + 10 * Math.log10(power + 1e-12);
  const loud = powers.filter(power => say(power) > -70), gate = say(mean(loud)) - 10;
  return say(mean(loud.filter(power => say(power) > gate)));
}

/** Holds the peaks of a whole song under a ceiling, looking a little ahead. */
export function limiter(channels, ceiling = 0.9, ahead = 0.002, release = 0.09) {
  const span = samples(ahead), length = channels[0].length;
  const need = new Float64Array(length + span).fill(1);
  for (let i = 0; i < length; i++) need[i] = Math.min(1, ceiling / Math.max(1e-9, Math.abs(channels[0][i]), Math.abs(channels[1][i])));
  // The lowest gain wanted in the next `span` samples, found with a sliding window.
  const queue = new Int32Array(length + span + 1); let head = 0, tail = 0;
  const lowest = new Float64Array(length);
  for (let i = 0; i < length + span; i++) {
    while (tail > head && need[queue[tail - 1]] >= need[i]) tail--;
    queue[tail++] = i;
    if (queue[head] <= i - span - 1) head++;
    if (i >= span) lowest[i - span] = need[queue[head]];
  }
  const back = Math.exp(-1 / (release * RATE)); let gain = 1;
  const eased = lowest.map(want => gain = want < gain ? want : want + (gain - want) * back);
  let running = 0; const smooth = new Float64Array(length); // An average over the look-ahead has no corners.
  for (let i = 0; i < length; i++) {
    running += eased[i] - (i >= span ? eased[i - span] : 0);
    smooth[i] = running / Math.min(i + 1, span);
  }
  return channels.map(c => c.map((x, i) => clamp(x * Math.min(smooth[i], 1), -ceiling, ceiling)));
}

export const report = channels => `${overall(channels).toFixed(1)} LUFS, loudest tenth ${loudness(channels).toFixed(1)}, peak ${(20 * Math.log10(peak(...channels))).toFixed(1)} dB`;
