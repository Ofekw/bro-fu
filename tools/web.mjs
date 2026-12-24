// Plays the web build in a real browser on the real GPU, out of sight: screenshots, the page's
// own log, and how evenly frames arrive.
//   node tools\web.mjs dist\web --query="view=3d&night=1" --play --pace --shot=C:\shots\web.png
//   node tools\web.mjs https://ofekw.github.io/bro-fu/ --play --pace=1200
//
//   --query=...      added to the address after "?"
//   --size=1920x1080 the page's size in pixels
//   --boot=9         seconds to let the game load
//   --play           walks from the title into a match against a computer
//   --pace[=600]     times that many frames, in milliseconds. "gap" is between frames (16.7 is 60 a
//                    second, "late" counts gaps over 20) and suffers when the machine is busy.
//                    "work" is the game's own time on its one thread.
//   --shot=file.png  a picture at the end
//   --steps=file.mjs runs its "export default async page => {}" (see "page" below)
//   --eval="js"      prints what an expression in the page gives
//   --headed         a real window, parked off the screen
//   --uncapped       frames as fast as they come, not at the screen's rate. Gaps much longer than
//                    the work then mean the graphics chip is what holds the game back.
//   --flags="..."    more switches for the browser
import { spawn } from "node:child_process";
import { mkdtemp, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { extname, join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const EDGE = "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png" };

const [where, ...rest] = process.argv.slice(2);
if (!where || where.startsWith("--")) {
	console.error("usage: node tools\\web.mjs <folder or address> [--query=...] [--play] [--pace] [--shot=file.png]");
	process.exit(2);
}
const opt = Object.fromEntries(rest.map(arg => {
	const [name, ...value] = arg.replace(/^--/, "").split("=");
	return [name, value.length ? value.join("=") : true];
}));
const [width, height] = (opt.size ?? "1280x720").split("x").map(Number);
const sleep = ms => new Promise(done => setTimeout(done, ms));

let server;
let address = where;
if (!/^https?:/.test(where)) {
	const root = resolve(where);
	server = createServer(async (request, response) => {
		const path = decodeURIComponent(new URL(request.url, "http://x").pathname).replace(/\/$/, "/index.html");
		const body = await readFile(join(root, path)).catch(() => null);
		response.writeHead(body ? 200 : 404, { "Content-Type": TYPES[extname(path)] ?? "application/octet-stream", "Cache-Control": "no-store" });
		response.end(body);
	});
	await new Promise(ready => server.listen(0, "127.0.0.1", ready));
	address = `http://127.0.0.1:${server.address().port}/`;
}

const profile = await mkdtemp(join(tmpdir(), "bf-edge-"));
const edge = spawn(EDGE, [
	...(opt.headed ? ["--window-position=-3000,50"] : ["--headless=new"]),
	`--user-data-dir=${profile}`, "--remote-debugging-port=0", "--no-first-run", "--no-default-browser-check",
	// Left to itself, Edge signs a new profile in to the Windows user's Microsoft account and syncs
	// their extensions into it. Turning off the first two features is what stops that.
	"--disable-features=msImplicitSignin,msEdgeImplicitSignin,CalculateNativeWinOcclusion,Translate",
	"--disable-sync", "--disable-extensions", "--disable-default-apps",
	`--window-size=${width},${height}`, "--force-device-scale-factor=1", "--hide-scrollbars",
	"--mute-audio", "--autoplay-policy=no-user-gesture-required", "--ignore-gpu-blocklist", "--enable-gpu",
	"--disable-backgrounding-occluded-windows", "--disable-renderer-backgrounding", "--disable-background-timer-throttling",
	...(opt.uncapped ? ["--disable-gpu-vsync", "--disable-frame-rate-limit"] : []),
	...(opt.flags ? opt.flags.split(" ") : []), "about:blank",
], { stdio: ["ignore", "ignore", "pipe"] });

// Runs in the page before the game does, and times its work in each animation frame.
const METER = `(() => {
	const frame = window.requestAnimationFrame.bind(window);
	const meter = window.meter = { frame, work: [] };
	window.requestAnimationFrame = step => frame(now => {
		const start = performance.now();
		step(now);
		meter.work.push(performance.now() - start);
	});
})()`;

const waiting = new Map();
const log = [];
let socket;
let session;
let calls = 0;

function send(method, params = {}) {
	return new Promise((done, fail) => {
		waiting.set(++calls, { done, fail });
		socket.send(JSON.stringify({ id: calls, method, params, sessionId: session }));
	});
}

function hear({ data }) {
	const { id, method, params, result, error } = JSON.parse(data);
	if (id) {
		const { done, fail } = waiting.get(id);
		waiting.delete(id);
		error ? fail(new Error(error.message)) : done(result);
	} else if (method === "Runtime.consoleAPICalled") {
		log.push(`${params.type}: ${params.args.map(arg => arg.value ?? arg.description).join(" ")}`);
	} else if (method === "Runtime.exceptionThrown") {
		log.push(`exception: ${params.exceptionDetails.exception?.description ?? params.exceptionDetails.text}`);
	} else if (method === "Log.entryAdded") {
		log.push(`${params.entry.level}: ${params.entry.text}`);
	}
}

// Fails if the owner's account or extensions got in after all. Reads counts, never contents.
async function stayClean() {
	for (const name of await readdir(profile)) {
		const settings = await readFile(join(profile, name, "Preferences"), "utf8").then(JSON.parse).catch(() => null);
		const accounts = settings?.account_info?.length ?? 0;
		const extensions = (await readdir(join(profile, name, "Extensions")).catch(() => [])).filter(entry => entry !== "Temp").length;
		if (accounts || extensions)
			throw new Error(`Edge signed itself in: ${accounts} account(s), ${extensions} extension(s). Stopped; fix the switches in tools\\web.mjs first.`);
	}
}

const page = {
	send, sleep, width, height, opt, log,
	async eval(expression) {
		const { result, exceptionDetails } = await send("Runtime.evaluate", { expression, awaitPromise: true, returnByValue: true });
		if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
		return result.value;
	},
	async key(key, code = key, windowsVirtualKeyCode = 0, hold = 60) {
		await send("Input.dispatchKeyEvent", { type: "rawKeyDown", key, code, windowsVirtualKeyCode });
		await sleep(hold);
		await send("Input.dispatchKeyEvent", { type: "keyUp", key, code, windowsVirtualKeyCode });
	},
	async click(x, y) {
		for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) {
			await send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
			await sleep(50);
		}
	},
	async shot(path) {
		const { data } = await send("Page.captureScreenshot", { format: "png" });
		await writeFile(path, Buffer.from(data, "base64"));
		console.log(`saved ${path}`);
	},
	// Four presses of Enter go from the title into a match.
	async play() {
		for (let i = 0; i < 4; i++) {
			await page.key("Enter", "Enter", 13);
			await sleep(900);
		}
		await sleep(3500);
	},
	// A page that stops drawing fails here instead of hanging.
	async pace(frames = 600) {
		const { gap, work } = await page.eval(`new Promise((done, fail) => {
			const gap = [];
			let last;
			setTimeout(() => fail(new Error("only " + gap.length + " frames came; the page is " + document.visibilityState)), ${frames * 100});
			meter.work = [];
			const step = now => {
				if (last !== undefined) gap.push(now - last);
				last = now;
				gap.length < ${frames} ? meter.frame(step) : done({ gap, work: meter.work });
			};
			meter.frame(step);
		})`);
		const sum = list => {
			list.sort((a, b) => a - b);
			const at = share => +(list[Math.min(list.length - 1, Math.floor(share * list.length))] ?? 0).toFixed(1);
			return { mean: +(list.reduce((total, one) => total + one, 0) / Math.max(1, list.length)).toFixed(1), p50: at(0.5), p95: at(0.95), p99: at(0.99), max: at(1) };
		};
		return { gap: { ...sum(gap), late: gap.filter(one => one > 20).length }, work: sum(work) };
	},
};

