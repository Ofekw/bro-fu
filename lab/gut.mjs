// Recipes for lab/search.mjs --book=lab/gut.mjs: what a zombie does once it has caught someone.
import { Filter, TAU, add, blank, drive, fall, filter, make, mix, rise, turning } from "../tools/audio/dsp.mjs";
import { clunk } from "../tools/audio/parts.mjs";
import { along, shake, throat } from "../tools/audio/voices.mjs";

/** "Urp!" Something loose at the bottom of a throat flaps `hz` times a second, and the mouth opens on it. */
export function urp(random, p) {
  const long = p.long, wet = shake(random, p.wobble), pitch = along([[0, p.low], [p.when * long, p.hz], [0.65 * long, p.hz * p.sag], [long, p.hz * p.end]]);
  const mouth = along([[0, p.shut], [p.open * long, 1], [0.75 * long, p.late], [long, p.late * 0.7]]);
  const said = throat(random, long, t => Math.max(30, pitch(t) * (1 + p.sway * wet())), [[t => p.f1 * mouth(t), p.q, 1.1], [t => p.f2 * mouth(t), 1.5 * p.q, p.b2], [p.f3, 7, p.b3]], {
    gain: t => rise(t, 0.012) * Math.max(0, 1 - p.flutter + p.flutter * wet()) * rise(long - t, p.off * long), rough: () => p.rough, width: p.width, jitter: p.jitter, breath: p.breath,
  });
  return drive(said, p.push, 0.25);
}

/** Air and soup through tight lips: a hiss that climbs, torn up by bubbles, and a pop when it's all in. */
export function slurp(random, p) {
  const long = p.long, out = blank(long + 0.05), one = new Filter(), two = new Filter(), wet = shake(random, p.wobble), suck = turning();
  const hz = t => p.from * (p.to / p.from) ** ((t / long) ** p.curve), gain = t => rise(t, 0.015) * mix(p.soft, 1, t / long) * rise(long - t, 0.015);
  add(out, make(long, t => {
    const h = hz(t), lips = Math.max(0, 1 - p.torn + p.torn * Math.sin(TAU * (p.flap + p.faster * t / long) * t) + 0.5 * wet());
    const air = one.step(random.noise(), h, p.q).band + p.second * two.step(random.noise(), Math.min(12000, 2.4 * h), 1.5 * p.q).band;
    return (air * Math.sqrt(p.q) + p.whistle * Math.sin(suck(h))) * lips * gain(t);
  }), 0, 1);
  // Bubbles: each one sings for a few milliseconds and goes up as it bursts.
  for (let at = 0.01; at < long - 0.01; at += random.wait(p.many)) {
    const h = hz(at) * random.between(1 - p.spread, 1 + p.spread), tau = p.short * random.between(0.6, 1.4), turn = turning();
    add(out, make(5 * tau, t => Math.sin(turn(h * (1 + p.climb * t / tau))) * rise(t, 0.001) * fall(t, tau)), at, p.bubbles * random.between(0.3, 1) * gain(at));
  }
  return add(drive(out, p.push, 0.1), clunk(random, 0.6 * p.to, { tau: 0.006, bright: 0.9 }), long, p.pop);
}

const noises = ["a frog croaking", "a motorcycle", "a slide whistle", "a drop of water", "a man shouting", "a duck quacking", "a synthesizer", "a monster growling", "a chair scraping", "a door creaking", "a car engine", "a siren", "a bird chirping", "a laser gun",
  "a zipper", "tape being torn", "wind blowing", "a cartoon spring", "a trumpet", "someone snoring", "a fart", "a pig grunting", "an old computer game"];
export default {
  burp: {
    numbers: {
      long: [0.2, 0.36], low: [50, 160, 1], hz: [75, 240, 1], when: [0.08, 0.5], sag: [0.6, 1.1], end: [0.35, 0.95], shut: [0.4, 1], open: [0.05, 0.5], late: [0.55, 1.2], f1: [380, 950, 1], f2: [850, 1900, 1], f3: [2200, 3400, 1], q: [1.5, 7, 1], b2: [0.4, 1.8, 1], b3: [0.2, 2, 1],
      sway: [0, 0.35], wobble: [12, 60, 1], flutter: [0, 0.7], off: [0.05, 0.4], rough: [0, 0.75], width: [0.03, 0.2, 1], jitter: [0.01, 0.3, 1], breath: [0.05, 1.2, 1], push: [1.2, 6, 1],
    },
    tags: ["Burping, eructation"], says: ["someone burping loudly", "a loud burp"], others: noises, build: (random, p) => urp(random, p),
  },
  slurp: {
    numbers: {
      long: [0.26, 0.38], from: [300, 1400, 1], to: [1600, 6000, 1], curve: [0.5, 2.6], soft: [0.3, 1], q: [0.8, 9, 1], second: [0, 1], whistle: [0, 0.8], torn: [0, 0.7], flap: [15, 60, 1], faster: [-10, 60], wobble: [15, 90, 1],
      many: [0.004, 0.03, 1], spread: [0.05, 0.6], short: [0.002, 0.012, 1], climb: [0, 0.4], bubbles: [0.1, 2.5, 1], push: [1, 3, 1], pop: [0, 1],
    },
    tags: [], says: ["someone slurping noodles", "someone slurping soup loudly", "sucking up the last of a drink through a straw"], others: noises.filter(s => s !== "a pig grunting"), build: (random, p) => slurp(random, p),
  },
};
