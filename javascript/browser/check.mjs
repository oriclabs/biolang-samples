// Runs browser/index.html in headless Chrome or Edge and prints what the
// page wrote, so run-all can compare it with expected/browser.txt.
//
//   node browser/check.mjs            (from javascript/, after npm install)
//
// Set BROWSER to a Chrome or Edge executable if it is not found.
import { createServer } from "node:http";
import { execFile } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { extname, join, normalize, sep } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../../", import.meta.url));
const types = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript",
  ".wasm": "application/wasm", ".json": "application/json" };

const candidates = [
  process.env.BROWSER,
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  "/usr/bin/google-chrome", "/usr/bin/chromium", "/usr/bin/chromium-browser",
].filter(Boolean);
const browser = candidates.find((p) => existsSync(p));
if (!browser) {
  console.error("no Chrome or Edge found; set BROWSER");
  process.exit(2);
}

const server = createServer((req, res) => {
  const path = normalize(join(root, decodeURIComponent(new URL(req.url, "http://x").pathname)));
  let file = path.endsWith(sep) ? join(path, "index.html") : path;
  if (!file.startsWith(root) || !existsSync(file)) { res.writeHead(404); res.end(); return; }
  if (statSync(file).isDirectory()) file = join(file, "index.html");
  res.writeHead(200, { "content-type": types[extname(file)] ?? "application/octet-stream" });
  res.end(readFileSync(file));
});
server.listen(0, "127.0.0.1", () => {
  const url = `http://127.0.0.1:${server.address().port}/javascript/browser/`;
  const profile = mkdtempSync(join(tmpdir(), "biolang-browser-"));
  execFile(browser, ["--headless=new", "--disable-gpu", "--no-first-run", `--user-data-dir=${profile}`,
    "--virtual-time-budget=30000", "--dump-dom", url], { timeout: 120000, maxBuffer: 16 << 20 },
  (error, stdout) => {
    server.close();
    try { rmSync(profile, { recursive: true, force: true }); } catch { /* the browser may still hold it */ }
    const match = /<pre id="out">([\s\S]*?)<\/pre>/.exec(stdout ?? "");
    if (!match) {
      console.error("the page did not finish", error ?? "");
      process.exit(1);
    }
    const text = match[1].replace(/&gt;/g, ">").replace(/&lt;/g, "<").replace(/&amp;/g, "&");
    console.log(text);
    process.exit(/<title>done<\/title>/.test(stdout) ? 0 : 1);
  });
});
