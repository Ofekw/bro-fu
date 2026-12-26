// Dynamite. The rock it's stuck to is about to sneeze, and then the whole canyon hears it. Whoever it blows away yodels
// until they land. In a canyon you would, too.
import { Filter, RATE, TAU, add, blank, drive, fall, filter, make, mix, pair, place, rise, scale, sum } from "../dsp.mjs";
import { crack, lump, takes, thump } from "../parts.mjs";
import { along, howl, shake, throat } from "../voices.mjs";

// How long a cord burns, and how often it beats on the way: Blast in game/blast.gd and the ring that's drawn round it.
const FUSE = 0.76, BEATS = 5;
const low = k => FUSE * Math.sqrt(k / BEATS), high = k => FUSE * Math.sqrt((k + 0.5) / BEATS);

/** The cord spits, and the rock it's stuck to is about to sneeze: sniff, aah, sniff, ah, ah, ah, ah... */
function fuse(random, i) {
  const out = blank(FUSE), spit = new Filter(), flare = new Filter(), wobble = shake(random, 45);
  add(out, make(0.09, t => flare.step(random.noise(), mix(2400, 6200, t / 0.09), 0.9).band * (0.55 + 0.45 * Math.sin(TAU * 130 * t)) * rise(t, 0.002) * rise(0.09 - t, 0.05)), 0, 1.1);
  add(out, make(FUSE, t => spit.step(random.noise(), mix(5200, 7400, t / FUSE), 0.8).band * mix(0.3, 0.5, t / FUSE) * (0.6 + 0.7 * Math.abs(wobble())) * rise(t, 0.03) * rise(FUSE - t, 0.004)), 0, 0.7);
  for (let k = 0; k < BEATS; k++) {
    // Drawn in, so it swells and stops short, and every breath starts higher than the last one ended.
    const from = low(k) + 0.004, long = low(k + 1) - from - 0.004, top = high(k) - from, up = 1.13 ** k * (1 + 0.03 * i);
    const swell = t => (t < top ? (t / top) ** 1.6 : fall(t - top, 0.02)) * rise(long - t, 0.006), open = t => mix(0.8, 1.15, Math.min(1, t / top)) * up;
    const lips = [1, 2, 3].map(() => new Filter());
    add(out, make(long, t => {
      const x = random.noise();
      return (lips[0].step(x, 820 * open(t), 5).band + 0.95 * lips[1].step(x, 1560 * open(t), 6).band + 0.7 * lips[2].step(x, 2900 * open(t), 6).band) * swell(t);
    }), from, 2.6);
    add(out, throat(random, long, t => 310 * open(t) ** 1.5, [[820 * up, 5, 1], [1560 * up, 6, 0.9], [2900 * up, 6, 0.5]], { gain: swell, width: 0.3, jitter: 0.05, breath: 0.8 }), from, mix(0.9, 1.7, k / 4));
    // It comes in through the nose, and there's less and less room for that.
    const nose = new Filter(), sniff = 0.045;
    add(out, make(sniff, t => nose.step(random.noise(), 2000 * 2 ** (t / sniff) * 1.03 ** k, 2.5).band * rise(t, 0.0015) * rise(sniff - t, 0.4 * sniff)), from, mix(2, 0.8, k / 4));
  }
  return out;
}

