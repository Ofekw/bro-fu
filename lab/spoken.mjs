// What two speech recognisers make of every line the bros have, exactly as it ships: node lab/spoken.mjs OUT/spoken [PREFIX]
import { mkdirSync, writeFileSync } from "node:fs";
import { RATE, peak, scale, seeded, wav } from "../tools/audio/dsp.mjs";
import lines from "../tools/audio/sfx/bros.mjs";
import { ready } from "./speech_ready.mjs";

const [out, prefix = "says_"] = process.argv.slice(2), listen = await ready(), rows = {};
mkdirSync(out, { recursive: true });
for (const { name, make } of lines) {
  if (!name.startsWith(prefix)) continue;
  const [raw] = make(seeded(name)), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
  const words = [await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 })), await listen.written(listen.ready(x, RATE, { before: 0.3, after: 3 }))];
  rows[name] = { sure: got.sure, fit: got.fit, best: got.best, words };
  console.log(`${name.padEnd(24)} ${(100 * got.sure).toFixed(0).padStart(3)}% sure, fits ${got.fit.toFixed(1).padStart(5)} | ${got.best} | "${words.join('" | "')}"`);
  writeFileSync(`${out}/${name}.wav`, wav([x]));
}
writeFileSync(`${out}/spoken.json`, JSON.stringify(rows));
process.exit(0);
