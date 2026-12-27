// Which of the best mouths a search found for The Chosen Bro is understood best in everything he says, and how he should say
// that his sword is gone: node lab/pick.mjs OUT/pick lab/mouths/chosen.json 1 3 4
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { RATE, peak, rise, scale, seeded, wav } from "../tools/audio/dsp.mjs";
import { along } from "../tools/audio/voices.mjs";
import { bro } from "../tools/audio/sfx/brofu.mjs";
import { om, shrug, startled } from "../tools/audio/sfx/bros.mjs";
import { shaped } from "./bros_book.mjs";
import { ready } from "./speech_ready.mjs";

const [out, from, ...which] = process.argv.slice(2), found = JSON.parse(readFileSync(from, "utf8")), listen = await ready();
mkdirSync(out, { recursive: true });
const asks = (long, points) => (random, who) => { const pitch = along(points); return bro(random, who, long, t => who.hz * pitch(t), t => rise(long - t, 0.06)); };
const LINES = {
  ko_1: (r, w) => shrug(r, w, 0), ko_2: (r, w) => shrug(r, w, 1), ko_3: (r, w) => shrug(r, w, 2),
  robbed_1: (r, w) => startled(r, w, 0), robbed_2: (r, w) => startled(r, w, 1),
  robbed_longer: asks(0.46, [[0, 1.1], [0.13, 1.2], [0.25, 1.35], [0.46, 1.9]]),
  robbed_softer: asks(0.42, [[0, 1.1], [0.13, 1.2], [0.24, 1.3], [0.42, 1.6]]),
  robbed_higher: asks(0.42, [[0, 1.5], [0.13, 1.6], [0.24, 1.75], [0.42, 2.3]]),
  robbed_late: asks(0.5, [[0, 1.05], [0.13, 1.15], [0.3, 1.15], [0.5, 2.0]]),
  win_1: (r, w) => om(r, w),
};
for (const n of which) {
  const who = shaped(found[n - 1].p);
  for (const [name, make] of Object.entries(LINES)) {
    const raw = make(seeded(`says_chosen_${name}`), who), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
    writeFileSync(`${out}/${n}_${name}.wav`, wav([x]));
    console.log(`#${n} ${name.padEnd(14)} ${(100 * got.sure).toFixed(0).padStart(3)}% sure, fits ${got.fit.toFixed(1)} | ${got.best} | the other one writes "${await listen.written(clip)}" and "${await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 }))}"`);
  }
}