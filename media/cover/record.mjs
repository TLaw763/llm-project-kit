// Records the cover scene: out/cover.webm (the animation) and out/cover.png (the final frame).
//
//   node media/cover/record.mjs
//
// Needs Playwright (PLAYWRIGHT_DIR: a folder whose node_modules has @playwright/test)
// and the portfolio site's fonts (FONT_DIR: its .next/static/media; OG_DIR: its assets/og).
import { createRequire } from "node:module";
import { readFileSync, writeFileSync, mkdirSync, readdirSync, renameSync, rmSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { homedir } from "node:os";

const here = dirname(fileURLToPath(import.meta.url));
const site = join(homedir(), "code/enigmic-portfolio-site/apps/portfolio-web");
const PLAYWRIGHT_DIR = process.env.PLAYWRIGHT_DIR ?? join(homedir(), "code/card-web");
const FONT_DIR = process.env.FONT_DIR ?? join(site, ".next/static/media");
const OG_DIR = process.env.OG_DIR ?? join(site, "assets/og");
const size = { width: 1600, height: 1000 }; // 16:10, the portfolio's cover ratio

const { chromium } = createRequire(join(PLAYWRIGHT_DIR, "package.json"))("@playwright/test");

const out = join(here, "out");
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
const page_html = join(out, "scene.html");
writeFileSync(
  page_html,
  readFileSync(join(here, "cover.html"), "utf8")
    .replaceAll("FONT_DIR", pathToFileURL(FONT_DIR).href)
    .replaceAll("OG_DIR", pathToFileURL(OG_DIR).href),
);
const url = pathToFileURL(page_html).href;

const browser = await chromium.launch();

// 1. The final frame, rendered directly, as the cover image.
const still = await browser.newPage({ viewport: size, deviceScaleFactor: 1 });
await still.goto(url + "?final");
await still.evaluate(() => document.fonts.ready);
await still.screenshot({ path: join(out, "cover.png") });
await still.close();

// 2. The animation, recorded as video.
const ctx = await browser.newContext({ viewport: size, recordVideo: { dir: out, size } });
const page = await ctx.newPage();
await page.goto(url);
await page.waitForSelector("body[data-done]", { timeout: 60_000 });
await ctx.close();
await browser.close();

const video = readdirSync(out).find((f) => f.endsWith(".webm"));
renameSync(join(out, video), join(out, "cover.webm"));
rmSync(page_html);
console.log("wrote", join(out, "cover.png"), "and", join(out, "cover.webm"));
