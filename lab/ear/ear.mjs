// A stand-in for ears, for a session that has none. Two published models score rendered clips:
//   AST (AudioSet): which of 527 everyday sound labels fit, e.g. "Splash, splatter".
//   CLAP: how close the clip is to any sentence I write, compared with rival sentences.
// They only judge. Nothing they know goes into the game.
//   node ear.mjs a.wav b.wav [--tags] [--say=prompts.json] [--every=1.2] [--json=out.json]
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import ort from "onnxruntime-node";
import os from "node:os";
import { Tokenizer } from "@huggingface/tokenizers";

os.setPriority(os.constants.priority.PRIORITY_BELOW_NORMAL); // The user is working on this PC.

const HERE = dirname(fileURLToPath(import.meta.url));
const { fft } = await import(process.env.DSP);

export function readWav(path) {
  const file = readFileSync(path);
  let at = 12, format, data;
  while (at < file.length - 8) {
    const id = file.toString("latin1", at, at + 4), size = file.readUInt32LE(at + 4);
    if (id === "fmt ") format = { kind: file.readUInt16LE(at + 8), channels: file.readUInt16LE(at + 10), rate: file.readUInt32LE(at + 12), bits: file.readUInt16LE(at + 22) };
    if (id === "data") data = file.subarray(at + 8, Math.min(file.length, at + 8 + size));
    at += 8 + size + (size & 1);
  }
  const width = format.bits / 8, count = Math.floor(data.length / width / format.channels);
  const channels = Array.from({ length: format.channels }, () => new Float64Array(count));
  for (let i = 0; i < count; i++) for (let c = 0; c < format.channels; c++) {
    const p = (i * format.channels + c) * width;
    channels[c][i] = format.kind === 3 ? data.readFloatLE(p) : format.bits === 16 ? data.readInt16LE(p) / 32768 : format.bits === 24 ? data.readIntLE(p, 3) / 8388608 : data.readInt32LE(p) / 2147483648;
  }
  return { rate: format.rate, channels };
}

const mono = channels => channels[0].map((x, i) => channels.reduce((total, c) => total + c[i], 0) / channels.length);

// Windowed-sinc resampling, 32 lobes.
function resample(x, from, to) {
  if (from === to) return x;
  const ratio = to / from, cut = Math.min(1, ratio) * 0.96, span = Math.ceil(24 / cut);
  const out = new Float64Array(Math.floor(x.length * ratio));
  for (let i = 0; i < out.length; i++) {
    const centre = i / ratio, low = Math.ceil(centre - span), high = Math.floor(centre + span);
    let value = 0;
    for (let j = Math.max(0, low); j <= Math.min(x.length - 1, high); j++) {
      const d = j - centre, w = 0.5 + 0.5 * Math.cos(Math.PI * d / span);
      value += x[j] * w * (d ? Math.sin(Math.PI * d * cut) / (Math.PI * d) : cut);
    }
    out[i] = value;
  }
  return out;
}

function slaneyBank(count, low, high, size, rate) {
  const toMel = f => f < 1000 ? f * 3 / 200 : 15 + Math.log(f / 1000) * 27 / Math.log(6.4);
  const toHz = m => m < 15 ? m * 200 / 3 : 1000 * Math.exp((m - 15) * Math.log(6.4) / 27);
  const points = Array.from({ length: count + 2 }, (_, i) => toHz(toMel(low) + (toMel(high) - toMel(low)) * i / (count + 1)));
  return Array.from({ length: count }, (_, m) => {
    const [a, b, c] = points.slice(m, m + 3), row = [];
    for (let k = 0; k <= size / 2; k++) {
      const f = k * rate / size, v = Math.max(0, Math.min((f - a) / (b - a), (c - f) / (c - b)));
      if (v > 0) row.push([k, v * 2 / (c - a)]);
    }
    return row;
  });
}

const BANK = slaneyBank(64, 50, 14000, 1024, 48000);

function clapFeatures(x48) {
  const SIZE = 480000;
  let x = new Float64Array(SIZE);
  if (x48.length >= SIZE) x = x48.slice(0, SIZE);
  else for (let r = 0, n = Math.floor(SIZE / x48.length); r < n; r++) x.set(x48, r * x48.length);
  const at = i => x[i < 0 ? -i : i >= SIZE ? 2 * SIZE - 2 - i : i];
  const frames = 1 + Math.floor(SIZE / 480), out = new Float32Array(frames * 64);
  const re = new Float64Array(1024), im = new Float64Array(1024);
  for (let f = 0; f < frames; f++) {
    im.fill(0);
    for (let i = 0; i < 1024; i++) re[i] = at(f * 480 - 512 + i) * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / 1024));
    fft(re, im);
    BANK.forEach((row, m) => {
      let e = 0;
      for (const [k, w] of row) e += (re[k] ** 2 + im[k] ** 2) * w;
      out[f * 64 + m] = 10 * Math.log10(Math.max(1e-10, e));
    });
  }
  return new ort.Tensor("float32", out, [1, 1, frames, 64]);
}

const KALDI = (() => {
  const mel = f => 1127 * Math.log(1 + f / 700), low = mel(20), step = (mel(8000) - low) / 129;
  return Array.from({ length: 128 }, (_, m) => {
    const a = low + m * step, b = a + step, c = b + step, row = [];
    for (let k = 0; k < 256; k++) {
      const f = mel(k * 16000 / 512);
      if (f > a && f < c) row.push([k, f <= b ? (f - a) / (b - a) : (c - f) / (c - b)]);
    }
    return row;
  });
})();

