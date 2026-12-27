// Which ways of saying it are understood best, for some of the best mouths a search found for The Chosen Bro. Every way is
// tried with the seeds of the clips that ship: node lab/ways.mjs OUT/ways lab/mouths/chosen.json 1 3 4 5
import { fork } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { RATE, mix, peak, rise, scale, seeded, wav } from "../tools/audio/dsp.mjs";
import { along } from "../tools/audio/voices.mjs";
import { bro } from "../tools/audio/sfx/brofu.mjs";
import { shaped } from "./bros_book.mjs";
import { ready } from "./speech_ready.mjs";

const [out, from, ...which] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
if (which.length > 1) {
  await Promise.all(which.map(n => new Promise(done => fork(fileURLToPath(import.meta.url), [out, from, n]).once("exit", done))));
  for (const n of which) console.log(readFileSync(`${out}/${n}.txt`, "utf8"));
} else {
  const [n] = which, who = shaped(JSON.parse(readFileSync(from, "utf8"))[n - 1].p), listen = await ready(), told = [];
  const shrug = (long, high, low) => random => {
    const pitch = along([[0, 0.95 * high], [0.13, 1.06 * high], [0.45 * long, 0.96 * high], [long, low]]);
    return bro(random, who, long, t => who.hz * pitch(t), t => mix(1, 0.7, t / long) * rise(long - t, 0.2));
  };
  const asks = (long, start, flat, up) => random => {
    const pitch = along([[0, start], [0.13, 1.08 * start], [flat * long, 1.1 * start], [long, up]]);
    return bro(random, who, long, t => who.hz * pitch(t), t => rise(long - t, 0.06));
  };
  const ways = [];
  for (const long of [0.48, 0.56, 0.66]) for (const high of [0.95, 1.08]) for (const low of [0.64, 0.78]) for (let k = 1; k < 4; k++) ways.push([`ko_${k}`, [long, high, low], shrug(long, high, low)]);
  for (const long of [0.42, 0.52]) for (const start of [1.05, 1.5]) for (const flat of [0.35, 0.62]) for (const up of [1.7, 2.2]) for (let k = 1; k < 3; k++) ways.push([`robbed_${k}`, [long, start, flat, up], asks(long, start, flat, up)]);
  for (const [name, numbers, make] of ways) {
    const raw = make(seeded(`says_chosen_${name}`)), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
    const words = [await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 }))], right = words.filter(w => /^bro+\b/i.test(w.trim())).length;
    told.push({ name, numbers, right, sure: got.sure, fit: got.fit, words, x });
  }
  const lines = [];
  for (const name of [...new Set(ways.map(w => w[0]))]) {
    const best = told.filter(t => t.name === name).sort((a, b) => b.right + b.sure - a.right - a.sure);
    lines.push(`#${n} ${name}: "Bro" twice ${best.filter(t => t.right === 2).length}, once ${best.filter(t => t.right === 1).length} of ${best.length}`);
    for (const t of best.slice(0, 5)) lines.push(`   ${JSON.stringify(t.numbers).padEnd(22)} ${(100 * t.sure).toFixed(0).padStart(3)}% sure, fits ${t.fit.toFixed(1)}, "${t.words.join('" and "')}"`);
    writeFileSync(`${out}/${n}_${name}.wav`, wav([best[0].x]));
  }
  writeFileSync(`${out}/${n}.txt`, lines.join("\n") + "\n");
  process.exit(0);
}