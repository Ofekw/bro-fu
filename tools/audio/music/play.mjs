// Plays a song from songs/ into a sound file.
//   node tools/audio/music/play.mjs anthem OUT.wav [--only=drums,dirt] [--notes=OUT.json] [--kept=FOLDER]
//
// --only plays just those parts, --notes writes down what was played, and --kept saves each part in a
// folder so that changing the mix, or one part, doesn't play all of them again.
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { RATE, blend, filter, level, mix, rise, samples, scale, seeded, sum, tilt, wav } from "../dsp.mjs";
import { buried, echo, hall, limiter, master, masters, overall, pair, pump, report, send } from "./desk.mjs";
import { chop, knob } from "./electro.mjs";

const HERE = fileURLToPath(new URL(".", import.meta.url));

/** Note times from beats to seconds. */
export const timed = (notes, beat) => notes.map(note => ({ ...note, at: note.at * beat, long: note.long * beat }));

const source = ["../dsp.mjs", "band.mjs", "desk.mjs", "electro.mjs", "players.mjs"].map(file => readFileSync(join(HERE, file))).join("");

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
 * `beat(seconds)` says where in the song a moment is, for faders that move, and `ducks` are the times of the kicks.
 */
function mixed(song, names, seconds, { sound: heard, beat, ducks }) {
  const out = pair(seconds), toHall = pair(seconds), toEcho = pair(seconds);
  for (const name of names) {
    const part = song.parts[name];
    let [sound, fader] = heard(name);
    if (part.ride && beat) sound = sound.map(side => side.map((x, i) => x * level(part.ride(beat(i / RATE)))));
    if (part.opens) sound = knob(sound, t => part.opens(beat(t)), () => 0.35);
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

const RUN_IN = 0.125, SETTLE = 10, RING = 5, LEAD = 0.02;
const LOUD = -18; // The band and the tune together, in LUFS. The winner gets a little more.

/** How far behind its wall the calm music is: [beat, Hz]. The filter comes and goes, and shuts in time for the bar before a GO, which can fall on either half. */
const WALL = [[0, 640], [2.5, 1700], [4, 170], [7.4, 620], [8, 640], [10.5, 2600], [12, 170], [15.4, 620], [16, 640]];
const wall = beat => {
  const next = WALL.findIndex(([at]) => at > beat), [a, from] = WALL[next - 1], [b, to] = WALL[next];
  return from * (to / from) ** ((beat - a) / (b - a));
};

/** How a beat stutters: [where in it a piece starts, how long it is, how loud]. The pieces get shorter towards the next beat. */
const STUTTER = [[0, 0.25, 1], [0.25, 0.25, 1], [0.5, 0.125, 0.9], [0.625, 0.125, 0.8], [0.75, 0.125, 0.9], [0.875, 0.125, 1]];

/** Every beat's first moment over and over until the next beat, without its bass, which belongs to the kill, and without its treble, where the blade cuts. */
function stuttered(sound, beats, { thin = 210, dull = 2500, gain = 0.7 } = {}) {
  const beat = sound[0].length / RATE / beats;
  return sound.map(side => {
    const out = new Float64Array(side.length), k = 1 - Math.exp(-2 * Math.PI * thin / RATE);
    for (let b = 0; b < beats; b++) {
      const from = Math.round(b * beat * RATE);
      for (const [at, long, loud] of STUTTER) {
        const start = Math.round((b + at) * beat * RATE), count = Math.round((b + at + long) * beat * RATE) - start;
        for (let i = 0; i < count; i++) {
          const shape = rise(i / RATE, 0.0015) * mix(1, 0.3, rise(i / count - 0.55, 0.3)) * rise((count - i) / RATE, 0.002);
          out[(start + i) % out.length] = side[(from + i) % side.length] * shape * loud * gain;
        }
      }
    }
    let a = 0, c = 0; // Two high-passes in a row. Everything goes round once before it counts, because this is a loop.
    const pass = x => { a += (x - a) * k; const y = x - a; c += (y - c) * k; return y - c; };
    const twice = new Float64Array(side.length * 2);
    twice.set(out);
    twice.set(out, side.length);
    return filter(twice.map(pass), "low", dull).slice(side.length);
  });
}

/** What a song's `finish` wants to hear: everything at once, at the same strength for every song. */
const steady = sound => 0.22 / Math.sqrt(sound.reduce((power, side) => power + side.reduce((a, x) => a + x * x, 0) / side.length, 0) / 2);
const together = layers => [0, 1].map(side => sum(...layers.map(layer => layer[side])));

/**
 * A song that goes round and round. Every time round is the same performance, so the last notes ring on into the first bar.
 * `layer` plays some of its parts, with SETTLE seconds of the last time round in front, and `turn` cuts one time round out of that.
 */
function circling(song, kept) {
  const beat = 60 / song.tempo, length = Math.round(song.beats * beat * RATE), round = length / RATE, seconds = SETTLE + round + 0.5;
  const turns = [-1, 0, 1].map(turn => SETTLE + turn * round), start = samples(SETTLE), ease = samples(0.05), faders = {};
  const once = (name, notes, long) => shaped(song.parts[name], played(song, name, long, kept, notes.map(note => ({ ...note, at: note.at + 1 }))));
  const going = name => {
    const { notes, level: loud, cuts } = song.parts[name], sound = pair(seconds);
    let turn = once(name, notes, (song.beats + 1) * beat + RING);
    faders[name] = loud - overall(turn);
    if (cuts) turn = recut(turn, cuts.map(([at, from, ...rest]) => [at + 1, from + 1, ...rest]), beat);
    for (const at of turns) blend(sound, turn, at - beat);
    return [sound, faders[name]];
  };
  const ducks = turns.flatMap(at => kicks(song).map(kick => at + kick.at * beat));
  return {
    beat, faders, once, ducks,
    layer: names => mixed(song, names, seconds, { sound: going, ducks, beat: t => ((t - SETTLE) / beat % song.beats + song.beats) % song.beats }),
    turn: layer => layer.map(side => { // The hall is never still, so the end eases into the start.
      const round = side.slice(start, start + length);
      for (let i = 0; i < ease; i++) round[i] = mix(side[start + length + i], round[i], i / ease);
      return round;
    }),
  };
}

/**
 * Each loop starts with RUN_IN seconds of its own ending, and goes back to just after that. A browser gets each file with two
 * silent samples in front, which would click if the loop held them.
 */
const looped = layer => layer.map(side => {
  const runIn = samples(RUN_IN);
  return Float64Array.from({ length: runIn + side.length }, (_, i) => side[(i - runIn + side.length) % side.length]);
});

/** Cuts a sound up. The `cuts` of a song, or of one of its parts, are [at, from, long, loud], in beats: what plays at `at` instead is what was at `from`. */
function recut(sound, cuts, beat, fade = 0.002) {
  const pieces = cuts.map(([at, from, long, loud = 1]) => ({ at: at * beat, from: from * beat, long: long * beat, loud })), spans = [];
  for (const { at, long } of pieces) {
    if (spans.length && at - spans.at(-1)[1] < 1e-6) spans.at(-1)[1] = at + long; else spans.push([at, at + long]);
  }
  const instead = chop(sound, pieces, sound[0].length / RATE, { fade });
  const there = t => spans.reduce((most, [from, to]) => Math.max(most, rise(t - from, fade) * rise(to - t, fade)), 0);
  return sound.map((side, ear) => side.map((x, i) => x * (1 - there(i / RATE)) + instead[ear][i]));
}

/** The music of the menus: one loop with everybody in it, as loud as the band and the tune are in a match. */
export function loop(song, { kept, only } = {}) {
  const { beat, layer, turn } = circling(song, kept);
  let all = layer(Object.keys(song.parts).filter(name => !only || only.includes(name)));
  const gain = steady(all);
  all = masters([song.finish(all.map(side => scale(side, gain)))], song.master)[0];
  const cut = recut(turn(all), song.cuts, beat);
  return looped(cut.map(side => scale(side, level(LOUD - overall(cut)))));
}

/**
 * The music of a match. The song's `layers` name the parts of its `band`, which plays all the time, its `tune`, and what comes on
 * top when it gets `close`. They go round and round together, and the rest is made of them:
 *   calm     the band and the tune behind a wall, for menus and for the time between two rounds
 *   under    the band from under a canyon, for when it has fallen on them. The pebbles come down a `hop` after each kick
 *   stutter  each beat stuck in its first moment, for the picture that stands still at a kill
 *   fanfare  what the parts play for the `winner`, once, `bow` dB louder than before. It starts LEAD seconds before its first beat
 */
export function match(song, { kept } = {}) {
  const { beat, faders, once, ducks, layer, turn } = circling(song, kept);
  let layers = Object.values(song.layers).map(layer);
  const last = Math.max(...Object.values(song.parts).flatMap(part => (part.winner ?? []).map(note => note.at + note.long)));
  const long = (last + 1) * beat + 2.2, winners = Object.keys(song.parts).filter(name => song.parts[name].winner?.length);
  let fanfare = mixed(song, winners, long, {
    sound: name => [once(name, song.parts[name].winner, long), faders[name] + (song.parts[name].bow ?? 0)],
    ducks: song.parts.drums.winner.filter(hit => hit.drum === "kick" && hit.loud > 0.5).map(kick => (kick.at + 1) * beat),
  });
  if (song.finish) {
    const gain = steady(together(layers));
    [fanfare, ...layers] = [fanfare, ...layers].map(layer => song.finish(layer.map(side => scale(side, gain))));
  }
  layers = masters(layers, song.master);
  const gain = level(LOUD - overall(together(layers.slice(0, 2))));
  const [band, tune, close] = layers.map(layer => layer.map(side => scale(side, gain)));
  fanfare = limiter(masters([fanfare], { ...song.master, loud: LOUD + 1.5 })[0]);

  const behind = together([band, tune.map(side => scale(side, 0.6))]);
  const calm = knob(behind, t => wall(((t - SETTLE) / beat % 16 + 16) % 16), () => 0.3);
  const under = buried(seeded(`${song.title} under`), band, { kicks: ducks, hop: song.hop * beat });
  const from = samples(beat - LEAD), rounds = { calm, band, close, under, tune };
  return {
    ...Object.fromEntries(Object.entries(rounds).map(([name, layer]) => [name, looped(turn(layer))])),
    stutter: looped(stuttered(turn(together([band, tune])), song.beats)),
    fanfare: fanfare.map(side => side.slice(from).map((x, i, all) => x * rise(i / RATE, 0.008) * rise((all.length - i) / RATE, 1.2))),
  };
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
  const sound = (song.layers ? perform : loop)(song, { only: flags.only?.split(","), kept: flags.kept });
  writeFileSync(out, wav(sound));
  console.log(`${song.title}: ${(sound[0].length / RATE).toFixed(1)} s, ${report(sound)}, played in ${((performance.now() - started) / 1000).toFixed(0)} s`);
}
