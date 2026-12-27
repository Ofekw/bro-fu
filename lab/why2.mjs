// Second round: which way of saying it is understood every time? node lab/why2.mjs OUT/why [WHO…]
// The first seed of every variant is the final clip's name, so what wins here can go into the game as it is.
import { mkdirSync, writeFileSync } from "node:fs";
import { Filter, RATE, add, blank, fall, make, mix, peak, rise, scale, seeded, shape, sum, tape, turning, wav } from "../tools/audio/dsp.mjs";
import { clunk, thump } from "../tools/audio/parts.mjs";
import { along } from "../tools/audio/voices.mjs";
import { bro } from "../tools/audio/sfx/brofu.mjs";
import { MOUTHS, asks, radio, reports, servo, shrug, squelch, states } from "../tools/audio/sfx/bros.mjs";

const { chosen, brotocol, broblem, bro800 } = MOUTHS;
const long = x => x.length / RATE;
const even = (sound, to = 0.7) => scale(sound, to / Math.max(1e-9, peak(sound)));

// --- Officer Brotocol ---

/** A joint moves, he speaks, and the radio closes a moment later. `under` = the radio is already open while the joint moves. */
function notes(random, k, { motor = 1.5, lead = 0.12, gap = 0.12, after = 0.3, under = 0, click = 0, who = brotocol, seconds = 0.085 }) {
  const word = radio(states(random, who, k)), move = [0.1, 0.12, 0.09][k], from = move + lead, said = from + long(word), out = blank(said + gap + seconds + 0.12);
  if (under) add(out, squelch(random, 0.07), 0, under);
  add(out, servo(random, move, [760, 690, 840][k], [1.25, 0.8, 1.15][k]), 0, motor);
  add(out, word, from);
  if (click) add(out, clunk(random, 1500, { tau: 0.005, bright: 0.9 }), said + 0.03, click);
  if (after) add(out, squelch(random, seconds, 1700), said + gap, after);
  return out;
}

function looks(random, k, { first = 0.2, second = 0.46, after = 0, motor = 1.4, start = 0 }) {
  const word = radio(asks(random, brotocol, k)), said = start + long(word), out = blank(said + second + 0.3);
  add(out, word, start);
  if (after) add(out, squelch(random, 0.07, 1700), said + 0.1, after);
  add(out, servo(random, 0.11, 700, 1.3), said + first, motor);
  return add(out, servo(random, 0.14, 910, 0.72), said + second, motor);
}

function closes(random, { at = 1.12, gap = 0.12, after = 0.3, motor = 1 }) {
  const word = radio(states(random, brotocol, 2)), said = at + long(word), out = blank(said + gap + 0.24);
  for (const [i, t] of [0, 0.15, 0.3].entries()) add(out, servo(random, 0.085, 700 * 1.12 ** i, 1.3), t, motor);
  add(out, servo(random, 0.17, 520, 0.7), 0.52, motor);
  add(out, clunk(random, 420, { tau: 0.012, bright: 0.7 }), 0.69, 0.9);
  add(out, clunk(random, 235, { tau: 0.03, bright: 0.5 }), 0.76, 1.1);
  add(out, thump(0.16, { floor: 75, drop: 110, sag: 20, hold: 0.006, tau: 0.035, push: 2 }), 0.76, 0.6);
  add(out, word, at);
  return after ? add(out, squelch(random, 0.1, 1700), said + gap, after) : out;
}

// --- The Chosen Bro ---

/** The shrug's own melody, lower and flatter: "Bro." */
function accepts(random, k, { from = 0.9, flat = 1, seconds = [0.5, 0.58][k], who = chosen, ends = 0.86 }) {
  const pitch = along([[0, 0.95 * from], [0.13, (1 + 0.06 * flat) * from], [0.45 * seconds, 0.96 * from], [seconds, ends * from]]);
  return bro(random, who, seconds, t => who.hz * pitch(t), t => mix(1, 0.7, t / seconds) * rise(seconds - t, 0.2));
}

/** Time slows down around one word, and lets go again. `clear` = a stronger r. */
function slow(random, { top = 1.15, keep = 0.34, end = 0.42, seconds = 1.25, air = 0.35, clear = 1, hump = 0.08, quick = 0.4 }) {
  const who = { ...chosen, curl: chosen.curl * clear, glide: chosen.glide * mix(1, clear, 0.5) }, speed = along([[0, 1], [keep, 1], [keep + quick, 0.62], [seconds, end]]), out = blank(seconds + 0.24 + 0.5), beat = turning(), filter = new Filter();
  let heard = 0;
  for (let t = 0; t < seconds; t += 0.01) heard += 0.01 * speed(t);
  const word = bro(random, who, heard + 0.02, t => chosen.hz * top * (1 + hump * Math.exp(-(((t - 0.13) / 0.07) ** 2))), () => 1);
  add(out, even(shape(tape(word, speed, seconds), t => mix(1, 0.8, t / seconds) * rise(seconds - t, 0.12))));
  if (air) add(out, make(seconds, t => filter.step(random.noise(), 260 + 1500 * speed(t) ** 2, 1.2).band * (0.5 - 0.5 * Math.cos(beat(1.5 + 8 * (speed(t) - 0.42) / 0.58))) ** 1.6 * rise(t - keep, 0.2) * rise(seconds - t, 0.08)), 0, air);
  return add(out, even(shrug(random, chosen, 1)), seconds + 0.24);
}

