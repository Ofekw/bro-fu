// Plays a timetable or a recorded match's events through the clips without Godot, for tuning levels while it can't run.
// It repeats the rules of game/sound.gd, so believe a real recording over this one.
//   node mixdown.mjs OUT EVENTS.json --clips=FOLDER,FOLDER [--music=MUSIC.wav [--music-gain=2]] [--set=cue:-9,cue:-4] [--mute=cue,cue] [--only=group,group]
// EVENTS is a plan from plans.mjs or an events.json from record.py. OUT gets sound.wav, events.json and cues.json, which
// lists every cue that sounded, with its time, level and place.
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { read, seeded, wav } from "file:///C:/Users/ofekw/.copilot/repos/copilot-worktrees/bro-fu/ofekw-fictional-invention/tools/audio/dsp.mjs";

const REPO = process.env.REPO || "C:/Users/ofekw/.copilot/repos/copilot-worktrees/bro-fu/ofekw-fictional-invention", RATE = 48000, TICK = 1 / 60;
const [out, source, ...rest] = process.argv.slice(2);
const opt = Object.fromEntries(rest.map(a => { const [k, ...v] = a.slice(2).split("="); return [k, v.join("=") || true]; }));

export function readWav(path) {
  const file = readFileSync(path);
  let at = 12, format, data;
  while (at < file.length - 8) {
    const id = file.toString("latin1", at, at + 4), size = file.readUInt32LE(at + 4);
    if (id === "fmt ") format = { kind: file.readUInt16LE(at + 8), channels: file.readUInt16LE(at + 10), rate: file.readUInt32LE(at + 12), bits: file.readUInt16LE(at + 22) };
    if (id === "data") data = file.subarray(at + 8, Math.min(file.length, at + 8 + size));
    at += 8 + size + (size & 1);
  }
  const width = format.bits / 8, count = Math.floor(data.length / width / format.channels);
  const channels = Array.from({ length: format.channels }, () => new Float64Array(count));
  for (let i = 0; i < count; i++) for (let c = 0; c < format.channels; c++) {
    const p = (i * format.channels + c) * width;
    channels[c][i] = format.kind === 3 ? data.readFloatLE(p) : format.bits === 16 ? data.readInt16LE(p) / 32768 : data.readInt32LE(p) / 2147483648;
  }
  return { rate: format.rate, channels };
}

const code = readFileSync(`${REPO}/game/sound.gd`, "utf8");
const PLACED = +code.match(/const PLACED_DB := ([\d.]+)/)[1]; // What sound.gd adds for having the sound somewhere
const WIDE = +code.match(/panning_strength = ([\d.]+)/)[1] / 4; // Godot halves it twice: once for its own setting, once for good.
//
const MIX = Object.fromEntries([...code.matchAll(/^\t&"(\w+)": \[&"(\w+)", (-?[\d.]+), ([\d.]+)\]/gm)].map(([, cue, group, db, stray]) => [cue, [group, +db, +stray]]));
const VOICES = Object.fromEntries([...code.slice(code.indexOf("const VOICES"), code.indexOf("# Who each side is")).matchAll(/&"(\w+)": (\d+)/g)].map(([, group, n]) => [group, +n]));
for (const change of (opt.set || "").split(",").filter(Boolean)) {
  const [cue, db] = change.split(":");
  MIX[cue] = [...(MIX[cue] ?? MIX[cue.split("_")[0]])];
  MIX[cue][1] = +db;
}
for (const one of (opt.new || "").split(",").filter(Boolean)) { // --new=cue:group:-5, for a sound the game doesn't have yet
  const [cue, group, db] = one.split(":");
  MIX[cue] = [group, +db, 0];
  VOICES[group] ??= 4;
}
const mute = new Set((opt.mute || "").split(",").filter(Boolean)), only = opt.only ? new Set(opt.only.split(",")) : null;
const groupOf = cue => (MIX[cue] ?? MIX[cue.split("_")[0]])[0];

const takes = {}, clips = {};
for (const folder of opt.clips.split(",")) for (const file of readdirSync(folder)) {
  const [, cue, take] = file.match(/^(\w+)_(\d+)\.wav$/) ?? [];
  if (cue) { (takes[cue] ??= {})[take] = `${folder}/${file}`; }
}
const has = cue => takes[cue] !== undefined;

