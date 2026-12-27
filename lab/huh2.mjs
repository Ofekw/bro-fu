// Ways to put "Huh?" into the 0.4 s before it goes, as WAVs: node lab/huh2.mjs OUT/clips
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
const out = process.argv[2];
writeFileSync("tools/audio/sfx/_huh.mjs", readFileSync("tools/audio/sfx/roller.mjs", "utf8").replaceAll("\r\n", "\n").replace("const WAKE", "export const WAKE").replace(/export default[\s\S]*$/, "export { HUH, wake, launch, huh, whoa, even };"));
const { WAKE, HUH, wake, launch, huh, even } = await import("../tools/audio/sfx/_huh.mjs");
const { add, blank, peak, scale, seeded, wav } = await import("../tools/audio/dsp.mjs");
mkdirSync(out, { recursive: true });
const was = { ...WAKE, h: HUH.h, long: HUH.long }, save = (name, x) => writeFileSync(`${out}/${name}.wav`, wav([scale(x, 0.5 / peak(x))]));
for (const [name, set] of Object.entries({
  now: {}, calm: { run: 0 }, soft: { run: 0.25 }, late: { from: 0.27 }, sooner: { word: 0.07 }, later: { word: 0.14 },
  slower: { long: 0.269, h: 0.0705, word: 0.08 }, slowsoft: { long: 0.269, h: 0.0705, word: 0.08, from: 0.27 }, quick: { long: 0.19, h: 0.055, word: 0.13, from: 0.27 },
})) {
  const { h, long, ...rest } = { ...was, ...set };
  Object.assign(HUH, { h, long });
  Object.assign(WAKE, rest);
  save(name, add(blank(0.9), wake(seeded("rev_1"))));
}
Object.assign(HUH, { h: was.h, long: was.long });
save("alone", add(blank(0.8), even(huh(seeded("rev_1"))), 0.05));
save("launch", add(blank(0.8), launch(seeded("roll_1")), 0.05));
