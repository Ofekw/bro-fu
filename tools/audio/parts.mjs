// Layers that more than one effect is built from.
import {
  RATE, TAU, add, blank, bubble, canyon, convolve, drive, fall, filter, Filter, make, mix, pink, place, ring, rise, scale, sum, turning,
} from "./dsp.mjs";

/** The first instant of a hard hit: a snap of noise and a click that drops too fast to have a pitch. */
export function crack(random, { low = 1500, high = 6500, tau = 0.0026, click = 0.7 } = {}) {
  const hiss = filter(filter(make(0.03, t => random.noise() * fall(t, tau)), "high", low), "low", high);
  const turn = turning(0.6);
  const tick = make(0.012, t => Math.sin(turn(260 + 2100 * fall(t, 0.0016))) * fall(t, 0.0022));
  return sum(scale(hiss, 1.5), scale(tick, click));
}

/**
 * A blow to something heavy. The pitch drops fast enough to feel like a push, and overload adds the
 * harmonics that let a speaker with no bass still suggest it.
 */
export function thump(seconds, { floor = 48, drop = 190, sag = 60, hold = 0.025, tau = 0.09, push = 2.4, lean = 0.4 } = {}) {
  const turn = turning();
  return drive(make(seconds, t =>
    Math.sin(turn(floor + drop * fall(t, 0.018) + sag * fall(t, 0.06))) * rise(t, 0.0012) * (t < hold ? 1 : fall(t - hold, tau))),
  push, lean);
}

/** An open hand on wet skin: a burst of noise that goes dull as fast as it goes quiet. */
export function slap(random, { low = 350, high = 7000, tau = 0.014 } = {}) {
  const hiss = make(0.15, t => random.noise() * rise(t, 0.0004) * fall(t, tau));
  return filter(filter(hiss, "low", t => mix(1100, high, fall(t, tau * 1.5))), "high", low);
}

/** A click and a short wooden or metal knock, for anything mechanical. */
export function clunk(random, hz, { tau = 0.014, bright = 0.5 } = {}) {
  const out = ring(0.12, [[hz, tau, 1], [hz * 1.63, tau * 0.7, 0.7, 1], [hz * 2.41, tau * 0.5, 0.5, 2], [hz * 4.2, tau * 0.25, bright, 3]]);
  return add(out, make(0.005, t => random.noise() * fall(t, 0.0008)), 0, 0.8 * bright + 0.3);
}

/** Struck metal with `count` notes between two pitches, none of them in tune with each other. */
export const lump = (random, { low, high, count, tau, slope = 0.5, long = 0.2 }) => ring(long, Array.from({ length: count }, (_, k) => {
  const hz = low * (high / low) ** ((k + random()) / count);
  return [hz, tau * (low / hz) ** 0.35 * random.between(0.6, 1.2), (low / hz) ** slope * random.between(0.3, 1), random() * TAU];
}));

/** Bones, celery, dry sticks: a crowd of short snaps, most of them straight away. */
export function snaps(random, { count = 9, spread = 0.07, low = 700, high = 3200, dry = 0.006 } = {}) {
  const out = blank(spread + 0.06);
  for (let i = 0; i < count; i++) {
    const root = random.octaves(low, high), tau = dry * random.between(0.5, 1.6);
    const snap = ring(0.04, [
      [root, tau, 0.6, random() * 6], [root * random.between(1.4, 1.9), tau * 0.7, 0.45, random() * 6],
      [root * random.between(2.3, 3.4), tau * 0.45, 0.35, random() * 6],
    ]);
    const chip = make(0.004, t => random.noise() * fall(t, 0.0009));
    add(snap, chip, 0, 0.7);
    add(out, snap, spread * random() ** 2, random.between(0.35, 1) * (1 - 0.4 * i / count));
  }
  return out;
}

/**
 * Wet skin clapping together and peeling apart. Each flap lets out less air than the last and takes
 * longer to come, while the mouth it leaves through closes from bright to dull.
 */
export function splat(random, {
  seconds = 0.26, bright = 2500, dull = 620, close = 0.055, gap = 0.015, slow = 1.22, tau = 0.075, q = 1.7,
} = {}) {
  const flaps = blank(seconds);
  for (let at = 0, wait = gap, first = true; at < seconds - 0.02; at += wait * random.between(0.7, 1.35), wait *= slow) {
    const size = (first ? 1 : random.between(0.45, 1)) * fall(at, tau);
    const snap = random.between(0.004, 0.011) * (1 + at * 5);
    add(flaps, make(Math.min(0.08, snap * 6), t => rise(t, 0.0011) * fall(t, snap)), at, size);
    first = false;
  }
  const air = pink(random), one = new Filter(), two = new Filter(), low = new Filter();
  return flaps.map((open, i) => {
    const t = i / RATE, x = air() * 1.6 + random.noise() * 0.35;
    const mouth = mix(dull, bright, fall(t, close));
    const wet = one.step(x, mouth, q).band * 1.1 + two.step(x, mouth * 0.43, q * 1.15).band * 1.5
      + low.step(x, 260, 0.8).low * 0.9;
    return wet * open;
  });
}

/**
 * Soft fruit under a hammer: thousands of tiny wet pops a second, thinning out fast. Each one bends up
 * as it closes. `from` and `to` are pops a second, and `thin` is how long the crowd takes to clear.
 */
