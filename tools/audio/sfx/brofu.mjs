// The Bro-Fu: the move the game is named after, and it says so. "Bro?" one of them asks. "Brooooo-" they both go,
// higher and higher, and then "-FU!" Moon's pair are big and Sun's are small, so nobody has to look who's calling.
import {
  Filter, TAU, add, blank, blend, drive, fall, filter, loudness, make, mix, pair, place, ring, rise, scale, seeded, shape, swing, turning,
} from "../dsp.mjs";
import { clunk, crack, lump, outdoors, slap, snaps, thump } from "../parts.mjs";
import { along, crackle, throat } from "../voices.mjs";
import { amp, guitar } from "../music/band.mjs";

const HUM = 0.5; // How long they hold it before it goes off.
const TOP = 370; // Where their voices end up: an F sharp, which wants to fall into the beam's chord.
const BURN = 0.2; // How long the two halves of the beam take to meet.
const BREATH = 0.032; // How long before that everything goes quiet.
const OPENS = 0.133; // How long after that its fists open.

// Mouths that say "bro" and one that says "fu". A search found the numbers: it tried a few thousand mouths until a
// speech recogniser read the right word. `r`, `o` and `shut` are the resonances of the r, of the o and of lips
// that close again, in hertz; `q` is how narrow they are and `bright` how loud the upper ones are.
const ASKING = {
  coyote: {
    hz: 105, up: 1.74, long: 0.39, pop: 0.15, push: 2.9, lips: 0.053, hum: 0.12, curl: 0.035, glide: 0.044,
    r: [406, 1240, 1460, 0.72], o: [521, 988, 2400], shut: [317, 951], q: [8.2, 9.3, 7.2], bright: [0.96, 0.4, 0.25], width: 0.09, breath: 0.63, jitter: 0.005,
  },
  rooster: {
    hz: 158, up: 1.74, long: 0.39, pop: 0.15, push: 2.9, lips: 0.053, hum: 0.12, curl: 0.035, glide: 0.044,
    r: [455, 1389, 1635, 0.72], o: [584, 1107, 2688], shut: [355, 1065], q: [8.2, 9.3, 7.2], bright: [0.96, 0.4, 0.25], width: 0.09, breath: 0.63, jitter: 0.005,
  },
};
const ANSWERING = {
  coyote: {
    hz: 111, curve: 1.1, howl: 0.2, other: 0.819, joins: 0.269, pop: 0.134, push: 1.2, lips: 0.0193, hum: 0.0661, curl: 0.0611, glide: 0.068,
    r: [480, 1040, 1520, 0.9], o: [522, 965, 2500], shut: [436, 743], q: [6.73, 13, 7.69], bright: [0.692, 0.397, 0.609], width: 0.0415, breath: 0.619, jitter: 0.00668,
  },
  rooster: {
    hz: 167, curve: 1.4, howl: 0.4, other: 0.678, joins: 0.268, pop: 0.33, push: 1.69, lips: 0.0626, hum: 0.275, curl: 0.0306, glide: 0.0821,
    r: [445, 1240, 1320, 0.783], o: [523, 1030, 2490], shut: [319, 635], q: [3.41, 12.5, 10.6], bright: [1.45, 0.962, 0.278], width: 0.0468, breath: 0.0802, jitter: 0.02,
  },
};
const SHOUTING = {
  hz: 157, up: 1.43, down: 0.614, long: 0.413, second: 0.25, apart: 0.705, push: 1.87, open: 0.0166,
  oo: [402, 769, 2480], from: 1440, q: [3.61, 6.6, 10.7], bright: [1.01, 1.25, 0.685], width: 0.0836, breath: 0.116, jitter: 0.00518,
};

/** Moves a mouth through rows of [seconds, first resonance, second, third, how loud] at the pitch `hz`. */
export function say(random, { q, bright, width, breath, jitter, push, rough }, long, hz, gain, rows) {
  const line = k => along(rows.map(row => [row[0], row[k]])), level = line(4);
  const mouth = [[line(1), q[0], 1.1], [line(2), q[1], bright[0]], [line(3), q[2], bright[1]], [3450, 10, bright[2]], [4300, 8, 0.6 * bright[2]]];
  return drive(throat(random, long, hz, mouth, { gain: t => level(t) * gain(t), width, breath, jitter, rough }), push, 0.18);
}