function astFeatures(x16) {
  const out = new Float32Array(1024 * 128).fill(4.2677393 / (2 * 4.5689974));
  const frames = Math.min(1024, 1 + Math.floor((x16.length - 400) / 160));
  const re = new Float64Array(512), im = new Float64Array(512);
  for (let f = 0; f < frames; f++) {
    re.fill(0); im.fill(0);
    let mean = 0;
    for (let i = 0; i < 400; i++) mean += x16[f * 160 + i] / 400;
    let last = x16[f * 160] - mean;
    for (let i = 0; i < 400; i++) {
      const v = x16[f * 160 + i] - mean;
      re[i] = (v - 0.97 * last) * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / 399));
      last = v;
    }
    fft(re, im);
    KALDI.forEach((row, m) => {
      let e = 0;
      for (const [k, w] of row) e += (re[k] ** 2 + im[k] ** 2) * w;
      out[f * 128 + m] = (Math.log(Math.max(1.1920929e-7, e)) + 4.2677393) / (2 * 4.5689974);
    });
  }
  return new ort.Tensor("float32", out, [1, 1024, 128]);
}

const options = { graphOptimizationLevel: "all", intraOpNumThreads: 3, enableCpuMemArena: false, logSeverityLevel: 3 };
let ast, labels, clapAudio, clapText, tokenizer;

const unit = v => { const n = Math.hypot(...v); return Float32Array.from(v, x => x / n); };

export async function tags(x, rate) {
  ast ??= await ort.InferenceSession.create(join(HERE, "ast/model.onnx"), options);
  labels ??= JSON.parse(readFileSync(join(HERE, "ast/config.json"))).id2label;
  const result = await ast.run({ [ast.inputNames[0]]: astFeatures(resample(x, rate, 16000)) });
  return [...result[ast.outputNames[0]].data].map((v, i) => [labels[i], 1 / (1 + Math.exp(-v))]);
}

export async function hear(x, rate) {
  clapAudio ??= await ort.InferenceSession.create(join(HERE, "clap/audio.onnx"), options);
  const feeds = { input_features: clapFeatures(resample(x, rate, 48000)) };
  if (clapAudio.inputNames.includes("is_longer")) feeds.is_longer = new ort.Tensor("bool", [false], [1, 1]);
  return unit((await clapAudio.run(feeds)).audio_embeds.data);
}

const CACHE = join(HERE, "clap/prompts.json");
const known = existsSync(CACHE) ? JSON.parse(readFileSync(CACHE)) : {};

export async function means(sentence) {
  if (!known[sentence]) {
    clapText ??= await ort.InferenceSession.create(join(HERE, "clap/text.onnx"), options);
    tokenizer ??= new Tokenizer(JSON.parse(readFileSync(join(HERE, "clap/tokenizer.json"))), {});
    const { ids } = tokenizer.encode(sentence);
    const wide = v => new ort.Tensor("int64", BigInt64Array.from(v, BigInt), [1, v.length]);
    const result = await clapText.run({ input_ids: wide(ids), attention_mask: wide(ids.map(() => 1)) });
    known[sentence] = [...unit(result.text_embeds.data)].map(v => +v.toFixed(5));
    writeFileSync(CACHE, JSON.stringify(known));
  }
  return known[sentence];
}

export const dot = (a, b) => a.reduce((total, v, i) => total + v * b[i], 0);

/** Repeats a short clip through ten seconds, the way one shows up in a real recording. */
export function spread(x, rate, every) {
  const out = new Float64Array(10 * rate);
  for (let at = 0; at + 0.3 < 10; at += every) {
    const start = Math.round(at * rate);
    for (let i = 0; i < x.length && start + i < out.length; i++) out[start + i] += x[i];
  }
  return out;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const files = process.argv.slice(2).filter(a => !a.startsWith("--"));
  const opt = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith("--")).map(a => { const [k, ...v] = a.slice(2).split("="); return [k, v.join("=") || true]; }));
  const report = {};
  for (const path of files) {
    const { rate, channels } = readWav(path);
    const raw = mono(channels);
    const x = raw.length > 6 * rate ? raw : spread(raw, rate, +(opt.every ?? Math.max(1.2, raw.length / rate + 0.3)));
    const entry = report[basename(path)] = {};
    if (opt.tags) entry.tags = (await tags(x, rate)).sort((a, b) => b[1] - a[1]).slice(0, +(opt.top ?? 8)).map(([n, v]) => [n, +v.toFixed(3)]);
    if (opt.want) {
      const all = Object.fromEntries(await tags(x, rate));
      entry.want = Object.fromEntries(opt.want.split("|").map(n => [n, +all[n].toFixed(3)]));
    }
    if (opt.say) {
      const sound = await hear(x, rate);
      const prompts = JSON.parse(readFileSync(opt.say, "utf8"));
      const scores = [];
      for (const p of prompts) scores.push([p, dot(sound, await means(p))]);
      const total = scores.reduce((s, [, v]) => s + Math.exp(v * 18.6), 0); // CLAP's own logit scale is about exp(2.92).
      entry.say = scores.sort((a, b) => b[1] - a[1]).map(([p, v]) => [p, +v.toFixed(3), +(Math.exp(v * 18.6) / total).toFixed(3)]);
    }
  }
  if (opt.json) writeFileSync(opt.json, JSON.stringify(report, null, 1));
  else for (const [name, entry] of Object.entries(report)) {
    console.log(`\n${name}`);
    if (entry.tags) console.log("  tags  " + entry.tags.map(([n, v]) => `${n} ${v}`).join(" | "));
    if (entry.want) console.log("  want  " + Object.entries(entry.want).map(([n, v]) => `${n} ${v}`).join(" | "));
    if (entry.say) for (const [p, v, share] of entry.say.slice(0, +(opt.top ?? 8))) console.log(`  ${v.toFixed(3)} ${(share * 100).toFixed(0).padStart(3)}%  ${p}`);
  }
}

