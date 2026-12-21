// node web-app-pictures.cjs <url> <out folder>: waits for a web app (apps/shiny or
// apps/streamlit) to answer, then takes screen-<name>.png of each of its tabs, at
// 1280 by 860 in Chromium. Playwright comes from NODE_PATH.
const { chromium } = require("playwright");
const TABS = [["volcano", "Volcano plot"], ["changes", "Changes"], ["genes", "Genes that pass"], ["top", "Top genes"], ["reads", "Reads"]];
(async () => {
  const [url, out] = process.argv.slice(2);
  for (let i = 0; ; i++) {
    try { if ((await fetch(url)).ok) break; } catch {}
    if (i === 120) throw new Error(`${url} did not answer in 2 minutes`);
    await new Promise((r) => setTimeout(r, 1000));
  }
  const browser = await chromium.launch(), page = await browser.newPage({ viewport: { width: 1280, height: 860 } });
  await page.goto(url, { waitUntil: "networkidle" });
  for (const [name, label] of TABS) {
    await page.getByRole("tab", { name: label, exact: true }).click();
    // Each tab draws its plots on the server first; the volcano plot has 14,981 points.
    await page.waitForTimeout(name === "volcano" ? 8000 : 4000);
    await page.screenshot({ path: `${out}/screen-${name}.png` });
    console.log(`screen ${name}`);
  }
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