/** "Bro": lips shut, lips open, a tongue curled back for the r, and an oh that closes on its way out. */
export function bro(random, who, long, hz, gain) {
  const { lips, hum, curl, glide, pop, r, o, shut } = who, open = lips + 0.014, back = open + curl, oh = back + glide;
  const said = say(random, who, long, hz, gain, [
    [0, 230, 650, 1900, 0], [0.006, 230, 650, 1890, hum], [lips, 240, 680, 1800, hum], [open, 0.9 * r[0], 0.88 * r[1], 1.02 * r[2], r[3]], [back, ...r],
    [oh, ...o, 1], [mix(oh, long, 0.35), o[0], 0.97 * o[1], 0.993 * o[2], 1], [long, ...shut, 0.98 * o[2], 1],
  ]);
  const burst = add(make(0.03, t => Math.sin(TAU * (190 - 1500 * t) * t) * fall(t, 0.006) * rise(t, 0.001)), filter(make(0.012, t => random.noise() * fall(t, 0.002)), "band", 850, 0.9), 0, 1.2);
  return add(said, burst, lips - 0.002, pop);
}

/** "Bro?" */
function offer(random, who) {
  const { hz, up, long } = who, pitch = along([[0, 0.92], [0.4 * long, 1], [0.65 * long, mix(1, up, 0.35)], [long, up]]);
  return bro(random, who, long, t => hz * pitch(t), t => rise(long - t, 0.07));
}

/** One cricket, far too pleased with itself. */
const cricket = random => make(0.17, t => {
  const beat = (t * 31) % 1;
  return Math.sin(TAU * (4650 + 1.2 * random.noise()) * t) * Math.sin(Math.PI * Math.min(1, beat / 0.62)) ** 2 * rise(t, 0.03) * rise(0.17 - t, 0.02);
});

/** "Bro." Nobody came. Somewhere, a cricket. */
function snub(random, who) {
  const long = 0.72, out = blank(1.42), sway = t => 1 + 0.03 * Math.sin(TAU * 5.4 * t) * rise(t - 0.28, 0.2);
  const down = along([[0, 1.4], [0.14, 1.66], [0.3, 1.5], [0.52, 1.08], [long, 0.76]]);
  add(out, bro(random, who, long, t => who.hz * down(t) * sway(t), t => mix(1, 0.6, t / long) * rise(long - t, 0.28)));
  add(out, cricket(random), 0.86, 0.3);
  return add(out, cricket(random), 1.2, 0.22);
}

/** "Brooooo-" One of them says it, the other joins in a fifth up, and all the while it only goes one way. */
function answer(random, who) {
  const { hz, curve, howl, other, joins } = who, both = pair(HUM + 0.012), shut = 0.343;
  const up = t => (TOP / hz) ** (Math.max(0, (t - 0.02) / (HUM - 0.02)) ** curve);
  const level = t => mix(0.9, 1, (t / HUM) ** 1.6) * (1 - 0.85 * rise(t - shut, 0.05)) * rise(HUM - t, 0.012);
  const pitch = (fifth, k) => t => hz * fifth * up(t) * (1 + 0.01 * rise(t - 0.2, 0.1) * Math.sin(TAU * 11 * t + k));
  place(both, bro(random, who, HUM, pitch(1, 0), level), 0, 0.9, -0.2);
  place(both, bro(random, { ...who, pop: 0 }, HUM, pitch(1.5, 1), t => level(t) * rise(t - joins, 0.16)), 0.012, 0.75 * other, 0.4);
  // The air between them starts to burn, but not so soon that it hides the word.
  const spark = new Filter(), beat = turning();
  place(both, make(HUM, t => {
    const s = t / HUM;
    return spark.step(random.noise(), 5340 * (0.7 + 0.3 * s), 2.2).band * s ** 3.47 * (0.6 + 0.4 * Math.sin(beat(mix(14, 46, s)))) * rise(HUM - t, 0.01);
  }), 0, 0.342);
  // Then the amplifier starts to howl, two octaves over them and on the way up too.
  const climb = turning();
  place(both, make(HUM, t => {
    const s = Math.max(0, (t - 0.28) / (HUM - 0.28)), p = climb(4 * hz * up(t) * (1 + 0.012 * s * Math.sin(TAU * 8 * t)));
    return Math.tanh(1.5 * (Math.sin(p) + 0.3 * Math.sin(2 * p + 1))) * s ** 1.2 * rise(HUM - t, 0.008);
  }), 0, howl);
  // The f belongs to what comes next.
  const high = new Filter(), low = new Filter(), f = HUM - shut + 0.03;
  place(both, make(f, t => { const x = random.noise(); return (high.step(x, 3990, 0.371).band + 0.467 * low.step(x, 1580, 0.8).band) * rise(t, 0.05) * rise(f - t, 0.012); }), shut - 0.03, 0.463);
  return both;
}

