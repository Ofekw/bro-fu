// Plays a song from songs/ into a sound file.
//   node tools/audio/music/play.mjs first-light OUT.wav [--only=guitar,bass] [--notes=OUT.json] [--kept=FOLDER]
//
// --only plays just those parts, --notes writes down what was played, and --kept saves each part in a
// folder so that changing the mix, or one part, doesn't play all of them again.
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { RATE, add, level, mix, samples, seeded, tilt, wav } from "../dsp.mjs";
import { buried, echo, hall, master, masters, overall, pair, pump, report, send } from "./desk.mjs";

const HERE = fileURLToPath(new URL(".", import.meta.url));

/** Note times from beats to seconds. */
export const timed = (notes, beat) => notes.map(note => ({ ...note, at: note.at * beat, long: note.long * beat }));

const source = ["../dsp.mjs", "band.mjs", "desk.mjs", "electro.mjs"].map(file => readFileSync(join(HERE, file))).join("");

function played(song, name, seconds, kept, score = song.parts[name].notes) {
  const part = song.parts[name], notes = timed(score, 60 / song.tempo);
  const key = createHash("sha1").update([source, song.title, name, seconds, JSON.stringify(notes), String(part.play)].join("\n")).digest("hex");
  const path = kept && join(kept, `${name}-${key.slice(0, 16)}.f32`);
  if (path && existsSync(path)) {
    const file = readFileSync(path), all = new Float32Array(file.buffer, file.byteOffset, file.length / 4), half = all.length / 2;
    return [Float64Array.from(all.subarray(0, half)), Float64Array.from(all.subarray(half))];
  }
  const sound = part.play(seeded(`${song.title} ${name}`), notes, seconds);
  if (path) {
    mkdirSync(kept, { recursive: true });
    const all = new Float32Array(sound[0].length * 2);
    all.set(sound[0]); all.set(sound[1], sound[0].length);
    writeFileSync(path, all);
  }
  return sound;
}

const shaped = (part, sound) => (part.eq ?? []).reduce((out, [hz, db, narrow]) => out.map(side => tilt(side, "peak", hz, db, narrow)), sound);
const kicks = song => (song.parts.drums?.notes ?? []).filter(hit => hit.drum === "kick" && hit.loud > 0.5);

/**
 * Sends each part to the mix, the hall and the echo. `sound(name)` gives a part and its fader in dB,
 * `beat(seconds)` says where in the song a moment is, and `ducks` are the times of the kicks.
 */
function mixed(song, names, seconds, { sound: heard, beat, ducks }) {
  const out = pair(seconds), toHall = pair(seconds), toEcho = pair(seconds);
  for (const name of names) {
    const part = song.parts[name];
    let [sound, fader] = heard(name);
    if (part.ride) sound = sound.map(side => side.map((x, i) => x * level(part.ride(beat(i / RATE)))));
    if (part.pump) sound = pump(sound, ducks, part.pump);
    send(sound, [[out, fader], ...(part.hall === undefined ? [] : [[toHall, fader + part.hall]]), ...(part.echo === undefined ? [] : [[toEcho, fader + part.echo]])]);
  }
  if (song.echo) {
    const { beats, hall: on = -8, ...settings } = song.echo;
    send(echo(toEcho, { time: beats * 60 / song.tempo, ...settings }), [[out, 0], [toHall, on]]);
  }
  send(hall(toHall, song.hall), [[out, 0]]);
  return out;
}

const whole = song => song.beats * 60 / song.tempo + (song.tail ?? 0);

/**
 * Plays every part and mixes them. A part's `level` is how loud it is while it plays, in LUFS, before
 * the song is mastered; `hall` and `echo` are sends below that, in dB; `pump` ducks it under the kick;
 * `ride` moves its fader, in dB, by the beat; and `eq` is a list of bumps and dips, [Hz, dB,
 * narrowness], to make room for the tune.
 */
export function perform(song, { only, kept, finish = song.master } = {}) {
  const beat = 60 / song.tempo, seconds = whole(song);
  const out = mixed(song, Object.keys(song.parts).filter(name => !only || only.includes(name)), seconds, {
    sound: name => { const sound = shaped(song.parts[name], played(song, name, seconds, kept)); return [sound, song.parts[name].level - overall(sound)]; },
    beat: t => t / beat, ducks: kicks(song).map(hit => hit.at * beat),
  });
  return finish === false ? out : master(out, finish);
}

const RUN_IN = 0.125, SETTLE = 10, RING = 5;