/** TCH-CHOO! The ground jumps, everything that was in the way comes out, and the far walls catch it too. */
function blast(random, i) {
  const both = pair(1.5), roll = new Filter(), belly = new Filter(), hole = new Filter(), spray = new Filter(), rocks = new Filter(), churn = shake(random, 24), tumble = shake(random, 17), long = 0.8;
  const drop = t => fall(t, 0.08);
  const boom = drive(make(long, t => {
    const x = random.noise();
    return (roll.step(x, 260 + 5200 * fall(t, 0.035) + 3200 * fall(t, 0.2), 0.7).low + 0.8 * belly.step(x, 170, 0.8).band) * (0.8 + 0.55 * churn()) * rise(t, 0.0015) * (t < 0.07 ? 1 : fall(t - 0.07, 0.24)) * rise(long - t, 0.1);
  }), 3.2, 0.35);
  // The bang leaves a hole where the nose is, or nobody would hear that it's a sneeze.
  const bang = sum(
    boom.map((x, n) => { const t = n / RATE; return x - 1.3 * (1 - 0.6 * rise(t - 0.12, 0.15)) * hole.step(x, 860 + 1200 * drop(t), 1.1).band; }),
    // It has a mouth, and a chest as big as the hill.
    scale(throat(random, 0.7, t => 150 * (1 - 0.55 * rise(t, 0.5)), [[430, 3, 1], [860, 4, 0.8], [2400, 5, 0.25]], { gain: t => rise(t - 0.02, 0.03) * fall(Math.max(0, t - 0.1), 0.26) * rise(0.7 - t, 0.1), rough: () => 0.4, width: 0.16, jitter: 0.09, breath: 0.6 }), 3.3),
  );
  place(both, crack(random, { low: 700, high: 9500, tau: 0.007, click: 1 }), 0, 1.25);
  place(both, thump(0.4, { floor: 41 + 2 * i, drop: 250, sag: 52, hold: 0.045, tau: 0.085, push: 3.4, lean: 0.5 }), 0, 0.75);
  place(both, make(0.16, t => spray.step(random.noise(), mix(4600, 2300, t / 0.16), 0.7).band * rise(t, 0.004) * (t < 0.045 ? 1 : fall(t - 0.045, 0.022))), 0.004, 1.5);
  place(both, bang, 0, 0.8);
  // A nose as long as a tunnel, and what comes down it falls from 2400 Hz to 740.
  const nose = t => 740 + 1660 * drop(t);
  place(both, drive(throat(random, 0.6, t => 440 * (0.5 + 0.5 * fall(t, 0.16)) * (1 + 0.04 * i), [[t => 0.42 * nose(t), 4, 0.7], [nose, 6, 2.2], [t => 1.95 * nose(t), 8, 0.7]], {
    gain: t => rise(t, 0.006) * (t < 0.07 ? 1 : fall(t - 0.07, 0.22)) * rise(0.6 - t, 0.12), rough: () => 0.1, jitter: 0.03, breath: 0.6,
  }), 2.2, 0.2), 0.004, 6);
  // Whatever it threw out rolls down the slope, while the walls pass it on.
  place(both, make(0.75, t => rocks.step(random.noise(), mix(1500, 700, rise(t, 0.6)), 0.9).band * Math.max(0, 0.45 + 0.9 * tumble()) * rise(t - 0.06, 0.08) * fall(Math.max(0, t - 0.16), 0.24) * rise(0.75 - t, 0.1)), 0, 1.6);
  for (const [k, at] of [0.25, 0.5, 0.75].entries()) {
    place(both, filter(filter(bang.slice(0, Math.round(0.4 * RATE)), "low", 3300 * 0.6 ** k, 0.7), "high", 150), at + 0.012 * i, 0.82 * 0.6 ** k, [-0.75, 0.8, -0.5][k]);
  }
  // Clods come down when it's nearly over.
  for (let k = 0; k < 5; k++) place(both, lump(random, { low: 220, high: 1900, count: 7, tau: 0.02 }), 0.56 + 0.12 * k + 0.05 * random(), 0.4 * 0.86 ** k, random.noise() * 0.8);
  return both;
}

// Every note is an E, an A or a C sharp. They're at home in all three songs, so whoever flies together sings in harmony.
const CHORD = [-5, 0, 4, 7, 12, 16, 19, 24, 28].map(n => 220 * 2 ** (n / 12));
// What a mouth goes from and to on each word, as three resonances. EE and OO are for the head, the rest for the chest.
const SAYS = {
  yo: [[290, 2150, 2800], [540, 980, 2550]], lo: [[380, 1150, 2550], [600, 1050, 2550]], ho: [[600, 1100, 2550], [560, 1000, 2550]], lay: [[420, 1250, 2550], [540, 1800, 2600]],
  EE: [[330, 2150, 2900], [330, 2350, 3050]], OO: [[380, 1000, 2500], [350, 850, 2450]],
};
// A word, its step of the chord and how many beats it lasts.
const TUNES = [
  [["yo", 2, 1.6], ["OO", 4, 1.4], ["lo", 1, 1.1], ["EE", 4, 1.8], ["lay", 3, 1], ["OO", 5, 2]],
  [["yo", 3, 1.7], ["EE", 5, 1], ["ho", 3, 1], ["OO", 5, 1], ["ho", 3, 1], ["OO", 4, 2]],
];
// Two singers a side, each with a voice of their own. The numbers look odd because they were found, not chosen: out of
// hundreds, these are the ones that a listening model called yodeling.
const SINGERS = {
  coyote: [
    { tune: 0, up: 0, size: 1.03, beat: 0.15, from: 0.675, reach: 0.074, snap: 0.0218, over: 0.071, deep: 0.0084, sway: 5.27, dip: 0.32, q: 4.13, b2: 1.39, b3: 0.337, width: 0.063, thin: 0.21, breath: 0.166, jitter: 0.0024, push: 1.69, loud: 0.9, pure: 0.17, open: 0.46 },
    { tune: 1, up: 0, size: 1.16, beat: 0.146, from: 0.525, reach: 0.082, snap: 0.021, over: 0.032, deep: 0.04, sway: 4.87, dip: 0.57, q: 3.64, b2: 0.446, b3: 0.239, width: 0.048, thin: 0.133, breath: 0.123, jitter: 0.0027, push: 3.18, loud: 1.57, pure: 0.66, open: 0.46 },
  ],
  rooster: [
    { tune: 1, up: 1, size: 1.34, beat: 0.0905, from: 0.82, reach: 0.067, snap: 0.027, over: 0.012, deep: 0.0375, sway: 6.3, dip: 0.47, q: 8.03, b2: 1.47, b3: 0.507, width: 0.0775, thin: 0.213, breath: 0.089, jitter: 0.0021, push: 3.41, loud: 1.17, pure: 1, open: 0.26 },
    { tune: 0, up: 2, size: 1.37, beat: 0.0905, from: 0.82, reach: 0.073, snap: 0.0255, over: 0.016, deep: 0.04, sway: 6.23, dip: 0.52, q: 7.32, b2: 1.35, b3: 0.533, width: 0.086, thin: 0.225, breath: 0.1, jitter: 0.0021, push: 3.41, loud: 1.09, pure: 0.98, open: 0.33 },
  ],
};