export function mush(random, {
  seconds = 0.5, from = 2500, to = 90, thin = 0.065, low = 500, high = 5200, dull = 0.5, tau = 0.0022, bend = 0.12, grit = 0.7, few = 1.6,
} = {}) {
  const out = blank(seconds + 0.1);
  for (let at = 0; at < seconds;) {
    const left = fall(at, thin), rate = to * (1 - at / seconds) + from * left + 5;
    const hz = random.octaves(low, mix(high * dull, high, left));
    const long = tau * (900 / hz) ** 0.5 * random.between(0.6, 1.8), lift = bend * random.between(0.2, 1.8);
    const size = (random() ** few * 0.9 + 0.1) * (0.35 + 0.65 * left) * Math.min(1, 12 / Math.sqrt(rate));
    const turn = turning(random() * TAU);
    add(out, make(long * 7, t =>
      (Math.sin(turn(hz * (1 + lift * t / long))) + grit * random.noise() * fall(t, long * 0.4)) * fall(t, long) * rise(t, 0.0003)), at, size);
    at += random.wait(1 / rate);
  }
  return out;
}

/** Something sticky pulling apart in tiny slips, through a mouth that slides from `start` to `end` hertz. */
export function squelch(random, { seconds = 0.16, slip = 170, start = 500, end = 1500, q = 6, wander = 0.25 } = {}) {
  const push = blank(seconds);
  for (let at = 0; at < seconds; at += random.wait(1 / slip) * 0.6 + 0.4 / slip) {
    add(push, make(0.002, t => random.noise() * fall(t, 0.0006)), at, random.between(0.4, 1));
  }
  const one = new Filter(), two = new Filter();
  let drift = 0;
  return push.map((x, i) => {
    const s = i / push.length;
    drift += (random.noise() * wander - drift) * 0.004;
    const hz = start * (end / start) ** s * (1 + drift * 6);
    return (one.step(x, hz, q).band * 2.4 + two.step(x, hz * 2.1, q * 0.8).band * 1.4) * rise(s, 0.08) * (1 - s) ** 0.7 * 3;
  });
}

/** A handful of liquid breaking up in the air and coming down as drops of every size. */
export function spray(random, {
  seconds = 0.7, from = 0.03, rate = 230, thin = 2, small = 0.7, large = 4.6, wide = 0.85, wet = 1, hiss = 1,
} = {}) {
  const out = [blank(seconds + 0.12), blank(seconds + 0.12)];
  for (let at = from; at < seconds;) {
    const left = 1 - (at - from) / (seconds - from);
    const strong = Math.min(1, 0.16 / (random() ** 0.6 + 0.12)) * (0.25 + 0.75 * left ** 1.2);
    const pan = random.noise() * wide * Math.min(1, 0.35 + (at - from) * 6);
    if (random() < 0.62) {
      place(out, bubble(random.octaves(small, large), random.between(0.04, 0.22)), at, strong * 0.62 * wet, pan);
    }
    const band = random.octaves(1300, 6800), tau = random.between(0.0006, 0.0026);
    const tick = filter(make(tau * 7, t => random.noise() * fall(t, tau)), "band", band, 0.9);
    place(out, tick, at, strong * 1.25 * hiss, pan);
    at += random.wait(1 / (rate * left ** thin + 9));
  }
  return out;
}

/**
 * Air trapped under wet skin, fluttering out. A lip slaps open and shut at `rate` times a second and
 * never at an even pace, and every puff leaves through a mouth of a different size, so it has a throat
 * but no note.
 */
export function gurgle(random, { seconds = 0.2, rate = 46, low = 320, high = 1100, slow = 0.5, q = 3.2, breath = 0.1 } = {}) {
  const out = blank(seconds + 0.06);
  let mouth = random.octaves(low, high);
  for (let at = 0; at < seconds;) {
    const s = at / seconds, gap = 1 / (rate * (1 - slow * s));
    mouth = mix(mouth, random.octaves(low, high), random.between(0.3, 1));
    const open = Math.min(0.03, gap * random.between(0.5, 0.9)), slack = random.between(0.85, 1.12);
    const one = new Filter(), two = new Filter(), from = mouth;
    const puff = make(open * 2.2, t => {
      const x = random.noise() * rise(t, 0.0009) * fall(t, open * 0.42);
      const hz = from * (1 + (slack - 1) * t / open);
      return one.step(x, hz, q).band * 1.5 + two.step(x, hz * 2.3, q).band * 0.8 + x * breath;
    });
    add(out, puff, at, random.between(0.45, 1) * (1 - s) ** 0.8);
    at += gap * random.between(0.45, 1.6);
  }
  return out;
}

/** The canyon answering, quietly. Takes and returns stereo, and keeps the walls different each side. */
export function outdoors(channels, random, { gain = 0.13, ...walls } = {}) {
  return channels.map(c => {
    const back = convolve(c, canyon(random, walls));
    const out = new Float64Array(back.length);
    add(out, c);
    return add(out, back, 0, gain);
  });
}

/** Several takes of one mono sound, so one that's heard constantly is never quite the same twice. */
export const takes = (name, count, build, options = {}) => Array.from({ length: count }, (_, i) => (
  { name: `${name}_${i + 1}`, make: random => [build(random, i)], ...options }));