let failed = false;
try {
	const endpoint = await new Promise((found, fail) => {
		let text = "";
		edge.stderr.on("data", chunk => {
			text += chunk;
			const match = text.match(/ws:\/\/\S+/);
			if (match) found(match[0]);
		});
		setTimeout(() => fail(new Error(`Edge didn't start\n${text}`)), 20000);
	});
	socket = new WebSocket(endpoint);
	socket.onmessage = hear;
	await new Promise(ready => socket.onopen = ready);
	await sleep(1500);
	await stayClean();
	const { targetId } = await send("Target.createTarget", { url: "about:blank" });
	session = (await send("Target.attachToTarget", { targetId, flatten: true })).sessionId;
	for (const domain of ["Runtime", "Log", "Page"]) await send(`${domain}.enable`);
	await send("Page.addScriptToEvaluateOnNewDocument", { source: METER });
	await send("Emulation.setDeviceMetricsOverride", { width, height, deviceScaleFactor: 1, mobile: false });
	await send("Page.navigate", { url: address + (opt.query ? `?${opt.query}` : "") });
	await sleep((opt.boot ?? 9) * 1000);
	if (opt.play) await page.play();
	if (opt.steps) await (await import(pathToFileURL(resolve(opt.steps)))).default(page);
	if (opt.pace) {
		const timed = await page.pace(opt.pace === true ? undefined : +opt.pace);
		for (const [name, sums] of Object.entries(timed)) console.log(name.padEnd(4), JSON.stringify(sums));
	}
	if (opt.eval) console.log(await page.eval(opt.eval));
	if (opt.shot) await page.shot(opt.shot);
	await stayClean();
} catch (error) {
	failed = true;
	console.error(error.message);
} finally {
	if (log.length) console.log(`page log:\n  ${log.slice(0, 60).join("\n  ")}`);
	session = undefined;
	if (socket) await Promise.race([send("Browser.close").catch(() => {}), sleep(3000)]);
	await sleep(500);
	edge.kill();
	server?.close();
	await rm(profile, { recursive: true, force: true, maxRetries: 8, retryDelay: 400 }).catch(() => console.error(`delete ${profile} by hand`));
	process.exit(failed ? 1 : 0);
}