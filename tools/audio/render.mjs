// Renders the game's sounds. The same code always gives the same bytes.
//   node tools/audio/render.mjs OUT            every clip, as a WAV file
//   node tools/audio/render.mjs OUT ko_ dig    only names that start with ko_ or dig
//   node tools/audio/render.mjs --pack [name]  the same, saved into game/audio for the game to play
// Packing runs Godot without a window. Set GODOT if it isn't where tools\quiet.py looks.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { RATE, filter, half, level, loudness, peak, round, scale, seeded, trim, wav } from "./dsp.mjs";

const LOUD = -14; // LUFS over a clip's loudest tenth of a second. The game's own table sets the mix.
const CEILING = 0.5; // Several clips can start on one tick, and in a browser nothing holds down their sum.
const HERE = fileURLToPath(new URL(".", import.meta.url));
const GAME = join(HERE, "../..");

// QOA is what Godot itself imports sound as: a fifth of the size of a WAV, and quick to start.
const PACKER = `extends SceneTree
func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	for file: String in DirAccess.get_files_at(folder):
		var clip := AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(folder.path_join(file)), {"compress/mode":2})
		var error := ResourceSaver.save(clip, "res://game/audio/%s.res" % file.get_basename())
		if error != OK:
			push_error(file + ": " + error_string(error))
			quit(1)
			return
	quit()
`;

const [first, ...wanted] = process.argv.slice(2);
if (!first) throw new Error("Say where to put the WAV files, or --pack: node tools/audio/render.mjs OUT [name ...]");
const packing = first === "--pack";
const out = packing ? mkdtempSync(join(tmpdir(), "bro-fu-audio-")) : first;
mkdirSync(out, { recursive: true });

const clips = [];
for (const file of readdirSync(join(HERE, "sfx")).sort()) {
  clips.push(...(await import(pathToFileURL(join(HERE, "sfx", file)))).default);
}

/**
 * `loud` moves a clip off the common level. `dull` halves its sample rate, and so its size, for a
 * sound with nothing much above 10 kHz. `light` takes the weight out of it: what people do all the time
 * has none, so that a kill, a clash or a falling rock is all that can be felt.
 */
function finish({ name, make, loud = LOUD, dull = false, light = false }) {
  // Seeded by name, so adding a sound never changes the others.
  const made = make(seeded(name));
  const channels = trim(light ? made.map(c => filter(filter(c, "high", 300), "high", 300)) : made);
  // A click is nearly all peak. It can lose 8 dB of that, and if it's still too quiet then, it stays so.
  const most = CEILING * level(8) / peak(...channels);
  let gain = 1, out = channels;
  for (let pass = 0; pass < 3; pass++) { // Rounding takes a little loudness too, so go back and make up for it.
    gain = Math.min(gain * level(loud - loudness(out)), most);
    out = channels.map(c => round(scale(c, gain), CEILING));
  }
  return dull ? out.map(half) : out;
}

for (const clip of clips) {
  if (wanted.length && !wanted.some(start => clip.name.startsWith(start))) continue;
  const channels = finish(clip), rate = clip.dull ? RATE / 2 : RATE;
  writeFileSync(join(out, `${clip.name}.wav`), wav(channels, rate));
  if (packing) continue;
  const full = clip.dull ? channels.map(c => Float64Array.from({ length: c.length * 2 }, (_, i) => c[i >> 1])) : channels;
  console.log(`${clip.name.padEnd(18)} ${(channels[0].length / rate).toFixed(2)} s  ${channels.length > 1 ? "stereo" : "mono  "}  `
    + `${loudness(full).toFixed(1)} LUFS  peak ${(20 * Math.log10(peak(...channels))).toFixed(1)} dB`);
}

if (packing) {
  const found = join(process.env.LOCALAPPDATA ?? "", "Programs/Godot-4.8/Godot_v4.8-stable_windows_arm64_console.exe");
  mkdirSync(join(GAME, "game/audio"), { recursive: true });
  const script = `${out}.gd`; // Outside the project, so the packer never ships with the game.
  writeFileSync(script, PACKER);
  const run = spawnSync(process.env.GODOT ?? found, ["--headless", "--path", GAME, "--script", script, "--", out], { encoding: "utf8" });
  rmSync(out, { recursive: true });
  rmSync(script);
  if (run.error || run.status) throw run.error ?? new Error(run.stdout + run.stderr);
  const known = new Set(clips.map(clip => `${clip.name}.res`));
  const packed = readdirSync(join(GAME, "game/audio")).filter(file => file.endsWith(".res"));
  for (const file of packed.filter(file => !known.has(file))) console.log(`${file} has no recipe any more. Delete it.`);
  const size = packed.reduce((sum, file) => sum + statSync(join(GAME, "game/audio", file)).size, 0);
  console.log(`game/audio holds ${packed.length} clips, ${(size / 1024).toFixed(0)} KB`);
}
