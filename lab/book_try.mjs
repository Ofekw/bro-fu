import book from "./book.mjs";
import { seeded, mix, wav, scale, peak } from "../tools/audio/dsp.mjs";
import { writeFileSync } from "node:fs";
const luck = seeded("quick look"), out = process.argv[2];
for (const [name, sound] of Object.entries(book)) for (let i = 0; i < 4; i++) {
  const p = Object.fromEntries(Object.entries(sound.numbers).map(([k, [a, b, even]]) => [k, even ? a * (b / a) ** luck() : mix(a, b, luck())])), began = Date.now();
  const x = sound.build(seeded(`t${i}`), p), top = peak(x), bad = x.some(v => !Number.isFinite(v));
  console.log(name, i, (x.length / 48000).toFixed(2), "s, peak", top.toFixed(2), bad ? "NOT A NUMBER" : "ok", Date.now() - began, "ms");
  writeFileSync(`${out}/${name}_${i}.wav`, wav([scale(x, 0.7 / top)]));
}
