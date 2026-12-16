import { chromium } from "playwright";

// node shoot.mjs <base url> <out dir> <name>=<path>[@<css selector>] ...
// Copy into a checkout first so "playwright" resolves.
// Env: LOGIN_EMAIL and LOGIN_PASSWORD (required), SIGN_IN_PATH (default /users/sign_in).
const [base, out, ...shots] = process.argv.slice(2);
const { LOGIN_EMAIL: email, LOGIN_PASSWORD: password } = process.env;
const signInPath = process.env.SIGN_IN_PATH || "/users/sign_in";
if (!email || !password) {
  console.error("Set LOGIN_EMAIL and LOGIN_PASSWORD in the environment.");
  process.exit(2);
}

const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1512, height: 900 } });
const errors = [];
page.on("console", (m) => { if (m.type() === "error") errors.push(`${page.url().replace(base, "")} :: ${m.text()}`); });
page.on("pageerror", (e) => errors.push(`${page.url().replace(base, "")} :: PAGEERROR ${e.message}`));

await page.goto(base + signInPath);
await page.fill("input[type=email]", email);
await page.fill("input[type=password]", password);
await Promise.all([page.waitForNavigation(), page.locator("input[type=password]").press("Enter")]);

for (const shot of shots) {
  const [name, rest] = shot.split(/=(.*)/s);
  const [path, selector] = rest.split("@");
  const resp = await page.goto(base + path, { waitUntil: "networkidle", timeout: 180000 }).catch(() => null);
  await page.waitForTimeout(800);
  await page.setViewportSize({ width: 1512, height: 900 });
  const height = await page.evaluate(() => Math.max(
    ...[...document.querySelectorAll("*")]
      .filter((el) => getComputedStyle(el).overflowY.match(/auto|scroll/))
      .map((el) => el.scrollHeight + el.getBoundingClientRect().top),
    document.body.scrollHeight
  ));
  await page.setViewportSize({ width: 1512, height: Math.min(Math.ceil(height) + 80, 4000) });
  await page.waitForTimeout(400);
  if (selector) {
    await page.locator(selector).first().screenshot({ path: `${out}/${name}.png` });
  } else {
    await page.screenshot({ path: `${out}/${name}.png`, fullPage: true });
  }
  console.log(`${name}\t${resp?.status()}\t${page.url().replace(base, "")}`);
}
console.log("ERRORS", JSON.stringify(errors, null, 1));
await browser.close();
