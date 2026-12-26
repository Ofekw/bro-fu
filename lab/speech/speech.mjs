// What two speech recognisers make of a clip. Neither is an ear: they only say which sounds of speech fit best.
import { AutoModelForCTC, Tensor, env, pipeline } from "@huggingface/transformers";
import { join } from "node:path";

env.cacheDir = join(import.meta.dirname, "models");
const SOUNDS = "onnx-community/wav2vec2-lv-60-espeak-cv-ft-ONNX", WORDS = "onnx-community/whisper-small.en";
const HZ = 16000;

/** One channel at 16 kHz, with silence round it. */
export function ready(x, rate, { before = 0.35, after = 0.45 } = {}) {
  const cut = Math.min(1, HZ / rate) * 0.94, wide = Math.ceil(24 / cut), many = Math.floor(x.length * HZ / rate);
  const out = new Float32Array(many + Math.round((before + after) * HZ)), start = Math.round(before * HZ);
  let top = 1e-9;
  for (let i = 0; i < many; i++) {
    const at = i * rate / HZ, first = Math.max(0, Math.ceil(at - wide)), last = Math.min(x.length - 1, Math.floor(at + wide));
    let total = 0;
    for (let k = first; k <= last; k++) {
      const d = at - k, sinc = d ? Math.sin(Math.PI * cut * d) / (Math.PI * d) : cut;
      total += x[k] * sinc * (0.5 + 0.5 * Math.cos(Math.PI * d / wide));
    }
    out[start + i] = total;
    top = Math.max(top, Math.abs(total));
  }
  for (let i = 0; i < out.length; i++) out[i] = out[i] / top * 0.6;
  return out;
}

let model, ids, names;
async function sounds(x) {
  if (!model) {
    model = await AutoModelForCTC.from_pretrained(SOUNDS, { dtype: "q8" });
    ids = await (await fetch(`https://huggingface.co/${SOUNDS}/resolve/main/vocab.json`)).json();
    names = Object.fromEntries(Object.entries(ids).map(([k, v]) => [v, k]));
  }
  const mean = x.reduce((t, v) => t + v, 0) / x.length, dev = Math.sqrt(x.reduce((t, v) => t + (v - mean) ** 2, 0) / x.length + 1e-7);
  const { logits } = await model({ input_values: new Tensor("float32", x.map(v => (v - mean) / dev), [1, x.length]), attention_mask: new Tensor("int64", new BigInt64Array(x.length).fill(1n), [1, x.length]) });
  const [, frames, size] = logits.dims, rows = [];
  for (let t = 0; t < frames; t++) {
    const row = Float64Array.from(logits.data.subarray(t * size, (t + 1) * size)), top = Math.max(...row);
    const all = Math.log(row.reduce((s, v) => s + Math.exp(v - top), 0)) + top;
    rows.push(row.map(v => v - all));
  }
  return rows;
}

const plus = (a, b) => a === -Infinity ? b : b === -Infinity ? a : Math.max(a, b) + Math.log1p(Math.exp(-Math.abs(a - b)));

/** How likely it is that these sounds were said, whenever each of them came. */
function chance(rows, said) {
  const path = [0, ...said.flatMap(s => [ids[s], 0])];
  let now = path.map((s, i) => i < 2 ? rows[0][s] : -Infinity);
  for (let t = 1; t < rows.length; t++) {
    now = path.map((s, i) => {
      let best = plus(now[i], i ? now[i - 1] : -Infinity);
      if (i > 1 && s && s !== path[i - 2]) best = plus(best, now[i - 2]);
      return best + rows[t][s];
    });
  }
  return plus(now.at(-1), now.at(-2));
}

const OPEN = ["", "b", "p", "d", "t", "ɡ", "k", "f", "v", "m", "n", "w", "ɹ", "l", "h", "j", "s", "z", "θ", "b ɹ", "p ɹ", "d ɹ", "t ɹ", "ɡ ɹ", "k ɹ", "f ɹ", "θ ɹ", "b l", "p l", "f l", "ɡ l", "k l", "s l", "f j", "p j", "h j", "b w"];
const VOWEL = ["oʊ", "o", "oː", "əʊ", "ɔː", "ɑː", "a", "aʊ", "aɪ", "ʌ", "ə", "ɜː", "ʊ", "uː", "u", "iː", "ɪ", "eɪ", "ɛ", "æ", "ɔɪ"];
const SHUT = ["", "m", "n", "l", "t", "d", "k", "p", "v", "z", "f", "s"];
const WORD = {
  bro: { open: ["b ɹ"], vowel: ["oʊ", "o", "oː", "əʊ"], shut: ["", "f", "v"] }, fu: { open: ["f"], vowel: ["uː", "u"] },
  huh: { open: ["h"], vowel: ["ʌ", "ə", "ɜː"] }, hey: { open: ["h"], vowel: ["eɪ", "ɛ"] },
  ow: { open: [""], vowel: ["aʊ", "a", "ɑː"] }, oof: { open: [""], vowel: ["uː", "u", "ʊ"], shut: ["f", "v"] },
};

