import { mkdirSync, writeFileSync } from "node:fs";
import { seeded, wav, scale } from "../tools/audio/dsp.mjs";
import book from "./rock.mjs";
const luck = seeded("try"), out = process.argv[2];
mkdirSync(out, { recursive: true });
for (const [name, { numbers, build, phrase }] of Object.entries(book)) {
  if (phrase) console.log(name, "right", phrase.right.length, "wrong", phrase.wrong.length, phrase.right.slice(0, 4).join(" | "));
  const from = Date.now();
  for (let i = 0; i < 6; i++) {
    const p = Object.fromEntries(Object.entries(numbers).map(([k, [a, b, even]]) => [k, even ? a * (b / a) ** luck() : a + (b - a) * luck()]));
    const x = build(seeded(`search ${i}`), p), top = x.reduce((t, v) => Math.max(t, Math.abs(v)), 1e-9);
    if (!Number.isFinite(top)) console.log(name, i, "broken", JSON.stringify(p));
    writeFileSync(`${out}/${name}_${i + 1}.wav`, wav([scale(x, 0.7 / top)]));
  }
  console.log(name, ((Date.now() - from) / 6).toFixed(0), "ms each");
}