/** The same word three times, and each time runs slower. Then it lets go again. */
function again(random, { speeds = [1, 0.74, 0.52], gap = 0.05, seconds = 0.36, top = 1.12, fade = 0.8, last = true }) {
  const word = shape(shrug(random, { ...chosen, hz: chosen.hz * top }, 1), t => rise(seconds - t, 0.08)).slice(0, Math.round(seconds * RATE)), out = blank(3);
  let at = 0;
  for (const [i, speed] of speeds.entries()) {
    const slowed = tape(word, speed, seconds / speed);
    add(out, even(slowed, 0.7 * fade ** i), at);
    at += long(slowed) + gap / speed;
  }
  if (last) { at += 0.16; add(out, even(shrug(random, chosen, 1)), at); at += 0.5; }
  return out.slice(0, Math.round((at + 0.02) * RATE));
}

// --- Major Broblem ---

function sobs(random, { word = 0.42, high = 1.5, rate = 0.17, sobs = 3, puff = 0.4 }) {
  const starts = Array.from({ length: sobs }, (_, i) => word + 0.05 + i * rate), end = word + 0.05 + sobs * rate + 0.3, breath = new Filter(), wide = new Filter();
  const points = [[0, 0.85], [0.1, 1.05], [word - 0.05, 1.15], [word, 0.95 * high]];
  for (const [i, s] of starts.entries()) points.push([s, high * 0.9 ** i], [s + 0.8 * rate, 0.84 * high * 0.9 ** i]);
  points.push([end, 0.42 * high]);
  const pitch = along(points), open = t => starts.reduce((all, s) => all * (t < s - 0.05 || t > s + 0.035 ? 1 : Math.max(rise(s - 0.02 - t, 0.03), rise(t - s, 0.035))), 1);
  const said = bro(random, { ...broblem, rough: t => broblem.rough * rise(word - t, 0.02) }, end, t => broblem.hz * pitch(t) * (1 + 0.035 * Math.sin(41 * t) * rise(t - end + 0.3, 0.1)), t => open(t) * rise(end - t, 0.2));
  const puffs = make(end, t => {
    const x = random.noise() * starts.reduce((all, s) => all + rise(t - s + 0.03, 0.02) * fall(t - s, 0.03), 0);
    return breath.step(x, broblem.o[0] * 1.2, 2).band + 0.6 * wide.step(x, broblem.o[1] * 1.5, 1.5).band;
  });
  return sum(even(said, 1), scale(puffs, puff));
}

const NEW = {
  m1: { hz: 82.41, pop: 0.193, push: 2.07, lips: 0.0355, hum: 0.37, curl: 0.0482, glide: 0.0759, can: 0.404, late: 0.00464, width: 0.0669, breath: 0.156, jitter: 0, r: [480, 1270, 1610, 0.844], o: [604, 988, 2670], shut: [314, 622], q: [7.48, 6.73, 14.5], bright: [1.1, 0.952, 0.154] },
  m2: { hz: 82.41, pop: 0.467, push: 2.56, lips: 0.0245, hum: 0.116, curl: 0.0765, glide: 0.0741, can: 0.342, late: 0.00326, width: 0.0543, breath: 0.222, jitter: 0, r: [419, 1350, 1510, 0.693], o: [680, 1150, 2750], shut: [332, 733], q: [3.88, 10.3, 13.1], bright: [0.99, 1.15, 0.114] },
  m3: { hz: 82.41, pop: 0.379, push: 2.61, lips: 0.0247, hum: 0.116, curl: 0.079, glide: 0.0698, can: 0.283, late: 0.00326, width: 0.0543, breath: 0.223, jitter: 0, r: [417, 1350, 1510, 0.696], o: [662, 1150, 2710], shut: [332, 746], q: [3.88, 10.2, 13.1], bright: [1.06, 1.22, 0.118] },
  m6: { hz: 82.41, pop: 0.9, push: 2.91, lips: 0.0255, hum: 0.126, curl: 0.0705, glide: 0.0673, can: 0.382, late: 0.00309, width: 0.0596, breath: 0.4, jitter: 0, r: [462, 1340, 1560, 0.797], o: [660, 1200, 2720], shut: [300, 755], q: [4.23, 9.99, 14.8], bright: [1.43, 1.4, 0.159] },
};

