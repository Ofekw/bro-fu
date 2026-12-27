// Which mouth and which form of the calm bro's lines do both recognisers read as "bro"? node lab/calmer.mjs OUT/calmer
import { mkdirSync, writeFileSync } from "node:fs";
import { RATE, peak, scale, seeded, wav } from "../tools/audio/dsp.mjs";
import { MOUTHS, accepts, shrug } from "../tools/audio/sfx/bros.mjs";
import { ready } from "./speech_ready.mjs";

const [out] = process.argv.slice(2), listen = await ready(), who = MOUTHS.chosen;
mkdirSync(out, { recursive: true });
const mouths = {
  asis: {}, hum08: { hum: 0.08 }, hum05pop4: { hum: 0.05, pop: 0.4 }, curl065: { curl: 0.065 }, curl065hum08: { curl: 0.065, hum: 0.08 }, pop45: { pop: 0.45 },
  lips03: { lips: 0.03, hum: 0.1 }, firm: { hum: 0.06, pop: 0.4, curl: 0.062, breath: 0.45 },
};
const forms = {
  ko_1: [shrug, "says_chosen_ko_1", 0], ko_2: [shrug, "says_chosen_ko_2", 1], ko_3: [shrug, "says_chosen_ko_3", 2],
  ko_3b: [shrug, "says_chosen_ko_3", [0.56, 1.1, 0.78]], ko_3c: [shrug, "says_chosen_ko_3", [0.6, 1.02, 0.74]], ko_3d: [shrug, "says_chosen_ko_3", [0.54, 1.12, 0.8]],
  robbed_1: [accepts, "says_chosen_robbed_1", 0], robbed_2: [accepts, "says_chosen_robbed_2", 1], robbed_2b: [accepts, "says_chosen_robbed_2", [0.66, 1.24]], robbed_2c: [accepts, "says_chosen_robbed_2", [0.58, 1.16]],
};
const rows = [];
for (const [mouth, change] of Object.entries(mouths)) {
  let right = 0, heard = 0;
  for (const [form, [build, seed, k]] of Object.entries(forms)) {
    const raw = build(seeded(seed), { ...who, ...change }, k), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE), got = await listen.syllable(clip, "bro");
    const words = [await listen.written(clip), await listen.written(listen.ready(x, RATE, { before: 1, after: 1.5 })), await listen.written(listen.ready(x, RATE, { before: 0.3, after: 3 }))];
    const good = words.filter(word => /^\W*bro+\W*$/i.test(word)).length;
    right += good, heard += 3;
    rows.push({ mouth, form, sure: got.sure, fit: got.fit, words });
    console.log(`${mouth.padEnd(13)} ${form.padEnd(10)} ${good}/3 ${(100 * got.sure).toFixed(0).padStart(3)}% ${got.fit.toFixed(1).padStart(5)} | ${got.best} | "${words.join('" | "')}"`);
  }
  console.log(`== ${mouth}: ${right} of ${heard}`);
}
writeFileSync(`${out}/calmer.json`, JSON.stringify(rows));
process.exit(0);