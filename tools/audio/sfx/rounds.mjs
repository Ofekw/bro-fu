// How a round starts and ends. Wooden blocks close in on "go", the way they do before a kabuki play or a
// sumo bout, and one great drum answers them.
//
// Every side has an animal. Moon howls, because coyotes do that at the moon. Sun crows. Without teams there
// can be two more sides, a donkey and a goat. The winner's animal says who won before anyone has read it.
import { RATE, TAU, add, blank, clamp, drive, fall, Filter, make, mix, pair, ring, rise, scale, shape, sum, swing, turning } from "../dsp.mjs";
import { crack, outdoors, slap, takes } from "../parts.mjs";
import { along, howl, throat } from "../voices.mjs";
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

/** One yip. `size` above 1 is a bigger dog. */
function yip(random, size = 1) {
  const long = 0.085, hz = along([[0, 720 / size], [0.022, 1340 / size], [0.05, 1180 / size], [long, 760 / size]]);
  return howl(random, long, hz, { open: along([[0, 0.5], [0.02, 0.8], [long, 0.4]]), gain: t => rise(t, 0.007) * rise(long - t, 0.03), waver: 0.03 });
}

/** Two yips to clear its throat, and then a coyote lets the whole canyon know. */
function coyote(random) {
  const long = 0.74, out = blank(0.95);
  add(out, yip(random), 0, 0.85);
  add(out, yip(random, 0.9), 0.1, 0.9);
  const hz = along([[0, 520], [0.1, 960], [0.19, 1120], [0.37, 1090], [0.405, 1290], [0.45, 1040], [0.6, 850], [long, 540]]);
  return add(out, howl(random, long, hz, {
    open: along([[0, 0.75], [0.12, 0.62], [0.36, 0.34], [0.41, 0.6], [0.5, 0.3], [long, 0.1]]),
    gain: t => rise(t, 0.045) * rise(long - t, 0.26), waver: 0.014,
  }), 0.2);
}

const BEAK = [[1120, 2.4, 1], [2250, 3.2, 1.15], [3450, 4, 0.9], [5200, 4, 0.35]];

/** Cock-a-doodle-doo, a bit short of breath by the end. */
function rooster(random) {
  const out = blank(0.95);
  for (const [at, long, pitch, gain, worn] of [
    [0, 0.09, [[0, 430], [0.035, 620], [0.09, 540]], 0.75, 0], [0.12, 0.08, [[0, 610], [0.03, 780], [0.08, 690]], 0.72, 0],
    [0.23, 0.2, [[0, 740], [0.07, 1010], [0.13, 960], [0.2, 790]], 1, 0], [0.45, 0.5, [[0, 830], [0.06, 950], [0.22, 880], [0.38, 650], [0.5, 440]], 1, 0.55],
  ]) {
    add(out, throat(random, long, along(pitch), BEAK, {
      gain: t => rise(t, 0.012) * rise(long - t, Math.min(0.2, long * 0.45)), rough: t => worn * rise(t - 0.2, 0.2), width: 0.085, jitter: 0.012, breath: 0.35,
    }), at, gain);
  }
  return drive(out, 1.6, 0.2);
}

const HEE = [[620, 3, 0.7], [2350, 5, 1.2], [3300, 5, 0.9], [4600, 5, 0.4]], HAW = [[820, 3, 1.2], [1300, 4, 1], [2700, 5, 0.6], [3700, 5, 0.3]];

/** Hee is breathing in and haw is breathing out, and neither goes well. */
function bray(random, inwards, outwards) {
  const out = blank(inwards + outwards + 0.03);
  add(out, throat(random, inwards, along([[0, 430], [inwards * 0.35, 610], [inwards, 690]]), HEE, {
    gain: t => rise(t, 0.03) * rise(inwards - t, 0.02), rough: () => 0.5, width: 0.07, jitter: 0.03, breath: 0.95,
  }), 0, 0.75);
  add(out, throat(random, outwards, along([[0, 330], [outwards * 0.2, 285], [outwards * 0.7, 235], [outwards, 165]]), HAW, {
    gain: t => rise(t, 0.012) * rise(outwards - t, outwards * 0.45) * (0.84 + 0.16 * Math.sin(TAU * 47 * t)), rough: () => 0.38, width: 0.075, jitter: 0.02, breath: 0.4,
  }), inwards + 0.025, 1.2);
  return drive(out, 2.2, 0.25);
}

const MEH = [[along([[0, 360], [0.07, 780]]), 2.4, 0.9], [along([[0, 1200], [0.07, 1900]]), 4, 2.3], [2900, 5, 1.7], [4100, 5, 0.9]];

/** "Meh-eh-eh-eh-eh." It could be pleased. With a goat you never know. */
function bleat(random, long, up = 1) {
  const shiver = t => Math.sin(TAU * 8.7 * t - 1.6) * rise(t - 0.04, 0.05);
  return drive(throat(random, long, t => up * mix(255, 335, rise(t, 0.09)) * (1 - 0.14 * rise(t - 0.6 * long, 0.4 * long)) * (1 + 0.07 * shiver(t)), MEH, {
    gain: t => rise(t, 0.015) * rise(long - t, 0.3 * long) * (0.58 + 0.42 * shiver(t)), rough: () => 0.15, width: 0.08, jitter: 0.015, breath: 0.4,
  }), 1.9, 0.2);
}

/** "B'gawk." A hen would say it was the rooster. */
function gawk(random, i) {
  const out = blank(0.24), up = 1 + 0.09 * i;
  add(out, throat(random, 0.045, t => 420 * up, BEAK, { gain: t => rise(t, 0.006) * rise(0.045 - t, 0.02), width: 0.09, breath: 0.4 }), 0, 0.7);
  const long = 0.15;
  add(out, throat(random, long, along([[0, 560 * up], [0.045, 930 * up], [0.09, 860 * up], [long, 520 * up]]), BEAK, {
    gain: t => rise(t, 0.008) * rise(long - t, 0.07), rough: t => 0.35 * rise(t - 0.06, 0.06), width: 0.08, breath: 0.4,
  }), 0.075);
  return drive(out, 1.8, 0.2);
}

/** A yip with a tail on it, for when a prize was close. */
function yowl(random, i) {
  const long = 0.2, up = 1 + 0.1 * i;
  return howl(random, long, along([[0, 700 * up], [0.03, 1330 * up], [0.08, 1180 * up], [long, 640 * up]]), {
    open: along([[0, 0.6], [0.03, 0.8], [0.09, 0.5], [long, 0.2]]), gain: t => rise(t, 0.008) * rise(long - t, 0.11), waver: 0.025,
  });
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

export default [
  ...takes("clack", 2, knock, { dull }), one("count", random => count(random, false)), one("count_last", random => count(random, true)), one("go", drum),
  one("win_coyote", coyote), one("win_rooster", rooster), one("win_donkey", random => bray(random, 0.3, 0.52)),
  one("win_goat", random => bleat(random, 0.78)), one("win_none", balloon), ...takes("five", 2, five),
  ...takes("call_coyote", 2, yowl, { dull }), ...takes("call_rooster", 2, gawk, { dull }), ...takes("call_donkey", 2, (random, i) => bray(random, 0.085 + 0.01 * i, 0.15 + 0.01 * i), { dull }),
  ...takes("call_goat", 2, (random, i) => bleat(random, 0.27 + 0.03 * i, 1.12 - 0.07 * i), { dull }),
  one("done", fanfare),
];