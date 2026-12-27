// Looks for the numbers that make a recipe sound most like the thing it's meant to be, as a model ear judges it.
//   node lab/search.mjs OUT/search NAME [--first=90] [--rounds=3] [--each=30] [--keep=6] [--from=FILE.json]
// It tries random numbers, then changes the best ones a little, over and over, and saves the best few as WAVs.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { RATE, TAU, clamp, level, round, peak, trim, add, blank, blend, drive, fall, filter, Filter, fold, make, mix, pair, place, rise, scale, seeded, shape, sum, swing, turning, wav, loudness } from "../tools/audio/dsp.mjs";
import { clunk, outdoors, thump } from "../tools/audio/parts.mjs";
import { along, throat } from "../tools/audio/voices.mjs";
import { ready } from "./ear_ready.mjs";
import { ready as speech } from "./speech_ready.mjs";
import { BRO, FU, bro, fu } from "./brofu.mjs";
import { ANSWER, BURN, answer, beam, burn, whole } from "./whole.mjs";

const [out, which, ...rest] = process.argv.slice(2);
const flag = (name, usual) => rest.find(a => a.startsWith(`--${name}=`))?.slice(name.length + 3) ?? usual;

const cow = {
  // [lowest, highest, 1 if it should be spread evenly by ratio]
  numbers: {
    hz: [85, 330, 1], up: [1.03, 1.5], down: [0.55, 1.05], peak: [0.12, 0.5], hold: [0.5, 0.8], long: [0.75, 1.25],
    f1a: [220, 420, 1], f1b: [380, 850, 1], f2a: [550, 1000, 1], f2b: [750, 1500, 1], f3: [1900, 3000, 1], q: [1.2, 5, 1], tilt: [0.2, 1.3],
    width: [0.03, 0.16, 1], jitter: [0.002, 0.03, 1], breath: [0.1, 0.9, 1], rough: [0, 0.6], growl: [0, 0.5], beat: [18, 60, 1],
    lips: [0.02, 0.22], shut: [0, 0.9], close: [0.55, 0.92], push: [1, 4, 1],
  },
  tags: ["Moo", "Cattle, bovinae"], says: ["a cow mooing", "a toy cow in a can that moos when it's turned over"],
  build(random, p) {
    const at = t => t / p.long, open = t => rise(at(t) - p.lips / p.long, 0.16) * (1 - p.shut * rise(at(t) - p.close, 1 - p.close));
    const pitch = along([[0, p.hz], [p.peak * p.long, p.hz * p.up], [p.hold * p.long, p.hz * (1 + (p.up - 1) * 0.8)], [p.long, p.hz * p.down]]);
    const growl = turning(), gain = t => rise(t, 0.03) * rise(p.long - t, 0.25) * (0.55 + 0.45 * open(t)) * (1 - p.growl * (0.5 + 0.5 * Math.sin(growl(p.beat))));
    const mouth = [[t => mix(p.f1a, p.f1b, open(t)), p.q, 1.2], [t => mix(p.f2a, p.f2b, open(t)), p.q * 1.3, 1.1], [p.f3, p.q * 1.6, 0.8 * p.tilt], [3700, 4, 0.5 * p.tilt]];
    return drive(throat(random, p.long, pitch, mouth, { gain, rough: t => p.rough * rise(at(t) - 0.5, 0.3), width: p.width, jitter: p.jitter, breath: p.breath }), p.push, 0.15);
  },
};

