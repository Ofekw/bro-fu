// The layer that joins a song in the game when it's nearly over: one against one, or the last seconds.
//
// Four bars of drums build over a single note, an E, which sits in or leans on every chord of every song.
// The note opens up as the bars go by and shuts again when they start over, so it's always climbing.
import { drummer, kit, pluck, sweep } from "./band.mjs";
import { pan, send } from "./desk.mjs";

const BEATS = 16;

/** One of a song's `loops`. `tuned` is how the song tunes its kit, and `trim` is as in `drummer`. */
export const closing = ({ drums, pulse, tuned, trim }) => ({
  beats: [[0, BEATS]], loud: -23, layers: { close: ["close"] },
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
  },
});
