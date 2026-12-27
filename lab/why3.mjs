// Third round: which way of saying it is understood every time? node lab/why3.mjs OUT/why [WHO…]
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

/** `before` and `after`: which joints move, as [when from the start or after the word, how long, how high, where to, how loud]. */
function looks(random, k, { before = [], after = [], under = 0, up = 1, closing = 0 }) {
  const word = radio(asks(random, brotocol, k)), from = before.length ? Math.max(...before.map(([at, s]) => at + s)) + 0.12 : 0, said = from + long(word), out = blank(said + 0.95);
  if (under) add(out, squelch(random, 0.07), 0, under);
  for (const [at, s, hz, to, loud] of before) add(out, servo(random, s, hz, to), at, loud);
  add(out, word, from);
  for (const [at, s, hz, to, loud] of after) add(out, servo(random, s, hz, to), said + at, loud);
  if (closing) add(out, squelch(random, 0.085, 1700), said + 0.14, closing);
  return out.slice(0, Math.round((said + 0.14 + Math.max(0.1, ...after.map(([at, s]) => at + s))) * RATE));
}

/** The shrug's own melody, lower and flatter: "Bro." */
function accepts(random, k, { from = 0.9, flat = 1, seconds = [0.5, 0.58][k], who = chosen, ends = 0.86 }) {
  const pitch = along([[0, 0.95 * from], [0.13, (1 + 0.06 * flat) * from], [0.45 * seconds, 0.96 * from], [seconds, ends * from]]);
  return bro(random, who, seconds, t => who.hz * pitch(t), t => mix(1, 0.7, t / seconds) * rise(seconds - t, 0.2));
}

const two = (who, name, fn) => [0, 1].map(k => [`${name} ${k + 1}`, `says_${who}_robbed_${k + 1}`, r => fn(r, k)]);
const L = [0, 0.11, 700, 1.3], R = [0, 0.14, 910, 0.72], at = ([, ...rest], t, loud = 1.4) => [t, ...rest, loud];
const asked = {
  brotocol: [
    ...two("brotocol", "look ask", (r, k) => looks(r, k, { before: [at(L, 0)], under: 0.4 })), ...two("brotocol", "look ask close", (r, k) => looks(r, k, { before: [at(L, 0)], under: 0.4, closing: 0.3 })),
    ...two("brotocol", "look ask look", (r, k) => looks(r, k, { before: [at(L, 0)], after: [at(R, 0.3, 1.2)], under: 0.4 })), ...two("brotocol", "look ask look late", (r, k) => looks(r, k, { before: [at(L, 0)], after: [at(R, 0.45, 1.2)], under: 0.4 })),
    ...two("brotocol", "look look ask", (r, k) => looks(r, k, { before: [at(L, 0), at(R, 0.26)], under: 0.4 })), ...two("brotocol", "look look ask dry", (r, k) => looks(r, k, { before: [at(L, 0), at(R, 0.26)] })),
    ...two("brotocol", "ask look", (r, k) => looks(r, k, { after: [at(R, 0.35, 1.2)] })), ...two("brotocol", "ask look look", (r, k) => looks(r, k, { after: [at(L, 0.2, 1), at(R, 0.46, 1)] })),
  ],
  chosen: [
    ["r2 1 .5", 1, 0.5, 1, 0.86], ["r2 1 .44", 1, 0.44, 1, 0.86], ["r2 .95 .5", 0.95, 0.5, 1, 0.8], ["r2 1.05 .5", 1.05, 0.5, 1, 0.86], ["r2 1 .5 flat", 1, 0.5, 0.4, 0.9], ["r2 1 .5 hump", 1, 0.5, 1.6, 0.8],
    ["r2 .95 .44", 0.95, 0.44, 1, 0.76], ["r2 1.05 .46", 1.05, 0.46, 1.2, 0.76],
  ].map(([name, from, seconds, flat, ends]) => [name, "says_chosen_robbed_2", r => accepts(r, 0, { from, seconds: [seconds], flat, ends })]),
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