// Fetches the speech recognisers into the bench computer's own folder and loads them.
import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

export async function ready() {
  const home = join(tmpdir(), "speech"), windows = process.platform === "win32";
  mkdirSync(home, { recursive: true });
  copyFileSync("lab/speech/speech.mjs", join(home, "speech.mjs"));
  if (!existsSync(join(home, "node_modules"))) {
    writeFileSync(join(home, "package.json"), '{"name":"speech","private":true,"type":"module"}');
    execFileSync(windows ? "npm.cmd" : "npm", ["install", "--silent", "@huggingface/transformers@4.3.2"], { cwd: home, stdio: "inherit", shell: windows });
  }
  return import(pathToFileURL(join(home, "speech.mjs")).href);
}