/** The same cow with the can turning over around it, as the prize will have it. */
const can = {
  // In a match it has a quarter of a second to say who it is, so this one may not mumble first.
  ...cow, soon: true, numbers: { ...cow.numbers, lips: [0.02, 0.15], long: [0.7, 1.0], shut: [0, 1], turn: [0.02, 0.12], knock: [0.15, 1], air: [0, 0.4] },
  build(random, p) {
    const moo = cow.build(random, p), both = pair(p.turn + p.long + 0.02);
    place(both, clunk(random, 540, { tau: 0.012, bright: 0.8 }), 0, p.knock, -0.5);
    blend(both, swing(moo, t => 0.6 * Math.cos(Math.PI * t / p.long)), p.turn, 1);
    const spin = turning(), air = new Filter();
    const over = make(0.22, t => {
      const s = t / 0.22, f = 150 * 2 ** (2.3 * Math.sin(Math.PI * s));
      return (Math.sin(spin(f)) * 0.9 + air.step(random.noise(), f * 4, 1.6).band * 1.1) * Math.sin(Math.PI * s) ** 1.4;
    });
    blend(both, swing(over, t => mix(-0.9, 0.9, t / 0.22)), 0, p.air);
    return outdoors(both, random, { gain: 0.12, near: 0.09, slaps: 4, bright: 3000, wash: 0.3, seconds: 0.4 });
  },
};

const saucer = {
  numbers: {
    long: [0.65, 1.0], top: [650, 1700, 1], low: [260, 520, 1], curve: [0.6, 2], hump: [0, 1], fast: [5, 14, 1], slow: [4, 11, 1], depth: [0.08, 0.4], second: [0, 0.7], fifth: [0.5, 0.8],
    engine: [0, 0.7], motor: [55, 110, 1], start: [0.004, 0.05, 1], thud: [0, 1], knock: [0, 1], steam: [0, 1], wet: [0.08, 0.26], tail: [0.35, 0.9],
  },
  tags: [], says: ["a flying saucer from a 1950s science fiction film", "a wobbling theremin, UFO sound effect", "a UFO coming down and landing"],
  build(random, p) {
    const both = pair(p.long + 0.42), steam = new Filter(), beat = turning();
    // `hump` lets it dip and rise once on its way down.
    const drop = t => p.top * (p.low / p.top) ** ((t / p.long) ** p.curve) * 2 ** (p.hump * 0.5 * Math.sin(TAU * t / p.long));
    const shiver = t => mix(p.fast, p.slow, t / p.long), swell = t => rise(t, p.start) * (0.8 + 0.2 * t / p.long) * rise(p.long - t, 0.04);
    const circle = t => Math.sin(TAU * (3.0 * t - 1.2 * t * t));
    const tone = (hz, late) => {
      const turn = turning(), under = turning(), wobble = turning();
      return make(p.long, t => {
        const sway = Math.sin(wobble(shiver(t)) + late), f = hz(t) * (1 + p.depth * sway), a = turn(f);
        return ((Math.sin(a + 0.35 * Math.sin(a)) + 0.24 * Math.sin(2 * a) + 0.1 * Math.sin(3 * a)) + 0.35 * Math.sin(under(f * 0.5))) * (0.8 + 0.2 * sway);
      });
    };
    blend(both, swing(shape(tone(drop, 0), swell), t => circle(t) * 0.85), 0, 0.8);
    blend(both, swing(shape(tone(t => drop(t) * p.fifth, Math.PI), swell), t => -circle(t) * 0.85), 0, p.second);
    place(both, drive(make(p.long, t => Math.sin(TAU * p.motor * t) * (0.6 + 0.4 * Math.sin(beat(shiver(t)))) * swell(t)), 2.4, 0.3), 0, p.engine);
    place(both, clunk(random, 415, { tau: 0.02, bright: 0.5 }), p.long, p.knock);
    place(both, thump(0.2, { floor: 70, drop: 120, sag: 20, hold: 0.01, tau: 0.04, push: 2 }), p.long, p.thud);
    place(both, make(0.36, t => steam.step(random.noise(), 4200 + 2500 * fall(t, 0.08), 0.8).band * rise(t, 0.012) * fall(t, 0.09)), p.long + 0.03, p.steam);
    return outdoors(both, random, { gain: p.wet, near: 0.11, slaps: 4, bright: 3000, wash: 0.3, seconds: p.tail });
  },
};

