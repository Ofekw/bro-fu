// Everything a fighter can pick up. Each one is an everyday sound that belongs to it alone, so players
// can tell what somebody just took without looking. They agree with the signs in game/ui/icons.gd: a
// bee is a bee, and Cashback's frog says so. Notes come from E F# G# A B C#, which the soundtrack
// always has room for.
import {
  RATE, TAU, add, blank, blend, drive, fall, filter, Filter, make, mix, pair, place, ring, rise, samples, scale, shape, sum, swing, tape,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, slap, thump } from "../parts.mjs";
import {
  bell, coin, crackle, gold, horn, hubcap, organ, pipe, ribbit, saucer, shake, tick, whistle, wings,
} from "../voices.mjs";

// --- The suits ---

/** Spin Doc: a hubcap rolls round on its rim, faster and faster, until a hand slaps it flat. */
function spin(random) {
  // Its first knocks come at 0, 0.12 and 0.2 s, so nobody takes it for the blows of Heavy World.
  const end = 0.5, out = pair(0.85);
  blend(out, hubcap(random, end, t => 6.4 * 2 ** (t / 0.173), { gain: t => 1 - 0.45 * t / end }));
  const palm = pair(0.2);
  place(palm, clunk(random, 676, { bright: 0.7 }), 0, 1);
  place(palm, slap(random, { low: 500, high: 6500, tau: 0.007 }), 0, 1.2);
  return blend(out, palm, end + 0.01, 1.2);
}

/** Hype Man: an air horn over a crowd, three short blasts and a long one. */
function hype(random) {
  const out = pair(1.0);
  for (const [at, long] of [[0, 0.07], [0.098, 0.07], [0.196, 0.07], [0.294, 0.46]]) place(out, horn(random, long, [554.37]), at);
  return outdoors(out, random, { gain: 0.2, near: 0.085, slaps: 4, bright: 3600, wash: 0.25, seconds: 0.9 });
}

/** Tax Comet: a firework shoots up, opens within a quarter of a second, and its sparks snap one by one. */
function comet(random) {
  const up = 0.2, open = up + 0.025, long = 0.6, sparks = 14, out = pair(1.3), air = new Filter();
  const climb = whistle(random, up, t => 1500 * 2.6 ** ((t / up) ** 0.6) * (1 + 0.02 * Math.sin(TAU * 17 * t)));
  place(out, shape(climb, t => rise(t, 0.008) * mix(0.75, 1, t / up) * rise(up - t, 0.03)), 0, 0.95, -0.15);
  const burst = make(0.6, t => air.step(random.noise(), 180 + 5200 * fall(t, 0.022) + 700 * fall(t, 0.11), 0.6).low
    * (fall(t, 0.03) + 0.45 * fall(t, 0.13)) * rise(t, 0.0008));
  place(out, drive(burst, 3, 0.1), open, 1.12);
  place(out, thump(0.3, { floor: 62, drop: 170, sag: 25, hold: 0.012, tau: 0.05, push: 2.2 }), open, 0.28);
  blend(out, crackle(random, long, { low: 3500, high: 12000 }), open + 0.05, 1.4);
  for (let i = 0; i < sparks; i++) {
    const at = open + 0.09 + (long - 0.1) * ((i + random.between(0.1, 0.9)) / sparks) ** 0.9;
    const spark = crack(random, { low: random.between(2500, 4500), high: 13000, tau: random.between(0.002, 0.005), click: 0.2 });
    place(out, spark, at, random.between(0.35, 0.8) * (1 - 0.35 * i / sparks), random.noise());
  }
  return outdoors(out, random, { gain: 0.12, near: 0.12, slaps: 6, bright: 2600, wash: 0.35, seconds: 1 });
}

