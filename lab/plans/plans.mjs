// Writes the timetables tests\record.gd plays, one before and one after for every group of sounds. Each cue has a
// `label`, so the pictures can name it. Where both versions answer the same event, both get the same line.
//   node plans.mjs
import { writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const CENTRE = [640, 360], FOUR = [[230, 520], [520, 300], [790, 430], [1060, 250]];
const SUITS = ["spin", "hype", "comet", "skip", "buzz", "cash", "orbit", "lag"], GUNS = ["temp", ...SUITS];
const WORLDS = ["float", "heavy", "flip", "rush", "slow"];
const PATTERNS = ["heavy", "fan", "echo", "back", "stack", "pincer"], EFFECTS = ["push", "pull", "lift", "frost", "haste"];
const ANIMALS = ["coyote", "rooster", "donkey", "goat"];
const power = (family, pattern = 0, effect = 0) => family ? family + 8 * pattern + 48 * effect : 0;

/** Spaces rows out. A row is [label, seconds until the next, old, new]; a side is a list of cues or nothing. */
function plan(name, rows, music = false) {
  const sides = [[], []];
  let at = 0.5;
  for (const [label, gap, ...both] of rows) {
    both.forEach((cues, side) => (cues ?? []).forEach((cue, i) => {
      const { after = 0, ...rest } = cue;
      sides[side].push({ tick: Math.round((at + after) * 60), at: CENTRE, ...rest, ...(i ? {} : { label }) });
    }));
    at += gap;
  }
  sides.forEach((cues, side) => writeFileSync(`${HERE}/${name}-${["old", "new"][side]}.json`, JSON.stringify({ ticks: Math.round((at + 1) * 60), music, cues })));
  console.log(name.padEnd(9), `${rows.length} moments, ${(at + 1).toFixed(0)} s`);
}

const event = (kind, value = 0, more = {}) => ({ kind, value, ...more }), cue = (name, more = {}) => ({ cue: name, ...more });
/** The creaks of an arm that's held back until then, as _strain() in sound.gd plays them. */
function strain(until) {
  const creaks = [];
  for (let t = 0.3; t < until - 0.02;) {
    const tight = Math.min((t - 0.25) / 1.25, 1) ** 1.6, higher = 2.1 ** tight;
    creaks.push(cue("strain", { after: t, lift: 4 * tight, pitch: higher }));
    t += Math.ceil(60 / 6 / higher) / 60;
  }
  return creaks;
}
const same = (label, gap, ...cues) => [label, gap, cues, cues];

const suit = i => [event("pickup", i + 1)], world = i => [event("world", i + 1)];
const shells = [cue("ammo_shell"), cue("ammo_shell", { after: 0.055, pitch: 1.07 }), cue("ammo_full", { after: 0.095 })];
plan("pickups", [
  ...SUITS.map((name, i) => [name, 1.6, suit(i), [cue(`suit_${name}`)]]),
  ...WORLDS.map((name, i) => [name, 1.8, world(i), world(i)]),
  ["ammo", 1.4, [event("ammo", 2)], shells],
  ["gong", 1.6, [], [cue("gong_world")]],
  ["four at once", 2, [0, 2, 5, 7].map((i, seat) => event("pickup", i + 1, { at: FOUR[seat] })), [0, 2, 5, 7].map((i, seat) => cue(`suit_${SUITS[i]}`, { at: FOUR[seat] }))],
]);

const cast = (family, pattern, effect, more) => event("cast", power(family, pattern, effect), more);
// The shots a pattern holds back tell the game when they leave. The old one has nothing to say to that.
const LATE = { echo: [0.37], stack: [0.21, 0.51], pincer: [0.16] };
plan("shots", [
  ...GUNS.map((name, i) => same(name, 1.3, cast(i))),
  // Heavy is every suit's first pattern, so the line above has it already.
  ...PATTERNS.slice(1).map((name, i) => same(`spin ${name}`, 1.5, cast(1, i + 1), ...(LATE[name] ?? []).map(after => event("volley", power(1, i + 1), { after, at: name === "pincer" ? [950, 360] : CENTRE })))),
  ...EFFECTS.map((name, i) => same(`cash ${name}`, 1.3, cast(6, 1, i))),
  same("four guns at once", 1.6, ...[0, 2, 5, 7].map((i, seat) => cast(i, 0, 0, { at: FOUR[seat] }))),
  same("one gun four times at once", 1.6, ...FOUR.map(at => cast(3, 0, 0, { at }))),
]);
plan("hits", [
  same("block", 1.2, event("absorb")), same("perfect block", 1.3, event("perfect")), same("shield breaks", 1.4, event("hit")),
  same("dodged", 1, event("dodge")), same("shot meets rock", 1, event("cover")), same("small hole", 1.2, event("dig", 22)),
  same("usual hole", 1.2, event("dig", 28)), same("big hole", 1.4, event("dig", 44)), same("disc caught", 1, event("catch", 1)),
  same("disc turns", 1.2, event("comeback", 1)), same("comet bursts", 1.4, event("burst", 3)), same("clock blows up", 1.4, event("burst", 8)), same("coin bounces", 1, event("bounce", 6)),
  same("four blocks at once", 1.4, ...FOUR.map(at => event("absorb", 0, { at }))), same("four holes at once", 1.6, ...FOUR.map(at => event("dig", 28, { at }))),
]);
plan("arena", [
  ...["jump", "flip", "kick", "land"].map(kind => same(kind, 0.9, event(kind))),
  ...[["dash", "level"], ["dash up", "up"], ["dash down", "down"]].map(([label, way]) => [label, 0.9, [event("dash")], [event("dash"), cue(`rush_${way}`, { after: 0.05 })]]),
  ...["launch", "warp", "return"].map(kind => same(kind, 1.2, event(kind))),
  same("glass cracks, then breaks", 2, event("crack"), event("glass", 0, { after: 0.68 })),
  same("spikes wind up, then rise", 2.4, event("teeth"), event("spikes", 0, { after: 1.05 })),
  same("last stand", 2.4, event("warning")),
  ...WORLDS.map((name, i) => same(`${name} is coming`, 2.6, event("omen", i + 1), event("world", i + 1, { after: 1 }))),
  ["the canyon turns", 3.2, [event("world", 3, { after: 1 })], [cue("omen_swing"), cue("world_swing", { after: 1 }), cue("turned_swing", { after: 1.7 })]],
  same("four jump at once", 1, ...FOUR.map(at => event("jump", 0, { at }))),
  ["the canyon rolls", 3.4, [event("world", 3, { after: 1 })], [cue("omen_roll"), cue("world_roll", { after: 1 }), cue("turned_roll", { after: 1.7 })]],
]);
plan("jobs", [
  ["hot rock scores", 1.2, [event("point", 1)], [cue("point_desk")]],
  ["gate run scores", 1.4, [event("point", 2), event("move")], [cue("point_run"), event("move")]],
  ["gold rush scores", 1.2, [event("point", 3)], [cue("point_pay")]],
  same("gold picked up", 1.2, event("carry")), same("gold dropped", 1.6, event("drop")),
  ["gong swells, then rings", 2.6, [], [cue("swell"), cue("gong_world", { after: 1.2 })]],
]);
plan("rounds", [
  ["counted in", 2, [event("go", 0, { after: 0.6 })], [cue("count"), event("go", 0, { after: 0.6 })]],
  ...ANIMALS.map((name, i) => same(`${name}'s side wins the map`, 2, event("result", 0, { actor: i }))),
  same("nobody wins the map", 2, event("result", 0, { actor: -1 })),
  same("the match is won", 4, event("done", 0, { actor: 0 })),
  ["two at once", 1.4, [], [cue("five")]],
  ...["tap", "press", "back", "flip", "no", "join", "pause", "play"].map(name => [`menu ${name}`, 0.8, [], [cue(`menu_${name}`)]]),
  ...ANIMALS.map(name => [`${name} calls`, 0.8, [], [cue(`call_${name}`)]]),
]);
const fists = [
  ["punch thrown", 1.4, event("windup"), event("punch", 0, { after: 0.29 })],
  ["punches meet", 1.6, event("windup"), event("punch", 0, { after: 0.29 }), event("clash", 0, { after: 0.36 })],
  ["gun thrown, hits a head", 1.8, event("throw"), event("clonk", 0, { after: 0.4 })],
  ["gun thrown, hits rock", 1.4, event("throw"), cue("clatter", { after: 0.45 })],
  ["knocked out by a punch", 2, event("ko"), cue("how_punch", { after: 0.14 }), event("loot", 2)],
  ["dive that misses", 1.6, cue("dive", { holds: 0.42 }), event("thud", 0, { after: 0.42 })],
  ["dive that lands", 2, cue("dive", { holds: 0.35 }), event("stomp", 0, { after: 0.35 }), event("ko", 0, { after: 0.35 }), cue("how_stomp", { after: 0.49 })],
  ["arm held back", 1.6, event("windup"), ...strain(1.5)],
];
plan("brawl", fists.map(([label, gap, ...cues]) => [label, gap, cues.filter(c => c.kind === "ko"), cues]));
const heads = [
  ["knocked out, head comes off", 2, event("ko"), event("pop", 0, { after: 0.08 }), cue("how_spin", { after: 0.5 })],
  ["hops along", 1.6, ...[0, 1, 2, 3].map(k => event("hop", 0, { after: k / 3 }))],
  ["leap winds up, then goes", 1.8, event("coil"), event("leap", 0, { after: 0.55 })],
  ["booted away", 1.3, event("punt")],
  ["bowls a rival over", 1.4, event("butt")],
  ["carried home", 1.8, event("rescue")],
  ["caught in mid-air", 2, event("rescue", 1)],
  ["too late", 1.8, event("fizzle")],
];
plan("heads", heads.map(([label, gap, ...cues]) => [label, gap, cues.filter(c => c.kind === "ko"), cues]));
const shell = n => cue("ammo_shell", { after: 0.16, pitch: 1 + 0.07 * n });
plan("pinata", [
  same("first hit", 1.5, event("whack", 2), shell(0)),
  same("second hit", 1.5, event("whack", 1), shell(1)),
  same("it bursts", 2, event("whack", 0), shell(2)),
  ["anyone can have it now", 1.5, [], [cue("whack_chute")]],
  ["burst, then caught", 2.8, [event("whack", 0), shell(2), cue("suit_hype", { after: 1.2 })],
    [event("whack", 0), shell(2), cue("whack_chute", { after: 0.5 }), cue("suit_hype", { after: 1.2 })]],
]);
// A ball caught and sent back for the nth time, as sound.gd plays it: how long it hangs is Rally.beat() from far away. The
// swing and the push that goes with it end on the hit, and from the third time on the crowd holds its breath.
const NOTES = [1, 1.122, 1.26, 1.498, 1.682], EFFORTS = ["low", "low", "mid", "mid", "top"], LUNGS = [1.05, 1];
const LEADS = { low: 0.11, mid: 0.16, top: 0.21 };
const GEAR = [["rally", "swing_strings", "rally_hit", "cry"], ["rally_fry", "swing_pan", "rally_pan", "huff"]];
const back = (nth, after = 0, holds = 0.9) => {
  const side = (nth + 1) % 2, [caught, swing, hit, cry] = GEAR[side], effort = EFFORTS[Math.min(nth, 5) - 1];
  const higher = NOTES[(nth - 1) % 5] * 2 ** Math.floor((nth - 1) / 5), hangs = 0.15 + 0.03 * (nth - 1);
  const quick = 1 + 0.06 * (nth - 1), lungs = LUNGS[side] * 1.0595 ** Math.max(nth - 5, 0);
  const lift = 0.5 * (nth - 1);
  return [cue(caught, { after, pitch: higher, lift }), cue(swing, { after: after + hangs - 0.12 / quick, pitch: quick }), cue(hit, { after: after + hangs, pitch: higher, lift }),
    cue(`${cry}_${effort}`, { after: after + hangs - LEADS[effort] / lungs, pitch: lungs, lift }),
    ...(nth > 2 ? [cue("breath", { after, pitch: 1.0595 ** (nth - 3), lift: nth - 3, holds })] : [])];
};
const met = after => event("absorb", 0, { after });
plan("rally", [
  ["a shot is caught and sent back", 1.6, [met(0)], back(1)],
  ["the rival sends it back again", 1.6, [met(0)], back(2)],
  ["the fifth time", 1.8, [met(0)], back(5)],
  ["it knocks a shot aside", 1.4, [], [event("swat")]],
  ["knocked out by it", 2, [event("ko"), cue("how_temp", { after: 0.14 })], [event("ko"), cue("how_rally", { after: 0.14 })]],
  ["four times, then a knockout", 4, [met(0), met(0.43), met(0.84), met(1.25), event("ko", 0, { after: 1.7 }), cue("how_temp", { after: 1.84 })],
    [...back(1), ...back(2, 0.43), ...back(3, 0.84, 0.41), ...back(4, 1.25, 0.45), event("ko", 0, { after: 1.7 }), cue("how_match", { after: 1.84 })]],
]);
const dB = share => 20 * Math.log10(share), louder = (lift, ...cues) => cues.map(c => ({ ...c, lift }));
// What came down after the knockout at 12.2 s of the recorded match with seed 54: [tick after it, pixels a second, a head?].
const FELL = [[26, 1000], [44, 570], [47, 843], [48, 814], [48, 841], [53, 950, true], [53, 701], [54, 950], [61, 950]];
const before = (tick, hard, head) => cue("ko_chunk", { after: tick / 60, lift: dB(Math.min(1, Math.max(0.25, hard / 850))), pitch: head ? 0.86 : 1 });
const after = (tick, hard, head) => {
  const soft = hard < 480 && !head;
  return cue(head ? "ko_head" : soft ? "ko_scrap" : "ko_chunk", { after: tick / 60, lift: dB(Math.min(1, Math.max(0.5, hard / (soft ? 480 : 850)))) });
};
const landed = gap => {
  let last = -99;
  return FELL.filter(([tick, , head]) => (tick - last >= gap || (head && gap > 4)) && ((last = tick), true));
};
plan("gore", [
  ["a limb comes down hard", 0.9, [before(0, 900)], [after(0, 900)]],
  ["a limb drops", 0.9, [before(0, 300)], [after(0, 300)]],
  ["a head comes down", 0.9, [before(0, 650, true)], [after(0, 650, true)]],
  ["a knockout and what falls", 2.2, [event("ko"), ...landed(4).map(one => before(...one))], [event("ko"), ...landed(5).map(one => after(...one))]],
]);
const rattle = cells => {
  const holds = Math.min(0.8, Math.max(0.4, 0.36 + cells / 700));
  return cue("loose", { lift: holds, pitch: 0.5 / holds });
};
const crash = (cells, more = {}) => cells < 40
  ? cue("crash_small", { lift: 1, pitch: Math.min(1.2, (40 / cells) ** 0.25), ...more })
  : cue("crash", { lift: Math.min(3, 1.5 * Math.log2(cells / 40)), pitch: Math.max(0.6, (40 / cells) ** 0.25), ...more });
const hole = same("a shot digs a hole", 1.2, event("dig", 28));
plan("rocks", [
  ["a small rock shakes loose", 1.2, [], [rattle(15)]],
  ["a big rock shakes loose", 1.4, [], [rattle(300)]],
  ["a small rock breaks up", 1.5, [], [crash(15)]],
  ["a big rock breaks up", 1.8, [], [crash(300)]],
  ["someone is crushed", 2.2, [event("ko")], [event("ko"), crash(60, { after: 0.05 }), cue("how_rock", { after: 0.3 })]],
  hole,
]);
// Dynamite burns for 0.76 s. A knockout while it goes off is 2 dB quieter, because the room is shaking already.
const FUSE = 0.76, HOLE = 71;
plan("dynamite", [
  ["it starts to burn", 1.4, [], [cue("fuse")]],
  ["it blows up", 2, [event("dig", HOLE)], [cue("blast")]],
  hole,
  ["it knocks someone out", 2.6, [event("ko"), event("dig", HOLE), cue("how_lag", { after: 0.14 })], [cue("blast"), cue("ko_blow", { lift: -2 }), cue("ko_burst", { lift: -2 }), cue("how_blast", { after: 0.8 })]],
  ["a big rock breaks up", 1.8, [crash(300)], [crash(300)]],
  ["one sets off the next", 3.4, [event("dig", HOLE, { after: FUSE }), event("dig", HOLE, { after: 2 * FUSE })], [cue("fuse"), cue("blast", { after: FUSE }), cue("fuse", { after: FUSE }), cue("blast", { after: 2 * FUSE })]],
]);
const HUM = 29 / 60;
const burns = [cue("beam", { after: HUM }), cue("beam_rock", { after: HUM + 0.25 })];
plan("brofu", [
  ["an arm goes up", 1.2, [], [cue("offer_coyote")]],
  ["the other pair's arm", 1.2, [], [cue("offer_rooster")]],
  ["nobody answers", 1.6, [], [cue("snub_coyote")]],
  ["it breaks off", 1.2, [], [cue("waver")]],
  ["answered, and it fires", 3, [], [cue("answer_coyote"), ...burns]],
  ["the same, and it hits a rival", 3.2, [event("ko", 0, { after: HUM + 0.1 })], [cue("answer_coyote"), ...burns, ...louder(-2, cue("ko_blow", { after: HUM + 0.1 }), cue("ko_burst", { after: HUM + 0.1 })), cue("how_beam", { after: HUM + 0.55 })]],
  same("an ordinary knockout", 1.6, event("ko")),
]);
