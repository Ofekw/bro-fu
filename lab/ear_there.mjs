// Sets up the model ear on a bench computer and asks it what each clip sounds like.
//   node lab/ear_there.mjs OUT/ear.json FOLDER [FOLDER...] [--say=lab/ear/words.json]
// AST names everyday sounds; CLAP scores my sentences. A model's guess at likeness, not hearing.
import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const [out, ...rest] = process.argv.slice(2);
const folders = rest.filter(a => !a.startsWith("--")), say = rest.find(a => a.startsWith("--say="))?.slice(6);
const home = join(tmpdir(), "ear");
for (const d of ["", "ast", "clap"]) mkdirSync(join(home, d), { recursive: true });
copyFileSync("lab/ear/ear.mjs", join(home, "ear.mjs"));
if (!existsSync(join(home, "node_modules"))) {
  writeFileSync(join(home, "package.json"), '{"name":"ear","private":true,"type":"module"}');
  execFileSync(process.platform === "win32" ? "npm.cmd" : "npm", ["install", "--silent", "onnxruntime-node@1.31.1", "@huggingface/tokenizers@0.3.0"], { cwd: home, stdio: "inherit", shell: process.platform === "win32" });
}
const HUB = "https://huggingface.co/", AST = "Xenova/ast-finetuned-audioset-10-10-0.4593/resolve/main/", CLAP = "Xenova/clap-htsat-unfused/resolve/main/";
const wanted = { "ast/config.json": AST + "config.json", "ast/model.onnx": AST + "onnx/model_quantized.onnx" };
if (say) Object.assign(wanted, { "clap/tokenizer.json": CLAP + "tokenizer.json", "clap/audio.onnx": CLAP + "onnx/audio_model.onnx", "clap/text.onnx": CLAP + "onnx/text_model_quantized.onnx" });
for (const [name, from] of Object.entries(wanted)) {
  if (existsSync(join(home, name))) continue;
  const got = await fetch(HUB + from);
  if (!got.ok) throw new Error(`${from}: ${got.status}`);
  writeFileSync(join(home, name), Buffer.from(await got.arrayBuffer()));
}
process.env.DSP = pathToFileURL(resolve("tools/audio/dsp.mjs")).href;
const { dot, hear, means, readWav, spread, tags } = await import(pathToFileURL(join(home, "ear.mjs")).href);

const words = say ? JSON.parse(readFileSync(say, "utf8")) : {}, report = {};
for (const folder of folders) for (const file of readdirSync(folder).filter(n => n.endsWith(".wav")).sort()) {
  const { rate, channels } = readWav(join(folder, file)), raw = channels[0].map((x, i) => channels.reduce((s, c) => s + c[i], 0) / channels.length);
  const x = spread(raw, rate, Math.max(1.3, raw.length / rate + 0.35)), name = `${basename(folder)}/${file.slice(0, -4)}`;
  const entry = report[name] = { tags: (await tags(x, rate)).sort((a, b) => b[1] - a[1]).slice(0, 8).map(([n, v]) => [n, +v.toFixed(3)]) };
  if (say) { const heard = await hear(x, rate); entry.heard = [...heard].map(v => +v.toFixed(5)); }
  console.log(`${name.padEnd(28)} ${entry.tags.slice(0, 5).map(([n, v]) => `${n} ${v.toFixed(2)}`).join(" | ")}`);
}
if (say) for (const list of Object.values(words)) for (const sentence of list) (report.words ??= {})[sentence] = await means(sentence);
writeFileSync(out, JSON.stringify(report));