// Every cue has its own luck, so one side having a cue more doesn't change the takes of the others.
const lucks = {}, luck = cue => lucks[cue] ??= seeded(cue), packs = {};
function deal(cue) {
  const ids = Object.keys(takes[cue]);
  let pack = packs[cue] ??= [];
  if (pack.length <= 1 && ids.length > 1) {
    const fresh = ids.filter(id => !pack.includes(id));
    for (let i = fresh.length - 1; i > 0; i--) { const j = Math.floor(luck(cue)() * (i + 1)); [fresh[i], fresh[j]] = [fresh[j], fresh[i]]; }
    pack = packs[cue] = [...fresh, ...pack];
  }
  const path = takes[cue][ids.length > 1 ? pack.pop() : ids[0]];
  return clips[path] ??= readWav(path);
}

// --- What game/sound.gd does with an event ---
const FAMILIES = ["temp", "spin", "hype", "comet", "skip", "buzz", "cash", "orbit", "lag"], EFFECTS = ["push", "pull", "lift", "frost", "haste"];
const WORLDS = [null, "float", "heavy", "flip", "rush", "slow", "swing"], ANIMALS = ["coyote", "rooster", "donkey", "goat"];
const FOURTH = 1.335, TONE = 1.122, SCALE = [1, 1.122, 1.26, 1.498, 1.682];
const family = power => power ? 1 + (power - 1) % 8 : 0, pattern = power => Math.floor((Math.max(0, power - 1) % 48) / 8), effect = power => Math.floor(Math.max(0, power - 1) / 48);
const named = (kind, name) => has(`${kind}_${name}`) ? `${kind}_${name}` : null;

const queue = []; // { cue, tick, at, lift, pitch }
const soon = (cue, tick, at, lift = 0, pitch = 1, wait = 0) => { if (cue && has(cue)) queue.push({ cue, tick: tick + Math.ceil(wait / TICK - 0.06), at, lift, pitch }); };
const drop = (kind, tick) => { for (let i = queue.length - 1; i >= 0; i--) if (queue[i].cue.startsWith(kind) && queue[i].tick >= tick) { queue.splice(i, 1); return; } };

// --first plays guns by the rules of the first round: a quick fan, a second shot a fourth lower instead of the one that's played backwards, and
// tags on the same tick, 4 dB quieter, and held-back shots 3 dB quieter.
const FIRST = opt.first !== undefined, FAN = FIRST ? 1 : 3, TAG = FIRST ? 0 : 0.08;
if (FIRST) MIX.tag[1] = -14;
const AGAIN = +(opt.again ?? (FIRST ? -3 : 0)); // Shots that are held back.
function shoot(power, tick, at) {
  const voice = named("shot", FAMILIES[family(power)]), bend = [1, 1, 1, 1 / FOURTH, FOURTH][effect(power)];
  const shot = (cue, lift = 0, pitch = 1, wait = 0) => soon(cue, tick, at, lift, pitch * (power ? bend : 1), wait);
  if (!power) return shot(voice);
  switch (pattern(power)) {
    case 0: shot(voice, 2, 1 / TONE); shot("shot_heavy"); break;
    case 1: for (let i = 0; i < 3; i++) shot(voice, -2, FOURTH ** (i - 1), i * FAN * TICK); break;
    case 3: shot(voice); if (FIRST) shot(voice, -2, 1 / FOURTH, 2 * TICK); else shot(named("back", FAMILIES[family(power)])); break;
    default: shot(voice, 1.5); // The held-back shots. Before 4343206 the game didn't say when they leave.
      if (!says("volley")) for (const wait of { 2: [0.37], 4: [0.21, 0.51], 5: [0.16] }[pattern(power)]) shot(voice, AGAIN, 1, wait);
  }
  shot(named("tag", EFFECTS[effect(power)]), 0, 1, TAG + (!FIRST && pattern(power) === 1 ? 2 * FAN * TICK : 0));
}

