// From the title into a match, with a picture every few seconds: --to=PATH [--every=4] [--count=20]
export default async page => {
	const { to, every = 4, count = 20 } = page.opt;
	await page.shot(`${to}-00.jpg`);
	await page.play();
	for (let i = 1; i <= +count; i++) {
		await page.shot(`${to}-${String(i).padStart(2, "0")}.jpg`);
		await page.sleep(every * 1000);
	}
	console.log("address:", await page.eval("location.href"));
	console.log(page.log.filter(line => /error|exception|shader/i.test(line)).slice(0, 20).join("\n") || "no errors in the page's log");
};