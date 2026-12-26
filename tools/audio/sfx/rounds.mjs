// How a round starts and ends. Wooden blocks close in on "go", the way they do before a kabuki play or a
// sumo bout, and one great drum answers them.
//
// Every side has an animal. Moon howls, because coyotes do that at the moon. Sun crows. Without teams there
// can be two more sides, a donkey and a goat. The winner's animal says who won before anyone has read it.
import { RATE, TAU, add, blank, clamp, drive, fall, Filter, make, mix, pair, ring, rise, scale, seeded, shape, sum, swing, turning } from "../dsp.mjs";
import { crack, outdoors, slap, takes } from "../parts.mjs";
import { COCK, along, crow, howl, squawk, throat } from "../voices.mjs";
import { grid, line, pick } from "../music/score.mjs";
import { amp, bass, drummer, guitar, kit, lead, pad } from "../music/band.mjs";
import { both, hall, pan, send } from "../music/desk.mjs";

// --- Getting started ---

/** Two blocks of hard wood clapped together. Dry, and heard from the back row. */
function clack(random) {
  const out = blank(0.13);
  for (const [at, part] of [[0, 1], [0.0009, 1.055]]) {
    add(out, ring(0.12, [[1180 * part, 0.02, 1], [2950 * part, 0.009, 0.8, 1], [5100 * part, 0.004, 0.5, 2], [640 * part, 0.007, 0.4, 3]]), at, 0.6);
  }
  return add(out, make(0.005, t => random.noise() * fall(t, 0.0007)), 0, 0.9);
}

/** One clack, with the far wall answering. */
const knock = random => outdoors([clack(random)], random, { gain: 0.3, seconds: 0.3, near: 0.06, slaps: 3, wash: 0.1 })[0];

const GO = 0.6; // How long before "go" the blocks start.

/** Clack. Clack. Clack, clack, clackclack. Each gap is shorter than the last, so you can feel "go" coming. */
function count(random, roll) {
  const out = blank(GO + 0.02);
  let at = 0;
  for (let k = 0, gap = 0.208; k < 5; k++, at += gap, gap *= 0.72) add(out, clack(random), at, mix(0.45, 1, k / 4));
  if (!roll) return out;
  // The one that could settle it gets a drum roll underneath.
  for (let when = 0, k = 0; when < GO - 0.01; k++, when += 1 / mix(19, 31, when / GO)) {
    const stick = ring(0.1, [[168, 0.03, 1], [168 * 1.59, 0.02, 0.8, 1], [168 * 2.3, 0.014, 0.6, 2], [168 * 2.92, 0.01, 0.5, 3]]);
    add(stick, slap(random, { low: 400, high: 3800, tau: 0.005 }), 0, 0.5);
    add(out, stick, when * random.between(0.99, 1.01), (k % 2 ? 0.8 : 1) * mix(0.08, 0.75, (when / GO) ** 1.6));
  }
  return drive(out, 1.4);
}

/** A drum as wide as a cart. It's all skin and wood, so nobody could take it for somebody going splat. */
function drum(random) {
  const long = 0.85, skin = turning(), out = blank(long);
  const body = make(long, t => Math.sin(skin(76 + 40 * fall(t, 0.035))) * rise(t, 0.0015) * fall(t, 0.2));
  const rest = ring(0.6, [1.59, 2.14, 2.65, 2.92, 3.5, 4.06, 4.9].map((times, k) => [92 * times, 0.14 / (1 + 0.15 * k), 0.8, k]));
  add(out, drive(sum(body, rest), 3.2, 0.4), 0, 0.8);
  add(out, slap(random, { low: 300, high: 4600, tau: 0.017 }), 0, 1.8);
  add(out, clack(random), 0, 1);
  return shape(outdoors([out], random, { gain: 0.16, seconds: 0.7, near: 0.07 })[0], t => rise(long - t, 0.25));
}

// --- The animals ---

