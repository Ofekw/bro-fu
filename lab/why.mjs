// What garbles a line? Tries every line with and without its extras and with other timings: node lab/why.mjs OUT/why [WHO…]
import { mkdirSync, writeFileSync } from "node:fs";
import { Filter, RATE, add, blank, fall, make, mix, peak, rise, scale, seeded, shape, sum, tape, turning, wav } from "../tools/audio/dsp.mjs";
import { clunk } from "../tools/audio/parts.mjs";
import { along } from "../tools/audio/voices.mjs";
import { bro } from "../tools/audio/sfx/brofu.mjs";
import { MOUTHS, accepts, asks, pounds, radio, reports, servo, shrug, squelch, states } from "../tools/audio/sfx/bros.mjs";
import { ready } from "./speech_ready.mjs";

const { chosen, brotocol, broblem, bro800 } = MOUTHS;
const long = x => x.length / RATE;
const even = (sound, to = 0.7) => scale(sound, to / Math.max(1e-9, peak(sound)));

/** The policeman's word with whatever stands around it. */
function framed(random, k, { who = brotocol, asking = false, motor = 0, before = 0, after = 0, gap = 0.004, lead = 0.06, clicks = 0 }) {
  const word = radio((asking ? asks : states)(random, who, k)), move = motor ? [0.1, 0.12, 0.09][k] : 0, from = move + lead, out = blank(from + long(word) + gap + 0.14);
  if (motor) add(out, servo(random, move, [760, 690, 840][k], [1.25, 0.8, 1.15][k]), 0, motor);
  if (before) add(out, squelch(random, 0.05), from - 0.045, before);
  add(out, word, from);
  if (after) add(out, squelch(random, 0.085, 1700), from + long(word) + gap, after);
  if (clicks) add(out, clunk(random, 1500, { tau: 0.005, bright: 0.9 }), from + long(word) + gap, clicks);
  return out;
}

const calm = (random, { from = 1, to = 0.94, hump = 0, seconds = 0.5, down = 1 }) => bro(random, chosen, seconds,
  t => chosen.hz * mix(from, from * to, t / seconds) * (1 + hump * Math.exp(-(((t - 0.13) / 0.07) ** 2))), t => mix(1, down, t / seconds) * rise(seconds - t, 0.2));

function slow(random, { top = 1.1, keep = 0.26, end = 0.42, seconds = 1.3, last = true, air = 0.35 }) {
  const speed = along([[0, 1], [keep, 1], [keep + 0.4, 0.62], [seconds, end]]), out = blank(seconds + 0.24 + 0.5), beat = turning(), filter = new Filter();
  let heard = 0;
  for (let t = 0; t < seconds; t += 0.01) heard += 0.01 * speed(t);
  const word = bro(random, chosen, heard + 0.02, t => chosen.hz * top * mix(1, 0.97, t), () => 1);
  add(out, even(shape(tape(word, speed, seconds), t => rise(seconds - t, 0.12))));
  if (air) add(out, make(seconds, t => filter.step(random.noise(), 260 + 1500 * speed(t) ** 2, 1.2).band * (0.5 - 0.5 * Math.cos(beat(1.5 + 8 * (speed(t) - 0.42) / 0.58))) ** 1.6 * rise(t - keep, 0.2) * rise(seconds - t, 0.08)), 0, air);
  return last ? add(out, even(shrug(random, chosen, 1)), seconds + 0.24) : out;
}

