// Renders the part of a song that loops in the game and saves its layers into game/audio/.
//   node tools/audio/music/pack.mjs first-light [--kept=FOLDER] [--wav=FOLDER]
//
// Godot can't write Ogg Vorbis, so ogg.py does, with the only package these tools need: `pip install
// soundfile`. Set PYTHON to the interpreter that has it. --kept works as in play.mjs, and --wav also
// saves each layer uncompressed, for measuring.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { RATE, sum, wav } from "../dsp.mjs";
import { report } from "./desk.mjs";
import { load, loop } from "./play.mjs";

const HERE = fileURLToPath(new URL(".", import.meta.url)), GAME = join(HERE, "../../../game/audio");

const flags = Object.fromEntries(process.argv.slice(2).filter(word => word.startsWith("--")).map(word => word.slice(2).split("=")));
const [name] = process.argv.slice(2).filter(word => !word.startsWith("--"));
const layers = loop(await load(name), { kept: flags.kept });
const scratch = flags.wav ?? mkdtempSync(join(tmpdir(), "bro-fu-music-"));
mkdirSync(scratch, { recursive: true });
try {
  for (const [layer, sound] of Object.entries(layers)) {
    const id = `${name.replaceAll("-", "_")}_${layer}`, from = join(scratch, `${id}.wav`), to = join(GAME, `${id}.ogg`);
    writeFileSync(from, wav(sound));
    const { status, error } = spawnSync(process.env.PYTHON ?? "python", [join(HERE, "ogg.py"), from, to], { stdio: "inherit" });
    if (status !== 0) throw error ?? new Error(`${id} was not encoded. See the note at the top of this file.`);
    console.log(`${id}: ${(sound[0].length / RATE).toFixed(3)} s, ${report(sound)}, ${(statSync(to).size / 1e6).toFixed(2)} MB`);
  }
  console.log(`together: ${report([0, 1].map(side => sum(...Object.values(layers).map(layer => layer[side]))))}`);
} finally {
  if (!flags.wav) rmSync(scratch, { recursive: true });
}