/** Whether it knows how the word is said. */
export const knows = word => word in WORD;

/** The likeliest words of one syllable, how sure it is of the one that was meant, and how well anything fits. */
export async function syllable(x, meant) {
  const rows = await sounds(x), all = [];
  for (const open of OPEN) for (const vowel of VOWEL) for (const shut of SHUT) {
    const said = [open, vowel, shut].filter(Boolean).join(" ").split(" ");
    if (said.every(s => s in ids)) all.push({ open, vowel, shut, fit: chance(rows, said) });
  }
  all.sort((a, b) => b.fit - a.fit);
  const total = all.reduce((t, w) => plus(t, w.fit), -Infinity), want = WORD[meant];
  const right = all.filter(w => want.open.includes(w.open) && want.vowel.includes(w.vowel) && (want.shut ?? [""]).includes(w.shut)).reduce((t, w) => plus(t, w.fit), -Infinity);
  const wrong = all.filter(w => !(want.open.includes(w.open) && want.vowel.includes(w.vowel) && (want.shut ?? [""]).includes(w.shut))).reduce((t, w) => plus(t, w.fit), -Infinity);
  let free = [], was = 0;
  for (const row of rows) {
    let top = 0;
    row.forEach((v, i) => { if (v > row[top]) top = i; });
    if (top && top !== was) free.push(names[top]);
    was = top;
  }
  const quiet = rows.reduce((t, row) => t + row[0], 0);
  return {
    sure: Math.exp(right - total), odds: right - wrong, fit: right - quiet, free: free.join(" "),
    best: all.slice(0, 5).map(w => `${(w.open + " " + w.vowel + " " + w.shut).replaceAll(" ", "")} ${(100 * Math.exp(w.fit - total)).toFixed(0)}%`).join(", "),
  };
}

/** The same for "bro-fu": each half against everything else that could stand in its place. */
export async function move(x) {
  const rows = await sounds(x), bros = ["oʊ", "o", "oː", "əʊ"].map(v => ["b", "ɹ", v]), fus = [["f", "uː"], ["f", "u"]];
  const joined = bros.flatMap(a => fus.map(b => [a, b, chance(rows, [...a, ...b])])).sort((a, b) => b[2] - a[2]);
  const all = joined.reduce((t, w) => plus(t, w[2]), -Infinity), [[first, second]] = joined;
  const others = (closes, build, mine) => {
    const list = [];
    for (const open of OPEN) for (const vowel of VOWEL) for (const shut of closes) {
      const said = [open, vowel, shut].filter(Boolean).join(" ").split(" ");
      if (said.every(s => s in ids)) list.push({ name: said.join(""), fit: chance(rows, build(said)), mine: mine(open, vowel, shut) });
    }
    list.sort((a, b) => b.fit - a.fit);
    const sum = keep => list.filter(w => w.mine === keep).reduce((t, w) => plus(t, w.fit), -Infinity), right = sum(true), wrong = sum(false), total = plus(right, wrong);
    return { odds: right - wrong, sure: Math.exp(right - total), best: list.slice(0, 4).map(w => `${w.name} ${(100 * Math.exp(w.fit - total)).toFixed(0)}%`).join(", ") };
  };
  const bro = others([""], said => [...said, ...second], (o, v) => o === "b ɹ" && ["oʊ", "o", "oː", "əʊ"].includes(v));
  const fu = others(["", "m", "l", "t"], said => [...first, ...said], (o, v, s) => o === "f" && ["uː", "u"].includes(v) && !s);
  return { bro, fu, fit: all - rows.reduce((t, row) => t + row[0], 0) };
}

/** The same for a longer word: how sure it is of any of the right ones, each written as sounds with spaces between them, against all the others. */
export async function phrase(x, right, wrong) {
  const rows = await sounds(x), known = s => s.split(" ").every(c => c in ids), fit = s => [s, chance(rows, s.split(" "))];
  const yes = right.filter(known).map(fit), no = wrong.filter(known).map(fit), sum = list => list.reduce((t, w) => plus(t, w[1]), -Infinity), all = plus(sum(yes), sum(no));
  let free = [], was = 0;
  for (const row of rows) {
    let top = 0;
    row.forEach((v, i) => { if (v > row[top]) top = i; });
    if (top && top !== was) free.push(names[top]);
    was = top;
  }
  const best = [...yes, ...no].sort((a, b) => b[1] - a[1]).slice(0, 5).map(w => `${w[0].replaceAll(" ", "")} ${(100 * Math.exp(w[1] - all)).toFixed(0)}%`).join(", ");
  return { sure: Math.exp(sum(yes) - all), odds: sum(yes) - sum(no), fit: sum(yes) - rows.reduce((t, row) => t + row[0], 0), free: free.join(" "), best };
}

let writer;
/** What the other one, which nothing here is tuned on, writes down. */
export async function written(x) {
  writer ??= await pipeline("automatic-speech-recognition", WORDS, { dtype: "q8" });
  return (await writer(x)).text.trim();
}
