// Steps for tools\web.mjs: records what the page sends to the speakers, without making a sound.
//   node tools\web.mjs FOLDER --steps=listen.mjs --boot=2 --for=12 --wav=out.wav [--then=play]
// The page can call tape.mark("name") to note a moment.
import { execFileSync } from "node:child_process";
import { writeFile } from "node:fs/promises";

export const HOOK = `(() => {
  const connect = AudioNode.prototype.connect;
  const tape = window.tape = { chunks: [], marks: [], mark(name) { tape.marks.push([name, tape.input ? tape.input.context.currentTime : -1, performance.now()]); } };
  const code = "registerProcessor('tape', class extends AudioWorkletProcessor { constructor() { super(); this.n = 0; this.b = new Float32Array(8192); this.t = currentTime; } process(i) { const l = i[0][0], r = i[0][1] || l; if (!this.n) this.t = currentTime; for (let k = 0; k < 128; k++) { this.b[this.n++] = l ? l[k] : 0; this.b[this.n++] = r ? r[k] : 0; } if (this.n >= 8192) { this.port.postMessage([this.t, this.b]); this.b = new Float32Array(8192); this.n = 0; } return true; } });";
  AudioNode.prototype.connect = function (to, ...rest) {
    if (to instanceof AudioDestinationNode && this !== tape.input && this !== tape.quiet) {
      const context = this.context;
      if (!tape.input) {
        tape.rate = context.sampleRate;
        tape.input = context.createGain();
        tape.quiet = context.createGain(); tape.quiet.gain.value = 0; connect.call(tape.quiet, context.destination);
        context.audioWorklet.addModule(URL.createObjectURL(new Blob([code], { type: "text/javascript" }))).then(() => {
          const node = new AudioWorkletNode(context, "tape", { numberOfInputs: 1, numberOfOutputs: 1, channelCount: 2, channelCountMode: "explicit" });
          node.port.onmessage = ({ data }) => { tape.first ??= data[0]; tape.chunks.push(data[1]); };
          connect.call(tape.input, node); connect.call(node, tape.quiet);
          tape.ready = true;
        }).catch(error => console.error("tape: " + error));
      }
      connect.call(this, tape.input);
    }
    return connect.call(this, to, ...rest);
  };
  // Every clip that starts: when, how long it is, how fast it plays.
  tape.starts = [];
  const start = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function (...rest) { tape.starts.push([this.context.currentTime, this.buffer ? this.buffer.duration : 0, this.playbackRate.value, this.loop ? 1 : 0]); return start.apply(this, rest); };
  // Long tasks are what a player feels as a hitch.
  tape.long = [];
  new PerformanceObserver(list => { for (const e of list.getEntries()) tape.long.push([Math.round(e.startTime), Math.round(e.duration)]); }).observe({ entryTypes: ["longtask"] });
})()`;

// What all of the browser's processes keep to themselves, in MB.
function memory() {
  try { return execFileSync("powershell", ["-NoProfile", "-Command", "(Get-Process msedge | ForEach-Object { [math]::Round($_.PrivateMemorySize64 / 1MB) } | Sort-Object -Descending) -join ' '"]).toString().trim(); } catch (error) { return String(error).slice(0, 200); }
}

export default async function listen(page) {
  await page.send("Page.addScriptToEvaluateOnNewDocument", { source: HOOK });
  await page.send("Page.reload");
  await page.sleep((+(page.opt.settle ?? 8)) * 1000);
  if (page.opt.then === "play") await page.play();
  const least = Date.now() + (+(page.opt.for ?? 12)) * 1000;
  while (Date.now() < least && !(page.opt.until && await page.eval(`!!(window.tape && tape.marks.some(([name]) => name === "${page.opt.until}"))`))) await page.sleep(1000);
  console.log("memory", JSON.stringify(await page.eval("performance.memory && { js: performance.memory.usedJSHeapSize, all: performance.memory.totalJSHeapSize }")), memory());
  const { rate, first, marks, long, count, state, starts } = await page.eval(`(() => { tape.done = tape.chunks; return { rate: tape.rate, first: tape.first, marks: tape.marks, starts: tape.starts, long: tape.long, count: tape.done.length, state: tape.input && tape.input.context.state }; })()`);
  console.log(`sound ${state}, ${rate} Hz, ${(count * 4096 / rate).toFixed(1)} s recorded; long tasks ${JSON.stringify(long)}`);
  const parts = [];
  for (let i = 0; i < count; i += 40) {
    const text = await page.eval(`(() => { const some = tape.done.slice(${i}, ${i + 40}), out = new Int16Array(some.length * 8192); some.forEach((c, k) => { for (let j = 0; j < 8192; j++) out[k * 8192 + j] = Math.max(-1, Math.min(1, c[j])) * 32767; }); const b = new Uint8Array(out.buffer); let s = ""; for (let j = 0; j < b.length; j += 32768) s += String.fromCharCode(...b.subarray(j, j + 32768)); return btoa(s); })()`);
    parts.push(Buffer.from(text, "base64"));
  }
  const data = Buffer.concat(parts), head = Buffer.alloc(44);
  head.write("RIFF", 0); head.writeUInt32LE(36 + data.length, 4); head.write("WAVEfmt ", 8); head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(2, 22);
  head.writeUInt32LE(rate, 24); head.writeUInt32LE(rate * 4, 28); head.writeUInt16LE(4, 32); head.writeUInt16LE(16, 34); head.write("data", 36); head.writeUInt32LE(data.length, 40);
  if (page.opt.wav) await writeFile(page.opt.wav, Buffer.concat([head, data]));
  if (page.opt.wav) await writeFile(page.opt.wav.replace(/\.wav$/, ".json"), JSON.stringify({ first, marks: marks.map(([name, at, real]) => [name, at - first, real]), starts: starts.map(([at, ...rest]) => [at - first, ...rest]), long }));
  console.log(starts.length + " clips started");
  console.log("marks", JSON.stringify(marks.map(([name, at]) => [name, +(at - first).toFixed(3)])));
}