const source_ = JSON.parse(readFileSync(source, "utf8"));
const bench = !Array.isArray(source_);
const says = kind => events.some(e => e.kind === kind);
const events = bench ? source_.cues.map(c => ({ actor: 0, target: 1, value: 0, ...c, frame: c.tick })) : source_;
let world = 0, crowd = {};
const struck = {}, late = {}, side = id => id % 2;
for (const [i, e] of events.entries()) {
  const { kind, frame: t, at = [640, 360], value = 0, actor, target } = e, middle = [640, 360];
  if (e.cue) { queue.push({ cue: e.cue, tick: t, at, lift: e.lift ?? 0, pitch: e.pitch ?? 1, holds: e.holds }); continue; }
  switch (kind) {
    case "teeth": case "spikes": case "warning": soon(kind, t, middle); break;
    case "pickup": drop("gong", t); soon(named("suit", FAMILIES[family(value)]), t, at); break;
    case "gong":
      soon(value ? "gong_world" : "gong_suit", t, at, 0, 1, 0.06);
      soon("swell", t - (value ? 72 : 48), at, 0, value ? 1 : 1.498);
      break;
    case "ammo": for (let n = 0; n < value; n++) soon("ammo_shell", t, at, 0, 1 + 0.07 * n, n * 0.075); soon("ammo_full", t, at, 0, 1, value * 0.075); break;
    case "omen": drop("gong", t); if (value) soon(named("omen", WORLDS[value]), t, middle); break;
    case "world":
      drop("gong", t);
      if (value) { world = value; soon(named("world", WORLDS[value]), t, middle); } else soon(named("end", WORLDS[world]), t - 30, middle);
      break;
    case "turned": soon(named("turned", WORLDS[world]), t, middle); break;
    case "cast": late[actor] = 0; shoot(value, t, at); break;
    case "comeback": case "burst": case "bounce": case "catch": soon(named(kind, FAMILIES[family(value)]), t, at, 0, value ? [1, 1, 1, 1 / FOURTH, FOURTH][effect(value)] : 1); break;
    case "empty": soon("shot_empty", t, at); break;
    case "rescue": soon(value ? "rescue_air" : "rescue", t, at); break;
    case "whack": soon(value ? "whack" : "whack_burst", t, at, 0, value === 1 ? SCALE[1] : 1); if (!bench) soon("ammo_shell", t, at, 0, 1.07, 0.16); break;
    case "pop": soon("pop", t, at, 0, 1, bench ? 0 : 0.08); break;
    case "volley": // A stack climbs, and a pincer's shot from the far side is the answer.
      late[actor] = (late[actor] ?? 0) + 1;
      soon(named("shot", FAMILIES[family(value)]), t, at, AGAIN, [1, 1, 1, 1 / FOURTH, FOURTH][effect(value)] * ({ 4: FOURTH ** late[actor], 5: 1.498 }[pattern(value)] ?? 1));
      break;
    case "absorb": soon("guard", t, at); break;
    case "perfect": drop("guard", t); soon("perfect", t, at); break;
    case "cover": soon("knock", t, at); break;
    case "dig": drop("knock", t); soon(value < 31 ? "dig_small" : value > 45 ? "dig_big" : "dig_usual", t, at, Math.log2(value / 28), Math.min(1, 58 / value)); break;
    case "hit": soon("break", t, at); break;
    case "ko":
      (crowd[t] ??= []).push(at);
      if (!bench) soon(named("how", FAMILIES[family(value)]), t, at, 0, 1, 0.14);
      if (!bench && actor >= 0 && side(actor) !== side(target)) { if (t - (struck[side(actor)] ?? -99) <= 30) soon("five", t, middle, 0, 1, 0.34); struck[side(actor)] = t; }
      break;
    case "go": soon("go", t, middle); if (!bench) soon("count", t - 36, middle); break;
    case "result": soon(actor < 0 ? "win_none" : `win_${ANIMALS[actor]}`, t, middle, 0, 1, 0.64); break;
    case "done": soon("done", t, middle); [0, 0.18, 0.33].forEach((wait, n) => soon(`win_${ANIMALS[actor]}`, t, middle, 0, [1, 1.26, 0.84][n], 1.143 + wait)); break;
    default: soon(kind, t, at);
  }
}
for (const [t, spots] of Object.entries(crowd)) {
  const more = Math.log2(spots.length);
  queue.push({ cue: "ko_blow", tick: +t, at: [640, 360], lift: more, pitch: 1, alone: true });
  for (const at of spots) queue.push({ cue: "ko_burst", tick: +t, at, lift: -2 * more, pitch: 1, alone: true });
  if (!bench) [0.55, 0.7, 0.9].forEach((wait, n) => queue.push({ cue: "ko_chunk", tick: +t + Math.round(wait * 60), at: spots[0], lift: -3 * n, pitch: 1, alone: true }));
}

