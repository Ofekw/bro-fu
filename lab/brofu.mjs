// The two words of the Bro-Fu. Every number of the mouth can be looked for by lab/search.mjs.
import { TAU, add, blank, drive, fall, filter, Filter, make, mix, rise, sum } from "../tools/audio/dsp.mjs";
import { along, throat } from "../tools/audio/voices.mjs";

const mouth = (p, one, two, three) => [[one, p.q1, 1.1], [two, p.q2, p.l2], [three, p.q3, p.l3], [3450, 10, p.l4], [4300, 8, 0.6 * p.l4]];
const VOICE = {
  q1: [3, 9, 1], q2: [4, 14, 1], q3: [5, 16, 1], l2: [0.6, 2.6, 1], l3: [0.25, 1.8, 1], l4: [0.08, 0.8, 1],
  width: [0.035, 0.13, 1], breath: [0.08, 0.7, 1], jitter: [0.003, 0.02, 1], push: [1.2, 4, 1],
};

export const BRO = {
  lips: [0.012, 0.07], hum: [0.03, 0.4, 1], pop: [0.05, 0.9, 1], curl: [0.015, 0.1], glide: [0.03, 0.11],
  r1: [290, 480, 1], r2: [850, 1350, 1], r3: [1300, 1850, 1], rl: [0.35, 0.9], o1: [430, 680, 1], o2: [780, 1200, 1], o3: [2100, 2750, 1], u1: [300, 500, 1], u2: [620, 1000, 1], ...VOICE,
};

/** "Bro": lips shut, lips open, a tongue curled back for the r, and an oh that closes on its way out. */
export function bro(random, p, long, hz, gain) {
  const a = p.lips, b = a + 0.014, c = b + p.curl, d = c + p.glide, z = Math.max(long, d + 0.02);
  const one = along([[0, 230], [a, 240], [b, p.r1 * 0.9], [c, p.r1], [d, p.o1], [mix(d, z, 0.35), p.o1], [z, p.u1]]);
  const two = along([[0, 650], [a, 680], [b, p.r2 * 0.88], [c, p.r2], [d, p.o2], [mix(d, z, 0.35), p.o2 * 0.97], [z, p.u2]]);
  const three = along([[0, 1900], [a, 1800], [b, p.r3 * 1.02], [c, p.r3], [d, p.o3], [z, p.o3 * 0.98]]);
  const level = along([[0, 0], [0.006, p.hum], [a, p.hum], [b, p.rl], [c, p.rl], [d, 1], [z, 1]]);
  const out = drive(throat(random, long, hz, mouth(p, one, two, three), { gain: t => level(t) * gain(t), width: p.width, breath: p.breath, jitter: p.jitter }), p.push, 0.18);
  const lips = add(make(0.03, t => Math.sin(TAU * (190 - 1500 * t) * t) * fall(t, 0.006) * rise(t, 0.001)), filter(make(0.012, t => random.noise() * fall(t, 0.002)), "band", 850, 0.9), 0, 1.2);
  return add(out, lips, a - 0.002, p.pop);
}

export const FU = {
  teeth: [0.05, 0.16], air: [2600, 9000, 1], airq: [0.3, 1.1, 1], edge: [1100, 2600, 1], edges: [0.05, 0.6, 1], loud: [0.12, 0.9, 1], lap: [0, 0.03], open: [0.015, 0.06],
  f1: [280, 440, 1], f2a: [850, 1500, 1], f2b: [620, 1150, 1], f3: [1950, 2650, 1], ...VOICE,
};

/** "Fu": teeth on a lip, and then all of it. */
export function fu(random, p, long, hz, gain) {
  const s = p.teeth, z = s + long, high = new Filter(), low = new Filter();
  const word = throat(random, long, hz, mouth(p, along([[0, p.f1 * 0.9], [p.open, p.f1], [long, p.f1 * 0.96]]), along([[0, p.f2a], [p.open * 2, p.f2b], [long, p.f2b * 0.94]]), along([[0, p.f3 * 0.95], [long, p.f3]])), {
    gain: t => rise(t, 0.012) * gain(t), width: p.width, breath: p.breath, jitter: p.jitter,
  });
  const out = add(blank(z), drive(word, p.push, 0.18), s - p.lap);
  return add(out, make(s, t => { const x = random.noise(); return (high.step(x, p.air, p.airq).band + p.edges * low.step(x, p.edge, 0.8).band) * rise(t, 0.35 * s) * rise(s - t, 0.012); }), 0, p.loud);
}