const three = (name, options) => [0, 1, 2].map(k => [`${name} ${k + 1}`, `says_brotocol_ko_${k + 1}`, r => notes(r, k, options)]);
const two = (who, name, fn) => [0, 1].map(k => [`${name} ${k + 1}`, `says_${who}_robbed_${k + 1}`, r => fn(r, k)]);
const asked = {
  brotocol: [
    ...three("A gap .12", {}), ...three("B gap .18", { gap: 0.18 }), ...three("C click+.14", { click: 0.5, gap: 0.14, after: 0.25 }), ...three("D open under", { under: 0.4, gap: 0.14 }),
    ...three("E no squelch", { after: 0, click: 0.6 }), ...three("F pop, .14", { gap: 0.14, who: { ...brotocol, pop: 0.55 } }),
    ...two("brotocol", "looks", (r, k) => looks(r, k, {})), ...two("brotocol", "looks later", (r, k) => looks(r, k, { first: 0.3, second: 0.56 })), ...two("brotocol", "looks soft", (r, k) => looks(r, k, { motor: 0.8 })),
    ["closes", "says_brotocol_win_1", r => closes(r, {})], ["closes later", "says_brotocol_win_1", r => closes(r, { at: 1.22, gap: 0.16 })],
  ],
  chosen: [
    ...two("chosen", "low shrug", (r, k) => accepts(r, k, {})), ...two("chosen", "low shrug .95", (r, k) => accepts(r, k, { from: 0.95 })), ...two("chosen", "low shrug 1", (r, k) => accepts(r, k, { from: 1 })),
    ...two("chosen", "falling", (r, k) => accepts(r, k, { from: 0.95, ends: 0.76 })), ...two("chosen", "short", (r, k) => accepts(r, k, { from: 0.95, seconds: [0.44, 0.48][k], ends: 0.8 })),
    ...[
      ["slow", {}], ["slow r1.6", { clear: 1.6 }], ["slow r2.2", { clear: 2.2 }], ["slow high r1.6", { top: 1.35, clear: 1.6 }], ["slow high r2.2", { top: 1.35, clear: 2.2 }], ["slow keep .5 r1.6", { keep: 0.5, clear: 1.6 }],
      ["slow short r1.6", { seconds: 0.95, clear: 1.6 }], ["slow no air r1.6", { air: 0, clear: 1.6 }], ["slow sudden r1.6", { keep: 0.42, quick: 0.12, clear: 1.6 }],
    ].map(([name, o]) => [name, "says_chosen_win_1", r => slow(r, o)]),
    ["again", "says_chosen_win_1", r => again(r, {})], ["again two", "says_chosen_win_1", r => again(r, { speeds: [1, 0.6] })], ["again four", "says_chosen_win_1", r => again(r, { speeds: [1, 0.8, 0.62, 0.46], seconds: 0.3 })],
    ["again high", "says_chosen_win_1", r => again(r, { top: 1.3 })], ["again even", "says_chosen_win_1", r => again(r, { fade: 1, speeds: [1, 0.7, 0.45] })],
  ],
  broblem: [
    ["sobs low", "says_broblem_robbed_1", r => sobs(r, {})], ["sobs two", "says_broblem_robbed_2", r => sobs(r, { high: 1.7, sobs: 2, rate: 0.21 })], ["sobs slow", "says_broblem_robbed_2", r => sobs(r, { high: 1.6, rate: 0.22 })],
    ["sobs puffs", "says_broblem_robbed_1", r => sobs(r, { puff: 0.8 })], ["sobs high", "says_broblem_robbed_1", r => sobs(r, { high: 1.9 })],
  ],
  bro800: [["old", bro800], ...Object.entries(NEW)].flatMap(([name, who]) => [82.41, 92.5, 110].flatMap(hz => [0.42, 0.34, 0.52].map(s => [`${name} ${hz} ${s}`, "says_bro800", r => reports(r, { ...who, hz }, s)]))),
};

const [out, ...only] = process.argv.slice(2), dry = out === "dry", listen = dry ? null : await (await import("./speech_ready.mjs")).ready();
if (!dry) mkdirSync(out, { recursive: true });
for (const [who, lines] of Object.entries(asked)) {
  if (only.length && !only.includes(who)) continue;
  for (const [name, seed, build] of lines) {
    const rows = [];
    for (const extra of dry ? [""] : ["", " b", " c"]) {
      const raw = build(seeded(seed + extra)), x = scale(raw, 0.5 / peak(raw));
      if (!x.every(Number.isFinite)) throw new Error(`${who} ${name}: not a number`);
      if (dry) { rows.push(long(x)); continue; }
      const clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
      rows.push([got, await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 0.5, after: 2 }))]);
      if (!extra) writeFileSync(`${out}/${who}_${name.replace(/[^\w.]+/g, "-")}.wav`, wav([x]));
    }
    if (dry) { console.log(who, name, rows[0].toFixed(2)); continue; }
    const said = rows.flatMap(r => r.slice(1)).map(s => s.trim().slice(0, 24)), right = s => /^bro+\W*$|^(bro+\W+)+(oh\W*|bro\W*)*$/i.test(s);
    console.log(`${who.padEnd(9)} ${name.padEnd(20)} own ${said.slice(0, 2).filter(right).length}/2  all ${said.filter(right).length}/6  ${rows.map(([g]) => `${(100 * g.sure).toFixed(0)}%`).join(" ").padEnd(12)} | ${rows[0][0].best.slice(0, 34).padEnd(34)} | ${said.join(" / ")}`);
  }
}
process.exit(0);