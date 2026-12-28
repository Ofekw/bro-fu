// Like looks.mjs, but the first player runs about and strikes at whatever is there: --to=PATH [--count=10]
const WAYS = [["d", "KeyD", 68, 900, 270], ["s", "KeyS", 83, 480, 500], ["a", "KeyA", 65, 60, 270], ["w", "KeyW", 87, 480, 40]];
export default async page => {
	const { to, count = 10 } = page.opt;
	await page.play();
	await page.sleep(9000);
	for (let i = 1; i <= +count; i++) {
		for (let n = 0; n < 5; n++) {
			const [key, code, number, x, y] = WAYS[(i + (n >> 1)) % 4];
			await page.key(key, code, number, 350);
			await page.click(x, y);
			await page.sleep(200);
		}
		await page.shot(`${to}-${String(i).padStart(2, "0")}.jpg`);
	}
	console.log("address:", await page.eval("location.href"));
	console.log(page.log.filter(line => /error|exception|shader/i.test(line)).slice(0, 20).join("\n") || "no errors in the page's log");
};
