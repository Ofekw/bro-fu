// Return to Sender: dash at a shot and it goes back to whoever fired it, and from there on it's a game of tennis.
// A racket, grunts that get worse the longer it lasts, and a crowd that has seen it all until somebody misses.
import { Filter, RATE, TAU, add, blank, clamp, drive, fall, filter, make, mix, ring, rise, scale } from "../dsp.mjs";
import { crack, slap, takes } from "../parts.mjs";
import { along, throat } from "../voices.mjs";

const SWING = 0.12; // How long the racket takes to come round: SWING in game/sound.gd.

/** A ball on strings: felt, a frame that gives, and a bed of strings that goes on singing. */
function strings(random, hz, { long, felt, ping }) {
  const out = blank(0.34);
  add(out, slap(random, { low: 700, high: 4200, tau: 0.0045 }), 0, 0.8 * felt);
  return add(out, ring(0.3, [
    [hz, long, ping, 0.3], [hz * 1.006, long * 1.3, 0.5 * ping, 1], [hz * 1.59, long * 0.6, 0.6 * ping, 1], [hz * 2.14, long * 0.45, 0.45 * ping, 2],
    [hz * 2.92, long * 0.3, 0.3 * ping, 3], [hz * 0.71, 0.014, 1.5], [hz * 0.29, 0.02, 0.7],
  ]), 0, 0.6);
}

/** Got it. It sinks into the strings and stays there, spinning. */
function caught(random) {
  const out = strings(random, 470, { long: 0.012, felt: 0.7, ping: 0.8 }), felt = new Filter();
  return add(out, make(0.17, t => felt.step(random.noise(), 1500 + 2600 * t / 0.17, 2.4).band * (0.55 + 0.45 * Math.sin(TAU * (38 + 90 * t) * t)) * rise(t, 0.01) * rise(0.17 - t, 0.05)), 0.004, 0.5);
}

/** And back it goes. The racket comes round first. */
function hit(random, i) {
  const out = blank(SWING + 0.34), air = new Filter();
  add(out, make(SWING + 0.03, t => air.step(random.noise(), 420 * 5.2 ** clamp(t / SWING, 0, 1), 1.4).band * (t < SWING ? (t / SWING) ** 1.8 : fall(t - SWING, 0.01))), 0, 0.3);
  add(out, strings(random, 980 + 40 * i, { long: 0.012, felt: 0.4, ping: 1.6 }), SWING);
  return add(out, crack(random, { low: 1400, high: 6500, tau: 0.002, click: 0.4 }), SWING, 0.3);
}

/** What comes out of somebody who puts their whole back into it, a syllable at a time. */
function grunt(random, i, syllables) {
  const out = blank(0.55);
  let at = 0;
  for (const { hz, long, bend, mouth, rough = 0, push, air = 0.35, bright } of syllables) {
    const line = k => along(mouth.map(row => [row[0] * long, row[k]])), pitch = along(bend.map(([when, up]) => [when * long, up * hz * (1 + 0.06 * i)]));
    const said = throat(random, long, pitch, [[line(1), 4, 1.1], [line(2), 6, bright[0]], [line(3), 6, bright[1]], [3700, 7, bright[2]]], {
      gain: t => rise(t, 0.012) * mix(1, 0.7, t / long) * rise(long - t, 0.45 * long), rough: t => rough * rise(t, 0.05), width: 0.055, jitter: 0.012, breath: 0.4,
    });
    // The h in front of it.
    const h = new Filter();
    if (air) add(out, make(0.06, t => h.step(random.noise(), 1500, 0.8).band * rise(t, 0.006) * rise(0.06 - t, 0.035)), at, air);
    add(out, drive(said, push, 0.2), at + 0.03);
    at += long - 0.01;
  }
  return out;
}

// "Hup." "Hai-yah!" And by the fifth, a scream. The rows are [when, first resonance, second, third].
const YAH = [[0, 330, 2150, 2900], [0.22, 760, 1450, 2550], [0.7, 780, 1250, 2500], [1, 620, 1150, 2400]];
const EFFORTS = {
  low: [{ hz: 150, long: 0.17, bend: [[0, 1.05], [0.25, 1.2], [1, 0.72]], mouth: [[0, 620, 1200, 2450], [0.6, 600, 1100, 2400], [1, 380, 900, 2300]], push: 2, bright: [0.9, 0.55, 0.3] }],
  mid: [
    { hz: 190, long: 0.11, bend: [[0, 1], [1, 1.1]], mouth: [[0, 740, 1300, 2500], [1, 380, 2050, 2800]], push: 2.4, air: 0.6, bright: [1.1, 0.8, 0.5] },
    { hz: 250, long: 0.23, bend: [[0, 1], [0.3, 1.32], [1, 0.7]], mouth: YAH, push: 3, air: 0, bright: [1.3, 1, 0.6] },
  ],
  top: [{
    hz: 380, long: 0.45, bend: [[0, 0.95], [0.25, 1.42], [0.6, 1.36], [1, 0.62]], rough: 0.1, push: 4, bright: [1.2, 1, 0.6],
    mouth: [[0, 550, 2255, 3190], [0.14, 1045, 1870, 3080], [0.7, 1045, 1760, 3025], [1, 770, 1430, 2750]],
  }],
};

/** A shot gets in its way, and is a fly. */
function swat(random, i) {
  const out = blank(0.24);
  add(out, slap(random, { low: 900, high: 6000, tau: 0.014 }), 0);
  add(out, crack(random, { low: 1200, high: 7500, tau: 0.003, click: 0.8 }), 0.001, 0.9);
  add(out, ring(0.12, [[820 + 50 * i, 0.012, 1], [1390 + 70 * i, 0.008, 0.7, 1]]), 0, 0.5);
  // Its last word.
  return add(out, throat(random, 0.13, t => 255 * 0.42 ** (t / 0.13), [[900, 1.2, 1], [2700, 2, 1.4], [4300, 3, 0.8]], {
    gain: t => rise(t, 0.004) * rise(0.13 - t, 0.07), width: 0.05, jitter: 0.05, breath: 0.4,
  }), 0.05, 0.35);
}