/** One of them let go, and what they were singing sinks through the floor. */
function waver(random) {
  const long = 0.36, out = blank(long), mouth = { q: [6, 12, 7], bright: [0.8, 0.4, 0.4], width: 0.05, breath: 0.5, jitter: 0.012, push: 2 };
  for (const [hz, gain] of [[250, 1], [375, 0.7]]) {
    add(out, say(random, mouth, long, t => hz * 2 ** (-2.2 * (t / long) ** 0.7), t => rise(t, 0.004) * rise(long - t, 0.16), [
      [0, 380, 860, 2400, 1], [0.09, 700, 1150, 2600, 1], [0.2, 520, 900, 2400, 0.9], [long, 300, 640, 2300, 0.6],
    ]), 0, gain);
  }
  return out;
}

/** Nothing but E and B, too sure of itself to be major or minor. The bar goes down at the end, as it has to. */
function chord(random) {
  const notes = [40, 47, 52, 59, 64].map((pitch, k) => ({ at: 0.004, long: 1.35, pitch, loud: 1, string: k, order: k }));
  const played = amp(guitar(random, notes, 1.55, { long: 1.9, high: 0.35, strum: 0.004, loose: 0.001, detune: 5 }), { push: 9, chime: 7, top: 5600 });
  let at = 0;
  return make(1.55, t => { const i = Math.floor(at), part = at - i; at += 2 ** (-0.9 * rise(t - 0.55, 0.6)); return (played[i] ?? 0) * (1 - part) + (played[i + 1] ?? 0) * part; });
}

/**
 * "-U!" with everything they've got, and the beam from both ends, climbing until the two halves meet. There it holds its
 * breath for bump(), and then a chord comes out of an amplifier the size of a house.
 */
function beam(random) {
  const both = pair(1.75), { hz, up, down, long, second, apart, open, oo, from } = SHOUTING;
  for (const [low, pan, loud] of [[1, -0.25, 1], [apart, 0.3, second]]) {
    const bend = along([[0, 1.05], [0.25 * long, up], [long, down]]);
    place(both, say(random, SHOUTING, long, t => hz * low * bend(t), t => rise(t, 0.008) * rise(long - t, 0.45 * long) * mix(1, 0.2, rise(t - BURN + BREATH, 0.02)), [
      [0, 0.9 * oo[0], from, 0.95 * oo[2], 1], [open, oo[0], mix(from, oo[1], 0.5), 0.956 * oo[2], 1], [2 * open, 0.994 * oo[0], oo[1], 0.963 * oo[2], 1], [long, 0.96 * oo[0], 0.94 * oo[1], oo[2], 1],
    ]), 0, 1.15 * loud, pan);
  }
  // Played twice, once for each side, because there are two of them. It stands back until the fists have met.
  const late = 0.36, luck = seeded("the chord");
  for (const pan of [-0.75, 0.75]) {
    const played = filter(chord(luck), "low", t => 742 * (5600 / 742) ** rise(t - late, 0.25), 0.9);
    place(both, shape(played, t => mix(0.155, 1, rise(t - late, 0.12)) * fall(Math.max(0, t - late - 0.12), 0.26) * rise(1.5 - t, 0.5)), 0, 0.315, pan);
  }
  place(both, thump(0.4, { floor: 41, drop: 210, sag: 34, hold: 0.05, tau: 0.09, push: 3 }), 0, 0.38);
  place(both, crack(random, { low: 1200, high: 7000, tau: 0.003, click: 0.8 }), 0, 0.3);
  // Something burning through the world from both ends. It stays above the word, too.
  for (const side of [-1, 1]) {
    const hot = new Filter(), turn = turning(random() * TAU);
    const ray = make(BURN, t => {
      const s = t / BURN, p = turn(3220 * 2 ** (0.7 * s) * (1 + 0.02 * Math.sin(TAU * 61 * t)));
      return (Math.tanh(3 * Math.sin(p + 2.2 * Math.sin(p * 0.5))) * 0.0305 + hot.step(random.noise(), 2600 * (1 + 1.2 * s), 0.9).band * 0.9) * rise(t, 0.004) * rise(BURN - BREATH - t, 0.02);
    });
    blend(both, swing(ray, t => side * mix(0.95, 0, t / BURN)), 0, 0.252);
  }
  // Any more of the canyon would fill the gap that the fists need.
  const out = outdoors(both, random, { gain: 0.035, near: 0.13, slaps: 5, bright: 3600, wash: 0.4, seconds: 1.1 });
  return blend(out, crackle(random, 0.8, { rate: 300, thin: 1, low: 2200 }), BURN - 0.04, 0.18);
}

