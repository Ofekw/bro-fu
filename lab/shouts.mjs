// Every line of Major Broblem with several mouths, the way it ships: node lab/shouts.mjs OUT/shouts lab/shouts.json 1,2,4
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { RATE, peak, scale, seeded, wav } from "../tools/audio/dsp.mjs";
import lines, { MOUTHS } from "../tools/audio/sfx/bros.mjs";
import { pushed, shaped } from "./bros_book.mjs";
import { ready } from "./speech_ready.mjs";

const [out, book, which] = process.argv.slice(2), all = JSON.parse(readFileSync(book, "utf8")), listen = await ready(), before = { ...MOUTHS.broblem };
for (const n of which.split(",").map(Number)) {
  // The recipes read the mouth when they're called, so another one can be put in.
  if (n) Object.assign(MOUTHS.broblem, shaped(all[n - 1])); else Object.assign(MOUTHS.broblem, before);
  mkdirSync(`${out}/${n}`, { recursive: true });
  let sure = 0, right = 0, written = 0, count = 0;
  for (const { name, make } of lines) {
    if (!name.startsWith("says_broblem")) continue;
    const [raw] = make(seeded(name)), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
    const words = [await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 })), await listen.written(listen.ready(x, RATE, { before: 0.3, after: 3 }))];
    sure += got.sure; count++; written += words.length; right += words.filter(w => /^\W*bro+h?\W*(bro+h?\W*)*$/i.test(w)).length;
    console.log(`#${n} ${name.slice(5).padEnd(18)} ${(100 * got.sure).toFixed(0).padStart(3)}% sure, fits ${got.fit.toFixed(1).padStart(5)}, ${pushed(x).toFixed(1).padStart(5)} dB, ${(x.length / RATE).toFixed(2)} s | ${got.best} | "${words.join('" | "')}"`);
    writeFileSync(`${out}/${n}/${name}.wav`, wav([x]));
  }
  console.log(`#${n} on average ${(100 * sure / count).toFixed(0)}% sure, written as Bro ${right} of ${written} times`);
}
process.exit(0);