/** Skip Ad: an advert's jingle sticks, somebody runs it forward, and the button goes in. */
function skip(random) {
  const step = 0.062, tune = [830.61, 987.77, 1318.51];
  const jingle = blank(0.24);
  tune.forEach((hz, i) => {
    add(jingle, organ(step + 0.03, [hz, hz * 0.75]), i * step, 0.8);
    add(jingle, ring(0.09, [[hz * 2, 0.05, 0.5], [hz * 5.4, 0.012, 0.3, 1]]), i * step, 0.8);
  });
  const out = pair(0.95), first = jingle.slice(0, Math.round((2 * step + 0.044) * RATE));
  place(out, shape(first, t => rise(first.length / RATE - t, 0.002)), 0, 1);
  // The same 38 ms over and over, the way a stream freezes.
  const stuck = jingle.slice(Math.round((2 * step + 0.006) * RATE), Math.round((2 * step + 0.044) * RATE));
  let at = 2 * step + 0.044;
  for (let i = 0; i < 5; i++, at += 0.038) place(out, shape(stuck, t => rise(t, 0.0012) * rise(0.038 - t, 0.0012)), at, 1, i % 2 ? 0.45 : -0.45);
  // The rest of the advert, five times too fast.
  const rest = blank(1.9);
  for (let t = 0, i = 0; t < 1.8; t += random.pick([0.09, 0.09, 0.18]), i++) {
    const hz = 415.3 * random.pick([1, 1.125, 1.25, 1.5, 1.6875, 2, 2.25]);
    add(rest, organ(0.16, [hz, hz * 1.5], { tau: 0.09 }), t, random.between(0.6, 1));
    if (i % 2) add(rest, make(0.05, s => random.noise() * fall(s, 0.012)), t, 0.6);
  }
  const rush = shape(tape(rest, t => 2.6 + 26 * t, 0.215), t => rise(t, 0.012) * rise(0.215 - t, 0.004));
  place(out, filter(rush, "low", 9000), at + 0.006, 0.75);
  const boop = (hz, long) => make(long, t => (Math.sin(TAU * hz * t) + 0.3 * Math.sin(TAU * hz * 2 * t)) * rise(t, 0.003) * rise(long - t, 0.02));
  place(out, boop(659.26, 0.055), at + 0.242, 0.95);
  place(out, boop(987.77, 0.11), at + 0.302, 0.95);
  return out;
}

/** Buzz CEO: a bee makes two quick darts at your ear, then goes past it, much too close. */
function buzz(random) {
  const out = pair(0.9), long = 0.695, near = t => (t - long * 0.4) / 0.18;
  for (const [at, last, low, high, pan] of [[0, 0.075, 250, 440, -0.5], [0.1, 0.085, 280, 540, 0.35]]) {
    const dart = wings(random, last, t => low * (high / low) ** (t / last), {
      edge: 1.6, air: 1.6, gain: t => rise(t, 0.006) * rise(last - t, 0.01) * mix(0.75, 1, t / last),
    });
    place(out, filter(dart, "high", 900, 0.7), at, 1.35, pan);
    place(out, dart, at, 0.36, pan);
  }
  const bee = wings(random, long, t => 226 * (1 - 0.06 * Math.tanh(near(t))), {
    edge: 1.3, air: 0.9, gain: t => (0.3 + 0.8 / (1 + near(t) ** 2)) * rise(t, 0.02) * rise(long - t, 0.12),
  });
  return blend(out, swing(bee, t => 0.9 * Math.tanh(0.9 * near(t))), 0.185, 1.5);
}

/** Cashback: the key goes down, the bell goes up, the drawer shoots out, and there's a frog in it. */
function cash(random) {
  const out = pair(1.2), at = 0.075;
  place(out, clunk(random, 330, { tau: 0.012 }), 0, 0.9, -0.2);
  place(out, clunk(random, 520, { tau: 0.009 }), 0.034, 0.8, 0.1);
  place(out, bell(random, 0.95, 1975.53, { long: 0.3 }), at, 0.95, 0.12);
  const runners = make(0.12, t => random.noise() * (0.55 + 0.45 * Math.sin(TAU * 95 * t)) * rise(t, 0.02) * rise(0.12 - t, 0.012));
  place(out, filter(runners, "band", t => 700 + 5200 * t, 1.1), at + 0.065, 1.1);
  place(out, clunk(random, 212, { tau: 0.022, bright: 0.7 }), at + 0.19, 1.25);
  for (let i = 0; i < 8; i++) {
    place(out, coin(random, { size: random.between(0.85, 1.35), bounces: 3 }), at + 0.2 + 0.16 * random() ** 1.3, random.between(0.3, 0.6), random.noise() * 0.75);
  }
  place(out, ribbit(random), 0.5, 1);
  return outdoors(out, random, { gain: 0.08, near: 0.05, slaps: 3, bright: 3000, seconds: 0.4 });
}

