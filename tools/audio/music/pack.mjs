// Renders the music of a match in layers, or the one loop of the menus, and saves it into game/audio/.
//   node tools/audio/music/pack.mjs anthem [--only=calm,close] [--kept=FOLDER] [--wav=FOLDER]
//
// Godot can't write Ogg Vorbis, so ogg.py does, with the only package these tools need: `pip install
// soundfile`. Set PYTHON to the interpreter that has it. --only saves just those layers, --kept works as
// in play.mjs, and --wav also saves each layer uncompressed, for measuring.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { RATE, sum, wav } from "../dsp.mjs";
import { report } from "./desk.mjs";
import { load, loop, match } from "./play.mjs";

const HERE = fileURLToPath(new URL(".", import.meta.url)), GAME = join(HERE, "../../../game/audio");

const flags = Object.fromEntries(process.argv.slice(2).filter(word => word.startsWith("--")).map(word => word.slice(2).split("=")));
const [name] = process.argv.slice(2).filter(word => !word.startsWith("--"));
const only = flags.only?.split(","), scratch = flags.wav ?? mkdtempSync(join(tmpdir(), "bro-fu-music-"));
mkdirSync(scratch, { recursive: true });
try {
  const song = await load(name), layers = song.layers ? match(song, { kept: flags.kept }) : { [name]: loop(song, { kept: flags.kept }) };
  for (const [layer, sound] of Object.entries(layers)) {
    if (only && !only.includes(layer)) continue;
    const id = `anthem_${layer}`, from = join(scratch, `${id}.wav`), to = join(GAME, `${id}.ogg`);
    writeFileSync(from, wav(sound));
    const { status, error } = spawnSync(process.env.PYTHON ?? "python", [join(HERE, "ogg.py"), from, to], { stdio: "inherit" });
    if (status !== 0) throw error ?? new Error(`${id} was not encoded. See the note at the top of this file.`);
    console.log(`${id}: ${(sound[0].length / RATE).toFixed(3)} s, ${report(sound)}, ${(statSync(to).size / 1e6).toFixed(2)} MB`);
  }
  if (song.layers) {
    const together = names => [0, 1].map(side => sum(...names.map(layer => layers[layer][side])));
    console.log(`band and tune: ${report(together(["band", "tune"]))}\nwith everything: ${report(together(["band", "tune", "close"]))}`);
  }
} finally {
  if (!flags.wav) rmSync(scratch, { recursive: true });
}
