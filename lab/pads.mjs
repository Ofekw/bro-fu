// Two pads that aren't there, at 1 and 3 so that mixing them up with the seats would show. They write down every shake.
// --broken gives pad 1 no motors (Firefox) and lets pad 3 refuse every shake.
import { writeFile } from "node:fs/promises";

const A = 0, X = 2, LB = 4, START = 9, DOWN = 13, LEFT = 14, RIGHT = 15;

export default async page => {
	await page.eval(`(() => {
		window.shakes = [];
		window.events = [];
		const motors = index => ({ type: "dual-rumble", playEffect(kind, how) {
			shakes.push({ at: performance.now(), pad: index, kind, ...how });
			return ${!!page.opt.broken} ? Promise.reject(new Error("no motors today")) : Promise.resolve("complete");
		} });
		const pad = index => ({ id: "Xbox 360 Controller (STANDARD GAMEPAD Vendor: 045e Product: 028e)", index, connected: true, mapping: "standard", timestamp: 0,
			axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0 })),
			vibrationActuator: ${!!page.opt.broken} && index === 1 ? undefined : motors(index) });
		window.pads = [null, pad(1), null, pad(3)];
		navigator.getGamepads = () => pads;
		for (const one of pads) if (one) {
			const event = new Event("gamepadconnected");
			event.gamepad = one;
			window.dispatchEvent(event);
		}
	})()`);
	await page.sleep(500);
	const press = async (at, button, hold = 220) => {
		await page.eval(`pads[${at}].buttons[${button}] = { pressed: true, touched: true, value: 1 }`);
		await page.sleep(hold);
		await page.eval(`pads[${at}].buttons[${button}] = { pressed: false, touched: false, value: 0 }`);
		await page.sleep(260);
	};
	// What the pads were asked for since the last look, as "pad: heavy/light for ms".
	const felt = async () => (await page.eval("shakes.splice(0)")).map(one => `${one.pad}: ${one.strongMagnitude}/${one.weakMagnitude} for ${one.duration}`).join(", ") || "nothing";
	const times = async (count, at, button) => { for (let i = 0; i < count; i++) await press(at, button); };

	// Title, mode, fighters.
	for (let i = 0; i < 2; i++) {
		await press(1, START);
		await page.sleep(900);
	}
	console.log("before anyone joins:", await felt());
	await press(1, A);
	await page.sleep(500);
	console.log("pad 1 joins:", await felt());
	await press(3, A);
	await page.sleep(500);
	console.log("pad 3 joins:", await felt());
	await press(1, LB);
	await times(2, 1, LB);
	await times(2, 1, DOWN);
	await page.sleep(400);
	console.log("opening settings:", await felt());
	if (page.opt.picture) await page.shot(page.opt.picture);
	for (const [name, button, count] of [["up to 10", RIGHT, 3], ["down to OFF", LEFT, 10], ["one more", LEFT, 1], ["back up to 7", RIGHT, 7]]) {
		for (let i = 0; i < count; i++) {
			await press(1, button);
			await page.sleep(500);
			console.log(`${name} ${i + 1}:`, await felt());
		}
	}
	// Save, on to the modifiers, then start. One more press would pause the match.
	for (let i = 0; i < 2; i++) {
		await press(1, START);
		await page.sleep(900);
	}
	await page.eval("shakes.length = 0, events.length = 0");
	await press(1, START);
	await page.sleep(3000);
	if (page.opt.picture) await page.shot(page.opt.picture.replace("settings", "match"));
	const until = Date.now() + (page.opt.for ?? 60) * 1000;
	while (Date.now() < until) {
		await press(1, X);
		await press(3, X);
	}
	const [shakes, events] = await page.eval("[shakes, events]");
	await writeFile(page.opt.out, JSON.stringify({ shakes, events }));
	const seats = events[0]?.seats;
	console.log(`${events.length} events, seats ${seats}, ${shakes.length} shakes`);
	// Each shake has to come with something that happened to that pad's own player, or be the second half of a fall.
	const why = {};
	const last = {};
	for (const shake of shakes) {
		const own = events.filter(one => shake.at - one.at > -45 && shake.at - one.at < 90 && (one.kind === "turned" || one.seats[one.actor] === shake.pad || one.seats[one.target] === shake.pad));
		const rest = shake.at - (last[shake.pad]?.at ?? -1e9) < 400 && last[shake.pad].duration === 230;
		const name = own.length ? own.map(one => one.kind + (one.kind === "turned" ? "" : one.seats[one.target] === shake.pad ? " (to them)" : " (by them)")).join(" + ") : rest ? "second half of a fall" : "NOTHING";
		const how = `pad ${shake.pad}  ${shake.strongMagnitude}/${shake.weakMagnitude} for ${shake.duration}  ${name}`;
		why[how] = (why[how] ?? 0) + 1;
		last[shake.pad] = shake;
	}
	for (const [how, count] of Object.entries(why).sort()) console.log(`${count} x ${how}`);
	const falls = events.filter(one => one.kind === "ko" && one.seats[one.target] >= 0);
	const missed = falls.filter(one => !shakes.some(shake => Math.abs(shake.at - one.at) < 45 && shake.pad === one.seats[one.target] && shake.duration === 230));
	console.log(`pads' players knocked out ${falls.length} times, ${missed.length} without a hard shake`);
};