/** Orb Boss: a flying saucer from an old film sinks out of the sky, wobbling as it circles. */
function orbit(random) {
  const long = 0.95, wobble = { shiver: 11.5, depth: 0.22 }, out = pair(long + 0.1);
  const sink = t => 740 * (465 / 740) ** ((t / long) ** 1.7) * 2 ** (0.145 * Math.sin(TAU * t / long));
  const swell = t => rise(t, 0.004) * rise(long - t, 0.04) * (0.8 + 0.2 * t / long);
  const circle = t => 0.85 * Math.sin(TAU * (3 * t - 1.2 * t * t));
  blend(out, swing(shape(saucer(long, sink, wobble), swell), circle), 0, 0.8);
  blend(out, swing(shape(saucer(long, t => sink(t) * 0.735, { ...wobble, late: Math.PI }), swell), t => -circle(t)), 0, 0.13);
  const engine = make(long, t => Math.sin(TAU * 109 * t) * (0.6 + 0.4 * Math.sin(TAU * wobble.shiver * t)) * swell(t));
  place(out, drive(engine, 2.4, 0.3), 0, 0.21);
  return outdoors(out, random, { gain: 0.14, near: 0.11, slaps: 4, bright: 3000, wash: 0.3, seconds: 0.77 });
}

/** Late Fee: tick, tock, a little door, and the cuckoo. */
function lag(random) {
  const out = pair(1.0);
  place(out, tick(random, 2300), 0, 1.25, -0.4);
  place(out, tick(random, 1650), 0.1, 1.25, 0.4);
  place(out, clunk(random, 610, { tau: 0.007, bright: 0.3 }), 0.188, 0.7);
  place(out, pipe(random, 0.13, 830.61), 0.2);
  place(out, pipe(random, 0.27, 659.26), 0.41, 0.95);
  return outdoors(out, random, { gain: 0.16, near: 0.03, slaps: 4, bright: 2600, wash: 0.3, seconds: 0.5 });
}

/** The gold shield: a knight's visor scrapes down and shuts. */
function shield(random) {
  const out = pair(1.0), shut = 0.07;
  const scrape = blank(shut);
  for (let at = 0; at < shut - 0.004; at += random.between(0.0016, 0.0034)) {
    add(scrape, ring(0.012, [[random.octaves(1900, 6800), 0.0018, 1, random() * 6], [random.octaves(3000, 9000), 0.001, 0.7]]), at, 0.35 + 0.65 * at / shut);
  }
  place(out, scrape, 0, 0.45, 0.1);
  place(out, crack(random, { low: 1200, high: 9000, tau: 0.0018, click: 0.3 }), shut, 0.9);
  place(out, gold(random, 0.85, 329.63, { long: 0.2 }), shut, 0.52, -0.35);
  place(out, gold(random, 0.85, 331.4, { long: 0.18 }), shut + 0.0007, 0.52, 0.35);
  place(out, thump(0.12, { floor: 165, drop: 120, sag: 20, hold: 0.004, tau: 0.018, push: 1.4 }), shut, 0.55);
  return out.map(side => drive(side, 1.5, 0.15));
}

// --- Ammo ---

/** One round pushed into a magazine. */
function shell(random, i) {
  const out = blank(0.16);
  add(out, clunk(random, 1480 * (1 + i * 0.03), { tau: 0.004, bright: 0.5 }), 0, 0.55);
  add(out, clunk(random, 690 * (1 + i * 0.03), { tau: 0.011, bright: 0.7 }), 0.027, 1);
  add(out, ring(0.1, [[3150 * random.between(0.97, 1.03), 0.022, 0.3], [5230, 0.014, 0.2, 1]]), 0.027, 1);
  return [out];
}