// Cues of a kind that fall on one tick share a voice between them.
const shared = new Map();
for (const q of queue) {
  const key = q.alone ? Symbol() : `${q.tick} ${q.cue}`;
  const now = shared.get(key);
  if (now) now.push(q); else shared.set(key, [q]);
}
const played = [...shared.values()].map(group => {
  const loudest = group.reduce((a, b) => b.lift > a.lift ? b : a);
  return { ...loudest, at: [0, 1].map(k => group.reduce((sum, q) => sum + q.at[k], 0) / group.length), lift: loudest.lift + (groupOf(loudest.cue) === "move" ? 0 : Math.log2(group.length)) };
}).filter(q => !mute.has(q.cue) && !mute.has(q.cue.split("_")[0]) && (!only || only.has(groupOf(q.cue)))).sort((a, b) => a.tick - b.tick);
// Different guns that go off on one tick make room for each other.
const guns = {};
for (const q of played) if (groupOf(q.cue) === "shot") (guns[q.tick] ??= []).push(q);
for (const together of Object.values(guns)) for (const q of together) q.lift -= 1.5 * Math.log2(together.length);

const music = opt.music ? readWav(opt.music).channels : null;
const seconds = music ? music[0].length / RATE : (source_.ticks ?? played.at(-1).tick + 120) / 60;
const left = new Float64Array(Math.round(seconds * RATE)), right = new Float64Array(left.length);
const busy = {}, cues = [];
for (const q of played) {
  const [group, db, stray] = MIX[q.cue] ?? MIX[q.cue.split("_")[0]], clip = deal(q.cue);
  const from = Math.round(q.tick * TICK * RATE), step = q.pitch * (1 - stray + 2 * stray * luck(q.cue)()) * clip.rate / RATE;
  const pan = Math.min(1, Math.max(0, 0.5 + (q.at[0] / 1280 - 0.5) * WIDE)), gain = 10 ** ((db + q.lift + PLACED) / 20);
  const [a, b] = [clip.channels[0], clip.channels.at(-1)], count = Math.ceil(a.length / step);
  const voices = busy[group] ??= Array.from({ length: VOICES[group] }, () => ({ end: -1, start: -1 }));
  const voice = voices.find(v => v.end <= from) ?? voices.reduce((x, y) => y.start < x.start ? y : x);
  if (voice.end > from) voice.cue.cut = +((voice.end - from) / RATE).toFixed(2), voice.stop.at = from;
  const stop = { at: Infinity }, entry = { cue: q.cue, tick: q.tick, db: +(db + q.lift).toFixed(1), x: Math.round(q.at[0]) };
  Object.assign(voice, { start: from, end: from + count, cue: entry, stop });
  cues.push(entry);
  entry.render = () => {
    const over = q.holds ? Math.round(q.holds * 60) / 60 * RATE : Infinity; // Let go: 10 dB quieter every tick.
    for (let i = 0; i < count && from + i < Math.min(left.length, stop.at); i++) {
      if (from + i < 0) continue;
      const late = i < over ? 1 : 10 ** (-Math.ceil((i - over) / RATE * 60 + 0.001) / 2);
      if (late < 0.001) break;
      left[from + i] += read(a, i * step) * gain * late * (1 - pan);
      right[from + i] += read(b, i * step) * gain * late * pan;
    }
  };
}
for (const c of cues) { c.render(); delete c.render; }
mkdirSync(out, { recursive: true });
const tune = 10 ** ((+opt["music-gain"] || 0) / 20);
if (music) for (let i = 0; i < left.length; i++) { left[i] += music[0][i] * tune; right[i] += music[1][i] * tune; }
writeFileSync(`${out}/sound.wav`, wav([left, right]));
writeFileSync(`${out}/events.json`, JSON.stringify(events));
writeFileSync(`${out}/cues.json`, JSON.stringify(cues));
const peak = left.reduce((most, x, i) => Math.max(most, Math.abs(x), Math.abs(right[i])), 0), lost = cues.filter(c => c.cut);
console.log(`${cues.length} cues in ${seconds.toFixed(1)} s, peak ${(20 * Math.log10(peak)).toFixed(1)} dBFS` + (lost.length ? `, cut short: ${lost.map(c => `${c.cue} by ${c.cut} s`).join(", ")}` : ""));