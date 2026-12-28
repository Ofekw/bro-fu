// The first player runs about and jumps, and there's a picture of every jump: --to=PATH [--count=10]
const WAYS = [["d", "KeyD", 68], ["s", "KeyS", 83], ["a", "KeyA", 65], ["w", "KeyW", 87]];
export default async page => {
	const { to, count = 10 } = page.opt;
	await page.play();
	await page.sleep(9000);
	for (let i = 1; i <= +count; i++) {
		const [key, code, windowsVirtualKeyCode] = WAYS[(i >> 1) % 4];
		await page.send("Input.dispatchKeyEvent", { type: "rawKeyDown", key, code, windowsVirtualKeyCode });
		await page.sleep(500);
		await page.key(" ", "Space", 32, 200);
		await page.sleep(120);
		await page.shot(`${to}-${String(i).padStart(2, "0")}.jpg`);
		await page.send("Input.dispatchKeyEvent", { type: "keyUp", key, code, windowsVirtualKeyCode });
		await page.sleep(500);
	}
	console.log("address:", await page.eval("location.href"));
	console.log(page.log.filter(line => /error|exception|shader/i.test(line)).slice(0, 20).join("\n") || "no errors in the page's log");
};
