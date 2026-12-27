// The bros' voices, as lab/search.mjs looks for them: node lab/search.mjs OUT/search chosen --book=lab/bros_book.mjs
// One mouth has to do for everything a bro says. Two models judge every line the way the game will have it: one looks for
// the word in it, the other for somebody saying it.
import { fork } from "node:child_process";
import { fileURLToPath } from "node:url";
import { RATE, clamp, filter, peak, scale, seeded } from "../tools/audio/dsp.mjs";
import { accepts, asks, pounds, radio, reports, roar, shrug, sobs, states } from "../tools/audio/sfx/bros.mjs";
import { BRO } from "./brofu.mjs";

const TALK = ["Speech", "Male speech, man speaking", "Conversation", "Narration, monologue"], SHOUT = ["Shout", "Yell", "Bellow", "Battle cry", "Whoop", "Screaming"];

/** The numbers of a mouth in the order the recipes want them. */
export const shaped = p => ({
  ...p, r: [p.r1, p.r2, p.r3, p.rl], o: [p.o1, p.o2, p.o3], shut: [p.u1, p.u2], q: [p.q1, p.q2, p.q3], bright: [p.l2, p.l3, p.l4],
});

/** How hard a voice is pushed, in dB: what lies above 1 kHz against what lies below it. About -20 for a soft voice, -12 for
 * an ordinary one and -3 to +3 for a shout, however loud the recording is. */
export function pushed(x) {
  const power = y => y.reduce((all, v) => all + v * v, 1e-12);
  return 10 * Math.log10(power(filter(filter(x, "high", 1000), "high", 1000)) / power(filter(filter(x, "low", 1000), "low", 1000)));
}

let other;
const answer = () => new Promise((done, fail) => { other.once("message", done); other.once("exit", code => fail(new Error(`the ear left with ${code}`))); });
/** The ear is another process. This one may only end while it isn't waiting for an answer. */
async function ask(question) {
  if (!other) {
    other = fork(fileURLToPath(new URL("ear_child.mjs", import.meta.url)), [], { serialization: "advanced" });
    other.setMaxListeners(0);
    await answer();
    other.unref();
  }
  other.channel.ref();
  const got = answer();
  other.send(question);
  const all = await got;
  other.channel.unref();
  return all;
}

async function like(x, labels) {
  const all = await ask({ x, rate: RATE, seconds: Math.max(1.3, x.length / RATE + 0.35) }), v = clamp(Math.max(...all.filter(([n]) => labels.includes(n)).map(([, v]) => v)), 1e-5, 1 - 1e-5);
  return [Math.log(v / (1 - v)), [...all].sort((a, b) => b[1] - a[1])[0][0]];
}

const speaks = (numbers, lines) => ({
  word: "bro", numbers, names: lines.map(l => l.name),
  async judge(p, seed, listen) {
    const who = shaped(p), got = [];
    for (const { name, make, word = "bro", right, wrong, labels = TALK, effort } of lines) {
      // The seeds are the names of the clips, so the take that's tried here is the very one that ships.
      const raw = make(seeded(seed > 1 ? `${name} ${seed}` : name), who), x = scale(raw, 0.5 / peak(raw)), clip = listen.ready(x, RATE);
      const heard = right ? await listen.phrase(clip, right, wrong) : await listen.syllable(clip, word);
      const [man, top] = heard.odds > -5 ? await like(x, labels) : [-7, "-"];
      const force = pushed(x), short = effort === undefined ? 0 : Math.max(0, effort - force);
      got.push({ name, x, man, top, force, short, ...heard });
    }
    const mean = f => got.reduce((t, g) => t + f(g), 0) / got.length;
    return {
      p, seed, good: +mean(g => g.sure).toFixed(3), bad: +mean(g => g.man).toFixed(1), late: 0, score: mean(g => clamp(g.odds, -12, 6) + 0.3 * clamp(g.fit, -10, 20) + 0.6 * clamp(g.man, -7, 0) - 0.5 * g.short),
      labels: Object.fromEntries(got.map(g => [g.name, `${g.best} / ${g.top} ${g.man.toFixed(1)} / ${g.force.toFixed(0)} dB`])), sides: got.map(g => g.x),
    };
  },
});

export default {
  chosen: speaks({ hz: [110, 128, 1], ...BRO, lips: [0.012, 0.05], breath: [0.5, 1.3, 1], push: [1, 1.6, 1], width: [0.06, 0.13, 1] }, [
    { name: "says_chosen_ko_1", make: (random, who) => shrug(random, who, 0) },
    { name: "says_chosen_robbed_1", make: (random, who) => accepts(random, who, 0) },
  ]),
  brotocol: speaks({ hz: [104, 140, 1], ...BRO, lips: [0.012, 0.05], breath: [0.05, 0.5, 1], jitter: [0.001, 0.01, 1] }, [
    { name: "says_brotocol_ko_1", make: (random, who) => radio(states(random, who, 0)), labels: [...TALK, "Radio"] },
    { name: "says_brotocol_robbed_1", make: (random, who) => radio(asks(random, who, 0)), labels: [...TALK, ...SHOUT, "Radio"] },
  ]),
  // He shouts, so his mouth is wide open, his note is high for a man of his size, and there's an edge to it.
  broblem: speaks({
    hz: [180, 290, 1], cry: [0.62, 1], rough: [0.05, 0.6], ...BRO, lips: [0.012, 0.05], r1: [340, 600, 1], o1: [520, 800, 1], o2: [860, 1300, 1],
    breath: [0.08, 0.7, 1], push: [2, 7, 1], width: [0.018, 0.07, 1], l2: [0.8, 3, 1], l3: [0.5, 2.8, 1], l4: [0.15, 1.6, 1],
  }, [
    { name: "says_broblem_ko_1", make: (random, who) => roar(random, who, 0), labels: SHOUT, effort: -1 },
    { name: "says_broblem_robbed_1", make: (random, who) => sobs(random, who, 0), labels: [...TALK, ...SHOUT, "Crying, sobbing", "Wail, moan", "Whimper", "Laughter"], effort: -6 },
    { name: "says_broblem_win_1", make: (random, who) => pounds(random, who), labels: SHOUT, effort: -1 },
  ]),
  // He has one note and one word, the same in every clip.
  bro800: speaks({ can: [0.2, 0.75], late: [0.002, 0.006, 1], ...BRO, lips: [0.012, 0.05], breath: [0.03, 0.4, 1], push: [1, 3.4, 1] }, [
    { name: "says_bro800", make: (random, who) => reports(random, { ...who, hz: 82.41, jitter: 0 }), labels: [...TALK, "Speech synthesizer"] },
  ]),
};
