// Many moos near the ones the search liked, as WAVs with their numbers, to look for one far from the other pickups.
//   node herd.mjs OUT_FOLDER COW.json [--each=6] [--seed=1]
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
const audio = process.env.AUDIO ?? new URL("../tools/audio/", import.meta.url).href;
const { drive, mix, rise, scale, seeded, swing, turning, wav } = await import(audio + "dsp.mjs");
const { along, throat } = await import(audio + "voices.mjs");
export function moo(random, p) {
  const at = t => t / p.long, open = t => rise(at(t) - p.lips / p.long, 0.16) * (1 - p.shut * rise(at(t) - p.close, 1 - p.close));
  const pitch = along([[0, p.hz], [p.peak * p.long, p.hz * p.up], [p.hold * p.long, p.hz * (1 + (p.up - 1) * 0.8)], [p.long, p.hz * p.down]]);
  const growl = turning(), gain = t => rise(t, 0.03) * rise(p.long - t, 0.25) * (0.55 + 0.45 * open(t)) * (1 - p.growl * (0.5 + 0.5 * Math.sin(growl(p.beat))));
  const mouth = [[t => mix(p.f1a, p.f1b, open(t)), p.q, 1.2], [t => mix(p.f2a, p.f2b, open(t)), p.q * 1.3, 1.1], [p.f3, p.q * 1.6, 0.8 * p.tilt], [3700, 4, 0.5 * p.tilt]];
  return drive(throat(random, p.long, pitch, mouth, { gain, rough: t => p.rough * rise(at(t) - 0.5, 0.3), width: p.width, jitter: p.jitter, breath: p.breath }), p.push, 0.15);
}
const [out, list, ...rest] = process.argv.slice(2), opt = Object.fromEntries(rest.map(a => a.slice(2).split("=")));
mkdirSync(out, { recursive: true });
const each = +(opt.each ?? 6), luck = seeded("herd " + (opt.seed ?? 1)), all = {};
const save = (name, p) => {
  const x = moo(seeded("search 1"), p), both = swing(x, t => 0.6 * Math.cos(Math.PI * t / p.long));
  const top = Math.max(...both.map(s => s.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9)));
  writeFileSync(`${out}/${name}.wav`, wav(both.map(s => scale(s, 0.7 / top)))); all[name] = p;
};
JSON.parse(readFileSync(list, "utf8")).forEach((one, i) => {
  save(`m${i + 1}`, one.p);
  for (let k = 0; k < each; k++) {
    const p = { ...one.p };
    for (const n of Object.keys(p)) if (luck() < 0.45) p[n] = +(p[n] * 2 ** luck.between(-0.45, 0.45)).toPrecision(3);
    p.long = Math.min(1.25, Math.max(0.75, p.long)); p.shut = Math.min(0.97, p.shut); p.close = Math.min(0.92, p.close); p.hold = Math.min(0.92, Math.max(p.peak + 0.05, p.hold)); p.growl = Math.min(0.9, p.growl); p.down = Math.min(1.2, p.down);
    save(`m${i + 1}_${k + 1}`, p);
  }
});
writeFileSync(`${out}/herd.json`, JSON.stringify(all));