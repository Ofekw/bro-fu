// Which words two speech recognisers get out of clips: node lab/speech_there.mjs OUT/heard.json bro=FILE.wav fu=FILE.wav ...
import { readFileSync, writeFileSync } from "node:fs";
import { ready } from "./speech_ready.mjs";

/** A WAV's rate and its channels folded into one. */
function read(path) {
  const b = readFileSync(path);
  let at = 12, sides = 1, rate = 48000, bits = 16;
  for (; at < b.length; at += 8 + b.readUInt32LE(at + 4) + (b.readUInt32LE(at + 4) & 1)) {
    const kind = b.toString("ascii", at, at + 4);
    if (kind === "fmt ") { sides = b.readUInt16LE(at + 10); rate = b.readUInt32LE(at + 12); bits = b.readUInt16LE(at + 22); }
    if (kind === "data") break;
  }
  if (bits !== 16) throw new Error(`${path}: ${bits} bits`);
  const many = Math.floor(b.readUInt32LE(at + 4) / 2 / sides);
  return [rate, Float64Array.from({ length: many }, (_, i) => { let t = 0; for (let k = 0; k < sides; k++) t += b.readInt16LE(at + 8 + 2 * (i * sides + k)); return t / sides / 32768; })];
}

const [out, ...rest] = process.argv.slice(2), speech = await ready(), rows = {};
for (const arg of rest) {
  const [word, path] = arg.split("="), [rate, x] = read(path), clip = speech.ready(x, rate);
  const got = await speech.syllable(clip, speech.knows(word) ? word : "huh"), text = await speech.written(clip), slow = await speech.written(speech.ready(x, rate, { before: 1, after: 1.5 }));
  rows[path] = { word, ...got, text, slow };
  console.log(`${path.split("/").slice(-2).join("/").padEnd(34)} meant ${word}: ${speech.knows(word) ? `${(100 * got.sure).toFixed(0)}% sure, fits ${got.fit.toFixed(1)}` : "?"} | ${got.best} | on its own: ${got.free} | the other one writes "${text}" and "${slow}"`);
}
writeFileSync(out, JSON.stringify(rows));