// Words are judged by which sounds of speech a recogniser finds in them.
const offer = {
  word: "bro", numbers: { hz: [105, 185, 1], up: [1.35, 2.1], long: [0.34, 0.5], ...BRO },
  build: (random, p) => bro(random, p, p.long, along([[0, p.hz * 0.92], [0.4 * p.long, p.hz], [0.65 * p.long, p.hz * mix(1, p.up, 0.35)], [p.long, p.hz * p.up]]), t => rise(p.long - t, 0.07)),
};
const shout = {
  word: "fu", numbers: { hz: [140, 330, 1], up: [1.05, 1.5], down: [0.55, 0.95], long: [0.24, 0.42], ...FU },
  build: (random, p) => fu(random, p, p.long, along([[0, p.hz], [0.25 * p.long, p.hz * p.up], [p.long, p.hz * p.down]]), t => rise(p.long - t, 0.45 * p.long)),
};

// The two halves of it with everything else on top. Moon's pair are big and Sun's are small.
const moon = { word: "bro", numbers: ANSWER, build: (random, p) => answer(random, 111, p), cost: stalls };
const sun = { word: "bro", numbers: ANSWER, build: (random, p) => answer(random, 167, p), cost: stalls };
/** Rivals have to hear it coming, so every tenth of a second should be 2 dB louder than the last, on small speakers. */
function stalls(x) {
  const high = new Filter(), crisp = new Filter(), step = RATE / 10, loud = [];
  for (let i = 0; i + step <= Math.round(0.5 * RATE); i += step) {
    let e = 1e-9;
    for (let k = i; k < i + step; k++) { const v = high.step(x[k], 300, 0.7).high; e += (v + 0.6 * crisp.step(v, 1500, 0.7).high) ** 2; }
    loud.push(10 * Math.log10(e / step));
  }
  return loud.slice(1).reduce((t, v, i) => t + Math.max(0, 2 - (v - loud[i])), 0);
}
const fire = { word: "fu", numbers: BURN, build: burn };

// The whole move at the game's levels, once from each side, with the same beam. The answers keep their mouths.
const AIR = ["burn", "late", "centre", "narrow", "shut", "bite", "air", "airq", "edge", "edges"], pick = keys => Object.fromEntries(keys.map(k => [`a_${k}`, ANSWER[k]]));
const finish = made => { const x = trim(made), gain = level(-14 - loudness(x)), most = 0.94 * level(4) / peak(...x); return x.map(c => round(scale(c, clamp(gain, 0, most)), 0.94)); };
const mono = sides => { const x = Float64Array.from(sides[0], (v, i) => (v + sides[1][i]) / 2), top = peak(x); return scale(x, 0.5 / top); };
// The seeds are the names of the clips, so the take that's tried here is the very one that ships.
const ANIMAL = { moon: "coyote", sun: "rooster" };
let mouths;
const move = {
  word: "brofu", numbers: {
    ...BURN, rays: [0.2, 0.6, 1], tone: [0.03, 0.16, 1], snap: [0.12, 0.6], blow: [0.6, 1.1], white: [5200, 10500, 1], late: [0.14, 0.36], ...pick(AIR), a_burn: [0.2, 0.8, 1], a_shut: [0.34, 0.43], a_bite: [0.35, 2, 1],
  },
  async judge(p, seed) {
    mouths ??= Object.fromEntries(["moon", "sun"].map(side => [side, JSON.parse(readFileSync(`lab/mouths/${side}.json`, "utf8"))]));
    const boom = finish(beam(seeded(`beam_${seed}`), p, 1.1)), got = [], sides = [];
    let cost = 0;
    for (const [side, hz] of [["moon", 111], ["sun", 167]]) {
      const says = { ...mouths[side], ...Object.fromEntries(AIR.map(k => [k, p[`a_${k}`]])) }, a = finish(answer(seeded(`answer_${ANIMAL[side]}_${seed}`), hz, says)), all = whole(a, boom, -3);
      cost += 0.175 * stalls(mono(a));
      got.push(await listen.move(listen.ready(mono(all), RATE)));
      sides.push(all);
    }
    // It has to go off at once, however slowly the chord opens.
    const loud = at => 10 * Math.log10(boom.reduce((t, s) => t + s.subarray(Math.round(at * RATE), Math.round((at + 0.1) * RATE)).reduce((e, v) => e + v * v, 0), 1e-9));
    const slow = Math.max(0, Math.max(...[0.1, 0.2, 0.3, 0.4].map(loud)) - loud(0) - 2);
    const worth = got.reduce((t, g) => t + 0.5 * Math.min(4, g.bro.odds) + Math.min(5, g.fu.odds) + 0.2 * Math.min(30, g.fit), 0) / 2;
    const mean = f => got.reduce((t, g) => t + f(g), 0) / 2;
    return {
      p, seed, good: +mean(g => g.fu.sure).toFixed(3), bad: +mean(g => g.fit).toFixed(1), late: +(cost + 0.35 * slow).toFixed(2), score: worth - cost - 0.35 * slow,
      labels: { moon: `${got[0].bro.best} | ${got[0].fu.best}`, sun: `${got[1].bro.best} | ${got[1].fu.best}` }, sides: [mono(sides[0]), mono(sides[1])],
    };
  },
};