/** Everyone in the stand, saying the same thing in their own time: `say(random, k)` is what the k-th of them says. */
function stand(random, seconds, people, say) {
  const out = blank(seconds);
  for (let k = 0; k < people; k++) {
    const small = k % 3 === 2, late = random.between(0, 0.045);
    const { long, pitch, mouth, gain, ...voice } = say(small ? random.between(260, 330) : random.between(120, 205), small ? 1.14 : random.between(0.94, 1.05), late);
    add(out, throat(random, long, pitch, mouth, { gain, width: 0.05, jitter: 0.012, breath: 0.5, ...voice }), late, random.between(0.7, 1));
  }
  return out;
}

/** Hands, `often` a second while `keen(t)` is 1. */
function applause(random, seconds, often, keen = () => 1) {
  const out = blank(seconds);
  for (let t = 0; t < seconds - 0.06; t += random.between(0.6, 1.4) / often) {
    if (random() < keen(t)) add(out, filter(slap(random, { low: 700, high: 4200, tau: 0.006 }), "band", random.between(900, 1900), 1.2), t, random.between(0.9, 1.8));
  }
  return out;
}

/** The ball is still going. The stand holds its breath a little higher every time. */
function gasp(random) {
  return drive(scale(stand(random, 0.4, 9, (hz, size, late) => {
    const long = 0.34 - late, top = random.between(1.25, 1.45);
    return {
      long, pitch: along([[0, 0.92 * hz], [0.13, top * hz], [long, 1.04 * top * hz]]),
      mouth: [[along([[0, 330 * size], [0.13, 420 * size], [long, 360 * size]]), 5, 1.2], [along([[0, 820 * size], [0.13, 960 * size], [long, 800 * size]]), 6, 1], [2400 * size, 6, 0.4]],
      gain: t => rise(t, 0.09) ** 1.5 * rise(long - t, 0.12), breath: 0.8,
    };
  }), 0.4), 1.6, 0.1);
}

/** Their own shot. The whole stand goes "ohhh!" and claps. */
function crowd(random) {
  const out = stand(random, 0.9, 9, (hz, size, late) => {
    const long = 0.66 - late, peak = random.between(0.16, 0.24), top = random.between(1.3, 1.53), open = row => along([[0, row[0] * size], [peak, row[1] * size], [long, row[2] * size]]);
    return {
      long, pitch: along([[0, hz], [peak, top * hz], [0.5 * long, 0.94 * top * hz], [long, 0.72 * hz]]),
      mouth: [[open([480, 610, 430]), 5, 1.1], [open([860, 980, 800]), 6, 1], [2500 * size, 6, 0.35]], gain: t => rise(t, 0.05) * rise(long - t, 0.32),
    };
  });
  const claps = blank(0.9);
  for (let k = 0; k < 16; k++) {
    add(claps, filter(slap(random, { low: 700, high: 4200, tau: 0.006 }), "band", random.between(900, 1900), 1.2), 0.08 + 0.74 * (k / 16) + random.between(-0.02, 0.02), random.between(0.9, 1.8));
  }
  return add(drive(scale(out, 0.35), 1.6, 0.1), claps);
}

/** The point of the match. They're on their feet, and somebody up there can whistle with two fingers. */
function roar(random) {
  const long = 1.5, out = stand(random, long, 14, (hz, size, late) => {
    const mine = random.between(1.05, 1.3) - late, top = random.between(1.6, 2.1), open = row => along([[0, row[0] * size], [0.12, row[1] * size], [mine, row[2] * size]]);
    return {
      long: mine, pitch: along([[0, 1.1 * hz], [0.14, top * hz], [0.6 * mine, 0.97 * top * hz], [mine, 0.8 * hz]]),
      mouth: [[open([420, 830, 640]), 5, 1.2], [open([1500, 1380, 1100]), 6, 1.1], [open([2500, 2650, 2400]), 6, 0.7]],
      gain: t => rise(t, 0.05) * rise(mine - t, 0.55), rough: () => 0.16, breath: 0.7,
    };
  });
  const whistle = (seconds, line) => {
    let turned = 0;
    const air = new Filter();
    return make(seconds, t => {
      turned += line(t) / RATE;
      return (Math.sin(TAU * turned) + 0.5 * air.step(random.noise(), line(t), 6).band) * rise(t, 0.02) * rise(seconds - t, 0.05);
    });
  };
  add(out, whistle(0.2, along([[0, 1500], [0.2, 2850]])), 0.3, 0.9);
  add(out, whistle(0.36, along([[0, 1650], [0.12, 2950], [0.36, 1350]])), 0.55, 0.9);
  return add(drive(scale(out, 0.3), 1.8, 0.1), scale(applause(random, long, 75, t => rise(t, 0.2) * rise(long - t, 0.7)), 1.5));
}

export default [
  ...takes("rally", 2, caught, { dull: true }), ...takes("rally_hit", 2, hit),
  ...Object.entries(EFFORTS).flatMap(([name, said]) => takes(`grunt_${name}`, 2, (random, i) => grunt(random, i, said), { dull: true })),
  ...takes("swat", 2, swat), ...takes("gasp", 2, gasp, { dull: true }),
  { name: "how_rally_1", make: random => [crowd(random)], dull: true }, { name: "how_match_1", make: random => [roar(random)], dull: true },
];
