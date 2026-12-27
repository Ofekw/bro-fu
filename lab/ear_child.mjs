// The model that says what a sound is, in a process of its own: its engine can't share one with the recognisers'.
import { ready } from "./ear_ready.mjs";

const { spread, tags } = await ready();
process.on("message", async ({ x, rate, seconds }) => process.send([...await tags(spread(x, rate, seconds), rate)]));
process.send("ready");