/** One mouth for "Bro?" and for the "Bro." of somebody who was left hanging. */
const talk = (side, hz) => ({
  word: "bro", numbers: { up: [1.5, 2], long: [0.36, 0.44], ...BRO },
  async judge(p, seed) {
    const ask = bro(seeded(`offer_${side}_${seed}`), p, p.long, along([[0, hz * 0.92], [0.4 * p.long, hz], [0.65 * p.long, hz * mix(1, p.up, 0.35)], [p.long, hz * p.up]]), t => rise(p.long - t, 0.07));
    const down = along([[0, 1.4], [0.14, 1.66], [0.3, 1.5], [0.52, 1.08], [0.72, 0.76]]), sway = t => 1 + 0.03 * Math.sin(TAU * 5.4 * t) * rise(t - 0.28, 0.2);
    const sad = bro(seeded(`snub_${side}_${seed}`), p, 0.72, t => hz * down(t) * sway(t), t => mix(1, 0.6, t / 0.72) * rise(0.72 - t, 0.28)), got = [];
    for (const x of [ask, sad]) got.push(await listen.syllable(listen.ready(scale(x, 0.5 / peak(x)), RATE), "bro"));
    const mean = k => got.reduce((t, g) => t + g[k], 0) / 2, worth = got.reduce((t, g) => t + Math.min(6, g.odds) + 0.3 * Math.min(20, g.fit), 0) / 2;
    return { p, seed, good: +mean("sure").toFixed(3), bad: +mean("fit").toFixed(1), late: 0, score: worth, labels: { ask: got[0].best, sad: got[1].best }, sides: [ask, sad] };
  },
});
const talk_moon = talk("coyote", 105), talk_sun = talk("rooster", 158);

// --book=FILE.mjs brings recipes of its own. They can list their rivals in `others`, and `cuts`: how many seconds of it have to do as well.
const book = flag("book", ""), SOUND = (book ? (await import(pathToFileURL(resolve(book)))).default : { cow, can, saucer, offer, shout, moon, sun, fire, move, talk_moon, talk_sun })[which];
const listen = SOUND.word && await speech();
const { hear, means, spread, tags } = SOUND.word ? {} : await ready();
const others = SOUND.others ?? Object.entries(JSON.parse(readFileSync("lab/ear/words.json", "utf8"))).filter(([k]) => k !== { cow: "flip", can: "flip", saucer: "orbit" }[which]).flatMap(([, v]) => v);
const unit = v => { const n = Math.hypot(...v); return v.map(x => x / n); };
const mine = SOUND.word ? [] : await Promise.all(SOUND.says.map(async s => unit([...await means(s)]))), theirs = [];
if (!SOUND.word) for (const s of others) theirs.push(unit([...await means(s)]));
const like = (a, b) => a.reduce((t, x, i) => t + x * b[i], 0);