/** "Pkhhhh." How anyone who has ever bumped a fist blows it up. */
function blown(random, size) {
  const long = 0.34, out = blank(long + 0.02), a = new Filter(), b = new Filter(), c = new Filter();
  add(out, make(0.03, t => Math.sin(TAU * (260 - 2600 * t) * size * t) * fall(t, 0.005) * rise(t, 0.0008)), 0, 0.8);
  add(out, filter(make(0.012, t => random.noise() * fall(t, 0.0025)), "band", 1000 * size, 0.8), 0, 1.6);
  const shut = along([[0, 1], [0.1 * long, 1], [long, 0.55]]);
  return add(out, make(long, t => {
    const x = random.noise(), k = size * shut(t), rasp = 1 - 0.35 * (0.5 + 0.5 * Math.sin(TAU * 34 * t));
    return (a.step(x, 1500 * k, 3).band + 0.8 * b.step(x, 2900 * k, 3).band + 0.5 * c.step(x, 4700 * k, 2).band) * rasp * rise(t - 0.008, 0.012) * fall(Math.max(0, t - 0.09), 0.13) * rise(long - t, 0.12);
  }), 0.01, 1.5);
}

/** Fist meets fist, both the size of a truck: a crack, a slap of meat, a tok of bone, and seven knuckles pop while they're squashed. */
function smack(random) {
  const out = blank(0.4), wet = new Filter(), body = new Filter();
  add(out, crack(random, { low: 900, high: 7500, tau: 0.004, click: 1 }), 0, 1.1);
  add(out, slap(random, { low: 420, high: 5600, tau: 0.011 }), 0, 1.5);
  add(out, make(0.2, t => {
    const x = random.noise();
    return (body.step(x, 230 + 420 * fall(t, 0.02), 1.3).band * 1.4 + wet.step(x, 500 + 1450 * fall(t, 0.06), 1.1).band) * rise(t, 0.0008) * fall(t, 0.022);
  }), 0, 1.6);
  add(out, ring(0.2, [[224, 0.029, 1], [383, 0.022, 0.9, 1], [634, 0.0153, 0.8, 2], [990, 0.0085, 0.7, 3]]), 0, 0.9);
  add(out, thump(0.22, { floor: 62, drop: 230, sag: 50, hold: 0.01, tau: 0.031, push: 6 }), 0, 0.7);
  const hit = drive(out, 1.8, 0.2), edge = new Filter();
  // Little of the blow gets out of a laptop. This does.
  add(hit, make(0.03, t => edge.step(random.noise(), 2900, 0.9).band * rise(t, 0.0003) * fall(t, 0.006)), 0, 5);
  add(hit, ring(0.03, [[2260, 0.006, 0.5], [2870, 0.005, 0.5, 1], [3710, 0.004, 0.4, 2]]), 0, 2.5);
  for (let i = 0; i < 7; i++) {
    const hz = random.octaves(1000, 2300), at = 0.022 + 0.05 * i / 7 + 0.004 * random();
    const pop = ring(0.03, [[hz, 0.004, 1, i], [1.62 * hz, 0.003, 0.7, 1], [2.7 * hz, 0.0018, 0.5, 2]]);
    add(hit, add(pop, make(0.004, t => random.noise() * fall(t, 0.0007)), 0, 0.8), at, random.between(0.7, 1.1));
  }
  return hit;
}

