// The layer that joins a song in the game when it's nearly over: one against one, or the last seconds.
//
// Two voices trade a short figure high over the tune, one on each side, just as the last two fighters trade
// shots. Nothing else in the songs plays that high for long, so the first note says what's going on.
//
// Under them, four bars of drums build over a single note, an E, which sits in or leans on every chord of every
// song. That note opens up as the bars go by and shuts again when they start over, so it's always climbing.
import { sum } from "../dsp.mjs";
import { drummer, kit, pluck, sweep } from "./band.mjs";
import { pan, send } from "./desk.mjs";
import { line } from "./score.mjs";

const BEATS = 16;

/**
 * The two voices' notes. Each bar is what the left one says and what the right one answers, two beats each.
 * `up` is a second note that many half steps above every one of them.
 */
export const trade = (bars, { up, ...how }) => bars.flatMap((bar, i) => bar.flatMap((words, k) => {
  const said = line(words, { at: i * 4 + k * 2, fills: 2, ...how }).map(note => ({ ...note, side: k ? 1 : -1 }));
  return up ? said.flatMap(note => [note, { ...note, pitch: note.pitch + up, loud: note.loud * 0.8 }]) : said;
}));

/**
 * One of a song's `loops`. `tuned` is how the song tunes its kit, `trim` is as in `drummer`, and `duel` is the
 * two voices: their `notes`, how one of them is played, and how much of them the hall and the echo get.
 */
export const closing = ({ drums, pulse, duel, tuned, trim }) => ({
  beats: [[0, BEATS]], loud: -22, layers: { close: ["close", "duel"] },
  parts: {
    close: {
      notes: [...drums, ...pulse.map(note => ({ ...note, open: 350 * 7.5 ** (note.at / BEATS) })), { at: BEATS - 4, long: 4, loud: 0.5 }],
      level: -20, hall: -14, echo: -12,
      play: (random, notes, seconds) => {
        const out = drummer(random, kit(random, tuned), notes.filter(note => note.drum), seconds, { trim });
        send(pan(pluck(random, notes.filter(note => note.pitch), seconds, { snap: 1800, ring: 0.6 }), 0), [[out, 3]]);
        send(sweep(random, notes.filter(note => !note.drum && !note.pitch), seconds), [[out, -3]]);
        return out;
      },
    },
    duel: {
      level: -20, hall: -10, echo: -7, ...duel,
      play: (random, notes, seconds) => {
        const [left, right] = [-1, 1].map(side => pan(duel.play(random, notes.filter(note => note.side === side), seconds), side * 0.7));
        return left.map((side, i) => sum(side, right[i]));
      },
    },
  },
});