/** A lucky seed can make up for a bad mouth, so with --seeds=2 every one has to say it twice. */
async function score(p, seed) {
  const tries = [];
  for (let i = 0; i < +flag("seeds", 1); i++) tries.push(await once(p, seed + i));
  if (tries.length === 1) return tries[0];
  const best = tries.reduce((a, b) => b.score > a.score ? b : a), mean = k => +(tries.reduce((t, r) => t + r[k], 0) / tries.length).toFixed(3);
  return { ...best, good: mean("good"), bad: mean("bad"), score: mean("score") };
}

async function once(p, seed) {
  if (SOUND.judge) return SOUND.judge(p, seed, listen);
  const made = SOUND.build(seeded(`search ${seed}`), p), sides = Array.isArray(made) ? made : [made];
  const x = Float64Array.from(sides[0], (v, i) => sides.reduce((t, s) => t + s[i], 0) / sides.length);
  const top = x.reduce((t, v) => Math.max(t, Math.abs(v)), 1e-9);
  for (let i = 0; i < x.length; i++) x[i] *= 0.5 / top;
  if (listen) {
    const got = SOUND.phrase ? await listen.phrase(listen.ready(x, RATE), SOUND.phrase.right, SOUND.phrase.wrong) : await listen.syllable(listen.ready(x, RATE), SOUND.word);
    const late = SOUND.cost ? SOUND.cost(x) : 0;
    return { p, seed, good: +got.sure.toFixed(3), bad: +got.fit.toFixed(1), labels: { best: got.best, free: got.free }, late: +late.toFixed(1), score: Math.min(6, got.odds) + 0.3 * Math.min(20, got.fit) - 0.35 * late, sides };
  }
  if (SOUND.cuts) {
    const got = [];
    for (const cut of SOUND.cuts) got.push(await verdict(p, seed, x.slice(0, Math.round(cut * RATE)).map((v, i, all) => v * rise((all.length - i) / RATE, 0.05)), sides));
    const mean = k => got.reduce((t, g) => t + g[k], 0) / got.length;
    return { ...got.at(-1), good: +mean("good").toFixed(3), bad: +mean("bad").toFixed(3), late: 0, score: mean("score"), labels: Object.fromEntries(got.map((g, i) => [`${SOUND.cuts[i]} s`, Object.values(g.labels)[0]])) };
  }
  return verdict(p, seed, x, sides);
}

async function verdict(p, seed, x, sides) {
  const loop = spread(x, RATE, Math.max(1.3, x.length / RATE + 0.35)), heard = unit([...await hear(loop, RATE)]);
  const good = Math.max(...mine.map(v => like(heard, v))), bad = Math.max(...theirs.map(v => like(heard, v)));
  const labels = SOUND.tags.length ? Object.fromEntries((await tags(loop, RATE)).filter(([n]) => SOUND.tags.includes(n)).map(([n, v]) => [n, +v.toFixed(4)])) : {};
  const logit = Object.values(labels).reduce((t, v) => t + Math.log(v / (1 - v)), 0) / (SOUND.tags.length || 1);
  // How far its start, from 0.1 to 0.25 s, is below its loudest tenth of a second. Up to 5 dB costs nothing.
  let late = 0;
  if (SOUND.soon) {
    const power = (a, b) => { let t = 0; for (let i = Math.round(a * RATE); i < Math.round(b * RATE); i++) t += (x[i] ?? 0) ** 2; return t / (b - a); };
    let most = 1e-9;
    for (let a = 0; a < x.length / RATE - 0.1; a += 0.02) most = Math.max(most, power(a, a + 0.1));
    late = Math.max(0, 10 * Math.log10(most / Math.max(1e-9, power(0.1, 0.25))) - 5);
  }
  // A tenth of likeness to the sentence counts as much as a tenfold rise in the odds of the label.
  return { p, seed, good: +good.toFixed(3), bad: +bad.toFixed(3), labels, late: +late.toFixed(1), score: 23 * (good + 0.5 * (good - bad)) + (SOUND.tags.length ? logit : 0) - 0.4 * late, sides };
}