/** The voice leaps from the chest to the head and back, and breaks every time. The bang drowns out what comes before
 * `late`, so nobody sings yet. */
function yodel(random, who, late) {
  const long = late + 1.3, out = blank(long), notes = [];
  for (const [word, step, beats] of TUNES[who.tune]) {
    const at = notes.at(-1)?.end ?? late;
    notes.push({ at, end: at + beats * who.beat, hz: CHORD[step + who.up], head: word < "a", says: SAYS[word] });
  }
  notes.at(-1).end = long;
  const pitch = t => {
    const k = Math.max(0, notes.findLastIndex(n => t >= n.at)), { at, hz, head } = notes[k], from = k ? notes[k - 1].hz : who.from * hz;
    const past = k && head ? 1 + who.over * fall(Math.max(0, t - at - who.snap), 0.03) : 1;
    return from * (hz / from) ** rise(t - at, k ? who.snap : who.reach) * past * (1 + who.deep * rise(t - at - 0.1, 0.12) * Math.sin(TAU * who.sway * (t - late)));
  };
  const broken = t => 1 - who.dip * Math.max(...notes.slice(1).map(n => fall(Math.abs(t - n.at), 0.008)));
  for (const head of [false, true]) {
    const mine = notes.filter(n => n.head === head), { q } = who;
    const gain = t => broken(t) * Math.max(...mine.map(n => rise(t - n.at + 0.004, 0.012) * rise(n.end - t, n.end === long ? 0.2 : 0.014)));
    // Nobody sings a note with a mouth too small for it.
    const mouth = [0, 1, 2].map(i => along(mine.flatMap(n => [0, 0.4, 1].map(way => [mix(n.at, n.end, way), who.size * Math.max(i || !head ? 0 : n.hz / who.size, n.says[way ? 1 : 0][i])]))));
    if (head) {
      const voice = throat(random, long, pitch, [[mouth[0], 0.6 * q, 1.4], [mouth[1], 1.2 * q, who.b2], [mouth[2], 1.4 * q, who.b3]], { gain, width: who.thin, breath: 1.5 * who.breath, jitter: 0.7 * who.jitter });
      add(out, drive(voice, 1.4), 0, 1.6 * who.loud * (1 - who.pure));
      add(out, howl(random, long, pitch, { gain, open: () => who.open, waver: 0.004, breath: 0.12 }), 0, 0.75 * who.loud * who.pure);
    } else {
      const voice = throat(random, long, pitch, [[mouth[0], q, 1.1], [mouth[1], 1.4 * q, who.b2], [mouth[2], 1.6 * q, who.b3], [3500 * who.size, 9, 0.7 * who.b3]], { gain, width: who.width, breath: who.breath, jitter: who.jitter });
      add(out, drive(voice, who.push, 0.15));
    }
  }
  return out;
}

export default [
  ...takes("fuse", 2, fuse, { dull: true }),
  ...[0, 1].map(i => ({ name: `blast_${i + 1}`, make: random => blast(random, i), dull: true })),
  // Two of one side in the same bang get a take each, so the second one comes in later.
  ...Object.entries(SINGERS).flatMap(([side, who]) => takes(`fling_${side}`, 2, (random, i) => yodel(random, who[i], [0.1, 0.16][i]), { dull: true })),
];