/** A coyote is part whistle and part throat. `raw` is how much of it is throat. */
function muzzle(random, seconds, hz, raw, mouth, { open, waver, gain, breath, ...cords }) {
  const clear = howl(random, seconds, hz, { open, waver, gain, breath });
  return sum(scale(clear, 1 - raw), scale(throat(random, seconds, hz, mouth, { gain, breath, ...cords }), 1.5 * raw));
}

/** It clears its throat, and then a coyote lets the whole canyon know. Its voice breaks on the way down. */
function coyote(random) {
  const long = 0.8, all = 1.1, first = 0.095, out = blank(all);
  add(out, howl(random, first, along([[0, 780], [0.024, 1420], [0.057, 1250], [first, 780]]), {
    open: along([[0, 0.5], [0.03, 0.46], [first, 0.3]]), gain: t => rise(t, 0.006) * rise(first - t, 0.03), waver: 0.03, breath: 0.09,
  }), 0, 1.05);
  const tune = along([[0, 420], [0.09, 920], [0.47, 880], [0.51, 1220], [0.56, 855], [0.6, 810], [long, 555]]);
  const hz = t => tune(t) * (1 + 0.034 * rise(t - 0.09, 0.15) * Math.sin(TAU * 6.2 * t));
  add(out, muzzle(random, long, hz, 0.65, [[t => Math.max(1160, hz(t)), 3, 1], [2310, 5, 0.6], [4850, 5, 0.3]], {
    open: along([[0, 0.3], [0.09, 0.38], [0.6, 0.17], [long, 0.11]]), waver: 0.006, gain: t => rise(t, 0.085) * rise(long - t, 0.18), breath: 0.09, width: 0.16, jitter: 0.008,
  }), 0.13);
  const [far] = outdoors([drive(out, 1.3, 0.1)], random, { gain: 0.27, seconds: all, near: 0.09, slaps: 5, wash: 0.5 });
  return shape(far, t => rise(all - t, 0.08));
}

/** "Yi-yip!" For when a prize was close. */
function yip(random) {
  const out = blank(0.34);
  for (const [at, long, up, loud] of [[0, 0.1, 1, 0.85], [0.12, 0.2, 1.05, 1]]) {
    const top = 1170 * up, peak = 0.3 * long;
    add(out, drive(muzzle(random, long, along([[0, 0.75 * top], [peak, top], [0.55 * long, 0.62 * top], [long, 0.68 * top]]), 0.75, [[669, 3.4, 1], [1430, 4.7, 0.8], [2860, 5, 0.4]], {
      open: along([[0, 0.13], [peak, 0.21], [long, 0.06]]), waver: 0.02, gain: t => rise(t, 0.005) * rise(long - t, 0.5 * long), breath: 0.28, rough: () => 0.32, width: 0.12, jitter: 0.02,
    }), 2.6, 0.15), at, loud);
  }
  return out;
}

const HEE = [[533, 3, 0.7], [1720, 5, 1.2], [2408, 5, 0.9]], HAW = [[653, 4.9, 1.2], [1150, 6.4, 1], [3160, 7.8, 0.6]];

/** Hee is breathing in and haw is breathing out, and neither goes well. It goes on for as long as there's time. */
function bray(random, seconds, up = 1) {
  const out = blank(seconds), hee = 0.12 / up, rest = 0.02;
  for (let at = 0, k = 0; at + hee < seconds; k++) {
    const worn = up * (1 - 0.06 * k), from = at + hee + rest, haw = Math.min(0.287 / up, seconds - from);
    add(out, throat(random, hee, along([[0, 722 * worn], [0.4 * hee, 810 * worn], [hee, 853 * worn]]), HEE, {
      gain: t => rise(t, 0.02) * rise(hee - t, 0.02), rough: () => 0.58, width: 0.07, jitter: 0.003, breath: 0.45,
    }), at, 0.75);
    if (haw > 0.05) add(out, throat(random, haw, along([[0, 229 * worn], [0.25 * haw, 199 * worn], [0.7 * haw, 171 * worn], [haw, 123 * worn]]), HAW, {
      gain: t => rise(t, 0.01) * rise(haw - t, 0.4 * haw) * (0.91 - 0.09 * Math.sin(TAU * 38 * t)), rough: () => 0.48, width: 0.11, jitter: 0.02, breath: 0.3,
    }), from, 1.2);
    at = from + haw + rest;
  }
  return drive(out, 2.25, 0.25);
}

