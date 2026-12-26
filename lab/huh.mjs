// Ways to put "Huh?" after the bang, as WAVs: node lab/huh.mjs OUT/clips
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
const out = process.argv[2];
writeFileSync("tools/audio/sfx/_huh.mjs", readFileSync("tools/audio/sfx/roller.mjs", "utf8").replace(/export default[\s\S]*$/, "export const parts = { bonk, huh, even, stone };"));
const { parts: { bonk, huh, even, stone } } = await import("../tools/audio/sfx/_huh.mjs");
const { add, blank, peak, scale, seeded, wav } = await import("../tools/audio/dsp.mjs");
mkdirSync(out, { recursive: true });
for (const [name, when, much, word, last] of [["now", 0.18, 0.16, 0, 5], ["later", 0.22, 0.16, 0, 5], ["beat", 0.26, 0.16, 0, 5], ["fewer", 0.22, 0.16, 0, 3], ["softer", 0.22, 0.07, 0, 5], ["louder", 0.22, 0.12, 2, 4], ["alone", 0.05, 0, 0, 0]]) {
  const random = seeded("roll_1"), x = blank(0.8);
  if (name !== "alone") add(x, even(bonk(random, 470, 1)));
  for (let k = 0, at = 0.07; k < last; k++, at += 0.032 - 0.004 * k) add(x, stone(random, 900 * 0.86 ** k, 0.01), at, much);
  add(x, even(huh(random), word), when);
  writeFileSync(`${out}/${name}.wav`, wav([scale(x, 0.5 / peak(x))]));
}