/** The two fists of a beam meet halfway. Then the hands open, and both of them blow it up. */
function bump(random) {
  const both = pair(1), even = (sound, db) => scale(sound, 10 ** ((db - loudness([sound], 0.1)) / 20));
  place(both, even(smack(random), -14));
  // What was between them gets out of the way, to both sides.
  for (const side of [-1, 1]) {
    const air = new Filter();
    blend(both, swing(make(0.24, t => air.step(random.noise(), 250 + 2600 * 2 ** (-2.6 * t / 0.24), 1.1).band * rise(t, 0.012) * fall(t, 0.07) * rise(0.24 - t, 0.06)), t => side * mix(0.1, 0.95, t / 0.2)), 0.006, 0.15);
  }
  for (const [size, late, pan] of [[0.92, 0, -0.45], [1.12, 0.022, 0.45]]) place(both, even(blown(random, size), -23), OPENS + late, 1, pan);
  return outdoors(both, random, { gain: 0.1, near: 0.13, slaps: 4, bright: 3600, wash: 0.3, seconds: 0.7 });
}

/** Up they pop, done on both sides. They're toast. */
function toast(random) {
  const out = blank(0.62), turn = turning();
  add(out, clunk(random, 240, { tau: 0.012, bright: 0.8 }), 0, 1);
  add(out, lump(random, { low: 700, high: 5200, count: 14, tau: 0.022 }), 0.004, 0.55);
  // The spring that threw them.
  add(out, make(0.45, t => { const p = turn(880 * (1 + 0.24 * Math.sin(TAU * 13 * t) * fall(t, 0.2))); return (Math.sin(p) + 0.7 * Math.sin(2.76 * p) + 0.7 * Math.sin(5.4 * p)) * fall(t, 0.14) * rise(t, 0.001); }), 0.012, 1);
  // Two slices come down on the counter.
  for (const at of [0.33, 0.41]) {
    add(out, make(0.05, t => random.noise() * fall(t, 0.008) * rise(t, 0.0008)), at, 0.35);
    add(out, snaps(random, { count: 7, spread: 0.03, low: 900, high: 3600, dry: 0.004 }), at, 0.8);
    add(out, clunk(random, 330, { tau: 0.01, bright: 0.4 }), at, 0.45);
  }
  return out;
}

/** What it does to a canyon wall, all the way along: one long crumble. */
function rubble(random) {
  const out = blank(0.9), low = new Filter();
  add(out, make(0.7, t => low.step(random.noise(), 900 - 500 * t, 0.9).band * (0.6 + 0.4 * random.noise()) * rise(t, 0.02) * fall(Math.max(0, t - 0.12), 0.17)), 0, 1.6);
  for (let k = 0; k < 16; k++) {
    const at = 0.02 + 0.6 * (k / 16) ** 1.3, size = random.between(0.7, 1.7);
    add(out, lump(random, { low: 260 / size, high: 2600 / size, count: 9, tau: 0.02 * size }), at, random.between(0.3, 0.7) * fall(at, 0.4));
  }
  add(out, snaps(random, { count: 40, spread: 0.5, low: 700, high: 3600, dry: 0.004 }), 0.02, 1);
  return drive(out, 1.6, 0.15);
}

// Named after ANIMALS in game/sound.gd: the coyote is Moon's and the rooster is Sun's.
const sides = (name, who, build) => Object.keys(who).map(side => ({ name: `${name}_${side}_1`, make: random => build(random, who[side]) }));
export default [
  ...sides("offer", ASKING, (random, who) => [offer(random, who)]), ...sides("answer", ANSWERING, answer), ...sides("snub", ASKING, (random, who) => [snub(random, who)]),
  { name: "waver_1", make: random => [waver(random)] }, { name: "beam_1", make: beam, loud: -13 }, { name: "bump_1", make: bump, dull: true, loud: -9.2 },
  { name: "beam_rock_1", make: random => [rubble(random)] }, { name: "how_beam_1", make: random => [toast(random)] },
];