/** The notes inside some stretches of a song, [from, to] in beats, with the stretches joined up. */
function inside(notes, beats) {
  let before = 0;
  return beats.flatMap(([from, to]) => {
    const some = notes.filter(note => note.at >= from && note.at < to).map(note => ({ ...note, at: note.at - from + before }));
    before += to - from;
    return some;
  });
}

/** Where in the song a beat of those stretches comes from. */
function origin(at, beats) {
  for (const [from, to] of beats) {
    if (at < to - from) return from + at;
    at -= to - from;
  }
  return beats[0][0];
}

/**
 * Bars that go round and round in the game, as layers that always run together. One of `song.loops` is
 * {beats, loud, layers: {name: [parts]}}, where `beats` lists the stretches of the song it's made of. It can
 * bring `parts` of its own, which aren't in the song. Every time round is the same performance, so the last
 * notes ring on into the first bar just as they do in the song.
 *
 * With a `hop`, in beats, there's one more layer, "under": the band from under a canyon, for when it has fallen on them.
 *
 * Each layer starts with RUN_IN seconds of its own ending, and the loop goes back to just after that.
 * A browser gets each file with two silent samples in front, which would click if the loop held them.
 */
export function loop(song, { beats, loud, layers, parts, hop }, { kept } = {}) {
  if (parts) song = { ...song, parts };
  const beat = 60 / song.tempo, count = beats.reduce((sum, [from, to]) => sum + to - from, 0);
  const length = Math.round(count * beat * RATE), round = length / RATE, runIn = samples(RUN_IN);
  const seconds = SETTLE + round + 0.5, turns = [-1, 0, 1].map(turn => SETTLE + turn * round);
  const heard = name => {
    const part = song.parts[name];
    const fader = part.level - overall(shaped(part, played(song, name, whole(song), kept)));
    const notes = inside(part.notes, beats).map(note => ({ ...note, at: note.at + 1 }));
    const once = shaped(part, played(song, name, beat + round + RING, kept, notes)), sound = pair(seconds);
    for (const at of turns) once.forEach((side, i) => add(sound[i], side, at - beat));
    return [sound, fader];
  };
  const ducks = turns.flatMap(at => inside(kicks(song), beats).map(kick => at + kick.at * beat));
  const mixes = Object.values(layers).map(names => mixed(song, names, seconds, {
    sound: heard, ducks, beat: t => origin((((t - SETTLE) % round + round) % round) / beat, beats),
  }));
  const start = samples(SETTLE), blend = samples(0.05), names = Object.keys(layers), mastered = masters(mixes, { ...song.master, loud });
  if (hop) {
    names.push("under");
    mastered.push(buried(seeded(`${song.title} under`), mastered[names.indexOf("band")], { kicks: ducks, hop: hop * beat }));
  }
  const finished = mastered.map(layer => layer.map(side => {
    const once = side.slice(start, start + length); // The hall is never still, so the end eases into the start.
    for (let i = 0; i < blend; i++) once[i] = mix(side[start + length + i], once[i], i / blend);
    return Float64Array.from({ length: runIn + length }, (_, i) => once[(i - runIn + length) % length]);
  }));
  return Object.fromEntries(names.map((name, i) => [name, finished[i]]));
}

export const load = async name => (await import(pathToFileURL(join(HERE, "songs", `${name}.mjs`)))).default;

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const flags = Object.fromEntries(process.argv.slice(2).filter(word => word.startsWith("--")).map(word => word.slice(2).split("=")));
  const [name, out] = process.argv.slice(2).filter(word => !word.startsWith("--"));
  const names = readdirSync(join(HERE, "songs")).map(file => file.replace(/\.mjs$/, ""));
  if (!names.includes(name) || !out) {
    console.error(`node play.mjs SONG OUT.wav   Songs: ${names.join(", ")}`);
    process.exit(1);
  }
  const song = await load(name), started = performance.now();
  if (flags.notes) {
    const parts = Object.fromEntries(Object.entries(song.parts).map(([part, { notes }]) => [part, notes]));
    writeFileSync(flags.notes, JSON.stringify({ title: song.title, tempo: song.tempo, beats: song.beats, bar: song.bar ?? 4, sections: song.sections, chords: song.chords, parts }));
  }
  const sound = perform(song, { only: flags.only?.split(","), kept: flags.kept });
  writeFileSync(out, wav(sound));
  console.log(`${song.title}: ${(sound[0].length / RATE).toFixed(1)} s, ${report(sound)}, played in ${((performance.now() - started) / 1000).toFixed(0)} s`);
}
