// Fetches the model ear's packages and models into the bench computer's own folder, then loads it.
import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const HUB = "https://huggingface.co/", AST = "Xenova/ast-finetuned-audioset-10-10-0.4593/resolve/main/", CLAP = "Xenova/clap-htsat-unfused/resolve/main/";
const WANTED = {
  "ast/config.json": AST + "config.json", "ast/model.onnx": AST + "onnx/model_quantized.onnx",
  "clap/tokenizer.json": CLAP + "tokenizer.json", "clap/audio.onnx": CLAP + "onnx/audio_model.onnx", "clap/text.onnx": CLAP + "onnx/text_model_quantized.onnx",
};

export async function ready() {
  const home = join(tmpdir(), "ear"), windows = process.platform === "win32";
  for (const d of ["", "ast", "clap"]) mkdirSync(join(home, d), { recursive: true });
  copyFileSync("lab/ear/ear.mjs", join(home, "ear.mjs"));
  if (!existsSync(join(home, "node_modules"))) {
    writeFileSync(join(home, "package.json"), '{"name":"ear","private":true,"type":"module"}');
    execFileSync(windows ? "npm.cmd" : "npm", ["install", "--silent", "onnxruntime-node@1.31.1", "@huggingface/tokenizers@0.3.0"], { cwd: home, stdio: "inherit", shell: windows });
  }
  for (const [name, from] of Object.entries(WANTED)) {
    if (existsSync(join(home, name))) continue;
    const got = await fetch(HUB + from);
    if (!got.ok) throw new Error(`${from}: ${got.status}`);
    writeFileSync(join(home, name), Buffer.from(await got.arrayBuffer()));
  }
  process.env.DSP = pathToFileURL(resolve("tools/audio/dsp.mjs")).href;
  return import(pathToFileURL(join(home, "ear.mjs")).href);
}