const MEH = [[along([[0, 360], [0.07, 810]]), 5.2, 0.9], [along([[0, 1380], [0.07, 2120]]), 8.3, 1.9], [2730, 10.4, 1.6], [3820, 10.4, 0.8]];

/** "Meh-eh-eh-eh-eh." It could be pleased. With a goat you never know. */
function bleat(random, long, up = 1) {
  const shiver = t => Math.sin(TAU * 10.1 * t - 1.6) * rise(t - 0.03, 0.05);
  return drive(throat(random, long, t => up * mix(245, 405, rise(t, 0.08)) * (1 - 0.2 * rise(t - 0.6 * long, 0.4 * long)) * (1 + 0.056 * shiver(t)), MEH, {
    gain: t => rise(t, 0.012) * rise(long - t, 0.3 * long) * (0.56 + 0.44 * shiver(t)), rough: () => 0.22, width: 0.037, jitter: 0.005, breath: 0.31,
  }), 1.36, 0.2);
}

/** The end of a crow, from a rooster in a hurry. */
function doo(random, i) {
  const out = blank(0.36), base = 452 * (1 + 0.1 * i);
  add(out, squawk(random, COCK, 0.075, along([[0, 0.8 * base], [0.02, 1.36 * base], [0.075, 1.25 * base]]), { off: 0.45 }), 0, 0.85);
  return add(out, squawk(random, COCK, 0.26, along([[0, 0.95 * base], [0.05, 1.55 * base], [0.16, 1.5 * base], [0.26, 1.25 * base]]), { rough: t => 0.08 + 0.4 * rise(t - 0.1, 0.1), off: 0.35 }), 0.09);
}

// --- How it ended ---

/** Nobody's left to cheer, so somebody lets go of a balloon. It does two laps of the room and flops. Stereo. */
function balloon(random) {
  const long = 0.86, flap = turning(), out = blank(1);
  const neck = along([[0, 290], [0.05, 640], [0.18, 890], [0.33, 620], [0.45, 910], [0.6, 560], [0.75, 400], [long, 180]]);
  const slack = along([[0, 40], [0.5, 31], [long, 16]]), lips = make(long, t => 0.5 + 0.5 * Math.sin(flap(slack(t))));
  const open = t => lips[clamp(Math.floor(t * RATE), 0, lips.length - 1)];
  add(out, throat(random, long, t => neck(t) * (0.93 + 0.14 * open(t)), [[880, 1.1, 1], [2250, 1.5, 0.9], [4100, 2, 0.5]], {
    gain: t => (0.22 + 0.78 * open(t) ** 1.4) * rise(t, 0.008) * rise(long - t, 0.12), width: 0.065, jitter: 0.03, breath: 0.6,
  }));
  add(out, slap(random, { low: 260, high: 1900, tau: 0.011 }), long + 0.035, 0.32);
  return swing(drive(out, 1.8, 0.2), t => 0.8 * Math.sin(TAU * 1.9 * Math.min(t, long)));
}

/** Two hands meet, hard, with air caught between them. Somebody's side just did something very good. */
function five(random, i) {
  const out = blank(0.2), air = new Filter(), arm = 0.075;
  add(out, make(arm, t => air.step(random.noise(), 600 + 1900 * t / arm, 1.3).band * (t / arm) ** 2 * rise(arm - t, 0.004)), 0, 0.55);
  for (const [late, gain] of [[0, 1], [0.0017, 0.55], [0.0038, 0.35]]) add(out, crack(random, { low: 800, high: 7500, tau: 0.0024, click: 0.25 }), arm + late, gain);
  add(out, ring(0.08, [[930 + 45 * i, 0.008, 1], [1490 + 30 * i, 0.005, 0.7, 1], [610, 0.009, 0.6, 2]]), arm, 0.85);
  return outdoors([out], random, { gain: 0.35, seconds: 0.4, near: 0.05, slaps: 4, wash: 0.15 })[0];
}

