// The weather behind the fight. It's a long way off, and nothing in it can hurt anybody, so it never sounds near.
import { add, blank, drive, fall, Filter, filter, make, mix, rise } from "../dsp.mjs";
import { outdoors, takes } from "../parts.mjs";
import { shake } from "../voices.mjs";

/** Thunder, two valleys away. It tears, rolls from one mesa to the next and grumbles off. */
function thunder(random) {
  const out = blank(3.2), torn = new Filter(), quick = shake(random, 60);
  add(out, make(0.5, t => torn.step(random.noise(), 260 + 900 * fall(t, 0.09), 0.8).low * (0.35 + 0.65 * Math.abs(quick())) * rise(t, 0.012) * fall(t, 0.1)), 0, 1.3);
  for (let k = 0, at = 0.05; at < 2.3; k++, at += random.between(0.26, 0.52)) {
    const boom = new Filter(), growl = new Filter(), rough = shake(random, 24), deep = random.between(95, 170), long = random.between(0.13, 0.24), soft = k ? random.between(0.05, 0.12) : 0.025;
    add(out, make(1.2, t => {
      const x = random.noise();
      return (boom.step(x, mix(deep * 0.6, deep * 2.4, fall(t, 0.1)), 1.1).low + 0.8 * growl.step(x, 2.6 * deep, 1).band * (0.6 + 0.4 * rough())) * rise(t, soft) * fall(t, long);
    }), at, 2.6 * fall(at, 0.95) * random.between(0.65, 1));
  }
  // The canyon has taken the edge off by the time it gets here.
  const far = filter(filter(drive(out, 1.6, 0.2), "low", 1300), "low", 1300);
  return outdoors([far], random, { gain: 0.1, near: 0.11, seconds: 1.6, bright: 700 })[0];
}

export default takes("thunder", 3, thunder, { dull: true });