function cries(random, { word = 0.34, high = 1.9, rate = 0.17, sobs = 3, lift = 1, puff = 0.4 }) {
  const starts = Array.from({ length: sobs }, (_, i) => word + 0.05 + i * rate), end = word + 0.05 + sobs * rate + 0.3, breath = new Filter(), wide = new Filter();
  const points = [[0, 0.85], [0.1, 1.05 * lift], [word - 0.05, 1.15 * lift], [word, 0.95 * high]];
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

const asked = {
  brotocol: {
    "word": r => framed(r, 0, {}), "word 2": r => framed(r, 1, {}), "word 3": r => framed(r, 2, {}),
    "+after": r => framed(r, 0, { after: 0.42 }), "+after later": r => framed(r, 0, { after: 0.42, gap: 0.06 }), "+after later soft": r => framed(r, 0, { after: 0.25, gap: 0.06 }),
    "+click": r => framed(r, 0, { clicks: 0.6, gap: 0.03 }), "+before": r => framed(r, 0, { before: 0.3 }),
    "+motor": r => framed(r, 0, { motor: 0.8 }), "+motor early": r => framed(r, 0, { motor: 0.8, lead: 0.12 }), "+motor loud early": r => framed(r, 0, { motor: 1.7, lead: 0.12 }),
    "as now": r => framed(r, 0, { motor: 0.8, before: 0.3, after: 0.42 }),
    "new": r => framed(r, 0, { motor: 1.7, lead: 0.12, after: 0.3, gap: 0.06 }), "new 2": r => framed(r, 1, { motor: 1.7, lead: 0.12, after: 0.3, gap: 0.06 }), "new 3": r => framed(r, 2, { motor: 1.7, lead: 0.12, after: 0.3, gap: 0.06 }),
    "pop 2": r => framed(r, 0, { who: { ...brotocol, pop: 0.55 } }), "pop 4": r => framed(r, 0, { who: { ...brotocol, pop: 1.1 } }),
    "ask": r => framed(r, 0, { asking: true }), "ask +after later": r => framed(r, 0, { asking: true, after: 0.3, gap: 0.06 }), "ask 2": r => framed(r, 1, { asking: true }),
  },
  chosen: {
    "as now": r => accepts(r, chosen, 0), "flat 1": r => calm(r, {}), "flat 1 falling": r => calm(r, { to: 0.8 }), "flat .95": r => calm(r, { from: 0.95 }), "hump": r => calm(r, { hump: 0.08 }),
    "hump .95": r => calm(r, { from: 0.95, hump: 0.08 }), "hump falling": r => calm(r, { hump: 0.08, to: 0.75, down: 0.7 }), "hump .95 long": r => calm(r, { from: 0.95, hump: 0.08, seconds: 0.6, to: 0.8, down: 0.7 }),
    "short": r => calm(r, { hump: 0.05, seconds: 0.4, to: 0.85 }), "low hump": r => calm(r, { from: 0.88, hump: 0.1, to: 0.8, down: 0.7 }),
    "win": r => slow(r, {}), "win alone": r => slow(r, { last: false }), "win no air": r => slow(r, { last: false, air: 0 }), "win keep .35": r => slow(r, { last: false, keep: 0.35 }), "win keep .35 low": r => slow(r, { last: false, keep: 0.35, top: 1 }),
    "win high": r => slow(r, { last: false, top: 1.3 }), "win end .6": r => slow(r, { last: false, end: 0.6 }), "win keep .45": r => slow(r, { last: false, keep: 0.45, end: 0.36 }),
  },
  broblem: {
    "cries": r => cries(r, {}), "cries longer": r => cries(r, { word: 0.42 }), "cries lower": r => cries(r, { high: 1.5 }), "cries longer lower": r => cries(r, { word: 0.42, high: 1.5 }), "cries slow": r => cries(r, { word: 0.42, high: 1.6, rate: 0.22 }),
    "cries two": r => cries(r, { word: 0.42, high: 1.7, sobs: 2, rate: 0.21 }), "cries five": r => cries(r, { word: 0.42, high: 1.6, sobs: 5, rate: 0.13 }), "cries soft": r => cries(r, { word: 0.42, high: 1.6, puff: 0.2 }),
    "cries lift": r => cries(r, { word: 0.42, high: 1.9, lift: 1.25 }), "chest": r => pounds(r, broblem),
  },
  bro800: Object.fromEntries([82.41, 87.31, 92.5, 98.1, 103.83, 110].flatMap(hz => [[`${hz} Hz`, r => reports(r, { ...bro800, hz })], [`${hz} Hz short`, r => reports(r, { ...bro800, hz }, 0.34)]])),
};

const [out, ...only] = process.argv.slice(2), listen = await ready();
mkdirSync(out, { recursive: true });
for (const [who, lines] of Object.entries(asked)) {
  if (only.length && !only.includes(who)) continue;
  for (const [name, make] of Object.entries(lines)) {
    const rows = [];
    for (const seed of [1, 2, 3]) {
      const raw = make(seeded(`why ${who} ${seed}`)), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
      rows.push([got, await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 0.5, after: 2 }))]);
      if (seed === 1) writeFileSync(`${out}/${who}_${name.replace(/[^\w.]+/g, "-")}.wav`, wav([x]));
    }
    const said = rows.flatMap(r => r.slice(1)).map(s => s.trim().slice(0, 24)), right = said.filter(s => /^bro+\W*$|^bro\W+(oh|bro)/i.test(s)).length;
    console.log(`${who.padEnd(9)} ${name.padEnd(20)} ${right}/6 "Bro"  ${rows.map(([g]) => `${(100 * g.sure).toFixed(0)}%`).join(" ").padEnd(12)} fits ${rows.map(([g]) => g.fit.toFixed(0)).join(" ").padEnd(9)} | ${rows[0][0].best.slice(0, 40).padEnd(40)} | ${said.join(" / ")}`);
  }
}
process.exit(0);