const BEAT = 60 / 105; // First Light's.
const timed = notes => notes.map(note => ({ ...note, at: note.at * BEAT, long: note.long * BEAT }));

/** The top of First Light, by the whole band, in a hurry. It lands on beat three. Stereo. */
function fanfare(random) {
  const long = 2.75, out = pair(long), wet = pair(long), E = "0 7 9 9 0 0";
  const tune = timed(line("E5*.75, F#5*.75, G#5*.5 B5*2.2!", { loud: 0.84 }));
  const voice = sum(lead(random, tune, long, { wave: [1, 0.45, 0], open: 2300 }), scale(lead(random, tune, long, { wave: [0.2, 1, 0], open: 2000, wander: 9 }), 0.55));
  send(both(voice), [[out, 0], [wet, -8]]);
  const strums = timed([
    ...pick(E, "654 . . 654 . . 654 .", { step: 0.25, loud: 0.55, mute: 0.7 }), ...pick(E, "654321! . . . . . . .", { at: 2, loud: 1 }),
  ]);
  send(pan(amp(guitar(random, strums, long)), -0.4), [[out, -1], [wet, -9]]);
  send(pan(amp(guitar(random, strums, long, { pickup: 0.12 }), { push: 1.7 }), 0.4), [[out, -3], [wet, -9]]);
  send(both(bass(random, timed(line("E2*.75 E2*.75 E2*.5 E1*3!", { loud: 0.72 })), long)), [[out, 1]]);
  send(pad(random, timed(["E3", "B3", "E4", "G#4"].flatMap(name => line(name, { at: 2, step: 1.6, loud: 0.8 }))), long, { attack: 0.06, release: 0.5, open: 1300 }), [[out, -4], [wet, -6]]);
  const hits = timed(grid({ kick: "o..o..o.X", snare: "o..o..xxX", tom3: "........X", crash: "........X" }));
  send(drummer(random, kit(random), hits, long, { trim: { tom3: -1, crash: 4 } }), [[out, 1], [wet, -10]]);
  send(hall(wet, { seconds: 1.6 }), [[out, -3]]);
  return out.map(side => shape(side, t => rise(long - t, 1.1)));
}

const dull = true;
const one = (name, make) => ({ name: `${name}_1`, make: random => { const sound = make(random); return Array.isArray(sound) ? sound : [sound]; }, dull });

/** Animals have good days and bad ones. These are the days on which a listening model was surest what it heard. */
const best = (name, build, ...days) => days.map((day, i) => ({ name: `${name}_${i + 1}`, make: () => [build(seeded(day), i)], dull }));

export default [
  ...takes("clack", 2, knock, { dull }), one("count", random => count(random, false)), one("count_last", random => count(random, true)), one("go", drum),
  ...best("win_coyote", coyote, "win_coyote_1 1"), ...best("win_rooster", random => crow(random, 0.7), "win_rooster_1 7"),
  ...best("win_donkey", random => bray(random, 1.1), "win_donkey_1 16"), ...best("win_goat", random => bleat(random, 0.78), "win_goat_1 4"),
  one("win_none", balloon), ...takes("five", 2, five),
  ...best("call_coyote", yip, "call_coyote_1 15", "call_coyote_1 18"), ...best("call_rooster", doo, "call_rooster_1 8", "call_rooster_2 3"),
  ...best("call_donkey", (random, i) => bray(random, 0.41 - 0.02 * i, 1 + 0.07 * i), "call_donkey_1 10", "call_donkey_2 13"),
  ...best("call_goat", (random, i) => bleat(random, 0.27 + 0.03 * i, 1.12 - 0.07 * i), "call_goat_1 4", "call_goat_2 3"),
  one("done", fanfare),
];