/** The magazine is full: a shotgun's pump goes back, and home. */
function pump(random) {
  const back = 0.05, home = 0.145, slide = 0.08, out = pair(0.5);
  // Loose metal parts: one blow is several, a few milliseconds apart.
  const clack = (low, high, tau, hits, gain) => {
    const sound = blank(0.2), metal = lump(random, { low, high, count: 34, tau, slope: 0.42 });
    for (let i = 0, at = 0; i < hits; i++, at += random.between(0.0025, 0.007)) {
      add(sound, metal, at, 0.16 * 0.72 ** i * random.between(0.8, 1.1));
      add(sound, make(0.012, t => random.noise() * fall(t, 0.0022)), at, 0.75 * 0.72 ** i);
    }
    return scale(sound, gain);
  };
  const drag = (long, from, to) => {
    const rough = shake(random, 260), dirt = make(long, t => random.noise() * (0.55 + 0.6 * Math.abs(rough())) * rise(t, 0.008) * rise(long - t, 0.006));
    const hz = t => mix(from, to, t / long);
    return sum(filter(dirt, "band", hz, 0.8), scale(filter(dirt, "band", t => hz(t) * 2.6, 1.1), 0.7));
  };
  place(out, clack(900, 8000, 0.004, 2, 0.4), 0, 1, -0.1);
  place(out, drag(back, 1300, 2300), 0.004, 0.8, -0.15);
  place(out, clack(620, 8500, 0.009, 4, 1), back, 1, -0.2);
  place(out, drag(slide, 2200, 1200), home - slide, 0.75, 0.1);
  place(out, clack(420, 8500, 0.013, 4, 1.25), home, 1, 0.15);
  place(out, thump(0.08, { floor: 150, drop: 90, sag: 20, hold: 0.002, tau: 0.012, push: 1.3 }), home, 0.6);
  return outdoors(out.map(side => drive(side, 2.2)), random, { gain: 0.08, near: 0.03, slaps: 3, bright: 3600, seconds: 0.2 });
}

// --- The gong the prizes wait in ---

/** A Beijing opera gong, struck with the edge of a slat. A small one slides up as it rings and a big one slides down. */
function gong(random, hz, { slide, settle, long, tau, splash }) {
  const out = blank(long + 0.1), modes = [[hz, tau, 1], [hz * 1.004, tau * 0.8, 0.5]];
  for (const [i, ratio] of [1.53, 2.02, 2.47, 2.71, 3.16, 3.58, 4.21, 4.9, 5.7].entries()) {
    modes.push([hz * ratio * random.between(0.99, 1.01), tau / (1 + 0.5 * (ratio - 1)), random.between(0.5, 0.8) * 0.88 ** i, random() * TAU]);
  }
  add(out, ring(long, modes));
  // The blow spreads up into a splash of high notes a moment after it lands.
  const high = [];
  for (let k = 0; k < 60; k++) high.push([random.octaves(2300, 8200), tau * random.between(0.12, 0.4), random.between(0.03, 0.12), random() * TAU]);
  add(out, shape(ring(long, high), t => rise(t, 0.012)), 0, splash);
  const slid = tape(drive(out, 1.4), t => 1 + slide * fall(t, settle), long);
  add(slid, make(0.006, t => random.noise() * fall(t, 0.0011)), 0, 0.8);
  return [shape(slid, t => rise(long - t, long * 0.4))];
}

/** The roll that brings a fighter on stage: a hand on the gong, quicker and louder until the prize is ready. */
function swell(random) {
  const long = 1.2, out = blank(long + 0.1), hz = 493.88;
  for (let at = 0.02, gap = 0.17; at < long - 0.03; at += gap, gap = Math.max(0.036, gap * 0.87)) {
    const tap = ring(0.09, [[hz, 0.022, 1], [hz * 1.53, 0.016, 0.8, 1], [hz * 2.47, 0.011, 0.8, 2], [hz * 3.58, 0.008, 0.7, 3], [hz * 5.7, 0.005, 0.6, 4]]);
    add(tap, make(0.004, t => random.noise() * fall(t, 0.0008)), 0, 0.7);
    add(out, tap, at, mix(0.16, 1, (at / long) ** 1.7) * random.between(0.85, 1.1));
  }
  return [out.slice(0, samples(long))];
}

// `dull` clips have nothing much above 10 kHz, so half the sample rate, and half the download, will do.
const clip = (name, make, extra) => ({ name: `${name}_1`, make, ...extra });
const dull = true;

export default [
  clip("suit_spin", spin),
  clip("suit_hype", hype, { dull }),
  clip("suit_comet", comet),
  clip("suit_skip", skip),
  clip("suit_buzz", buzz, { dull }),
  clip("suit_cash", cash),
  clip("suit_orbit", orbit, { dull }),
  clip("suit_lag", lag, { dull }),
  clip("shield", shield, { dull }),
  ...[0, 1, 2].map(i => ({ name: `ammo_shell_${i + 1}`, make: random => shell(random, i) })),
  clip("ammo_full", pump),
  clip("gong_suit", random => gong(random, 987.77, { slide: -0.115, settle: 0.085, long: 1, tau: 0.3, splash: 1 })),
  clip("gong_world", random => gong(random, 493.88, { slide: 0.19, settle: 0.17, long: 1.5, tau: 0.42, splash: 1.5 })),
  clip("swell", swell, { dull }),
];