const luck = seeded(`search ${which} ${flag("luck", "1")}`), keys = Object.entries(SOUND.numbers);
const anywhere = () => Object.fromEntries(keys.map(([k, [a, b, even]]) => [k, even ? a * (b / a) ** luck() : mix(a, b, luck())]));
const near = (p, far) => Object.fromEntries(keys.map(([k, [a, b, even]]) => {
  const step = far * (luck() + luck() + luck() - 1.5) * 1.4, was = p[k] ?? (a + b) / 2;
  const v = even ? was * (b / a) ** step : was + (b - a) * step;
  return [k, Math.min(b, Math.max(a, luck() < 0.35 ? was : v))];
}));
const tidy = p => Object.fromEntries(Object.entries(p).map(([k, v]) => [k, +v.toPrecision(3)]));
let best = [], count = 0;
const keep = +flag("keep", 6), began = Date.now();
function save() {
  mkdirSync(out, { recursive: true });
  if (SOUND.names) best.slice(0, keep).forEach((b, i) => writeFileSync(`${out}/${which}_${i + 1}.wav`, wav([Float64Array.from(b.sides.flatMap(x => [...scale(x, 0.7 / peak(x)), ...blank(0.35)]))])));
  else best.slice(0, keep).forEach((b, i) => writeFileSync(`${out}/${which}_${i + 1}.wav`, wav(b.sides.map(s => scale(s, 0.7 / Math.max(...b.sides.map(q => q.reduce((t, v) => Math.max(t, Math.abs(v)), 1e-9))))))));
  writeFileSync(`${out}/${which}.json`, JSON.stringify(best.slice(0, 20).map(({ sides, p, ...b }) => ({ ...b, p: tidy(p) }))));
}
const attempt = async rough => { const p = tidy(rough); best.push(await score(p, 1)); count++; best = best.sort((a, b) => b.score - a.score).slice(0, 40); };
const from = flag("from", "");
if (which === "move") for (const row of JSON.parse(readFileSync("lab/mouths/fire.json", "utf8"))) {
  const { moon: m } = Object.fromEntries([["moon", JSON.parse(readFileSync("lab/mouths/moon.json", "utf8"))]]);
  for (const far of [0, 0.1, 0.2]) await attempt(near({ ...row.p, ...Object.fromEntries(AIR.map(k => [`a_${k}`, m[k]])) }, far));
}
if (from) for (const row of JSON.parse(readFileSync(from, "utf8"))) await attempt(near(row.p, 0));
for (let i = 0; i < +flag("first", 90); i++) await attempt(anywhere());
for (let r = 0; r < +flag("rounds", 3); r++) {
  console.log(`${count} tried in ${((Date.now() - began) / 1000).toFixed(0)} s; best ${best[0].score.toFixed(2)}: ${JSON.stringify(best[0].labels)} ${best[0].good} against ${best[0].bad}`);
  const parents = best.slice(0, 8);
  for (let i = 0; i < +flag("each", 30); i++) await attempt(near(parents[i % parents.length].p, 0.3 / (r + 1)));
  save(); // So that a job that runs out of time still has something to show.
}
best.slice(0, keep).forEach((b, i) => {
  console.log(`#${i + 1} ${b.score.toFixed(2)} ${JSON.stringify(b.labels)} says ${b.good}, others ${b.bad}, late ${b.late} ${JSON.stringify(tidy(b.p))}`);
});
save();
const NAMES = SOUND.names ?? (which === "move" ? ["moon", "sun"] : which.startsWith("talk") ? ["Bro?", "Bro."] : SOUND.phrase ? [SOUND.word] : []);
for (let i = 0; i < Math.min(keep, 5); i++) for (const [k, side] of NAMES.entries()) {
  const x = best[i].sides[k];
  console.log(`#${i + 1} ${side}: the other one writes "${await listen.written(listen.ready(x, RATE))}" and "${await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 }))}"`);
}
