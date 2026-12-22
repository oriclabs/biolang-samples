// node --test site/test.mjs: the site is the repository, whole and unchanged.
import assert from "node:assert/strict";
import { test } from "node:test";
import { inflateRawSync } from "node:zlib";
import { build, fileUrl, repository, samplesOf } from "./build.mjs";

const files = repository();
const out = build();
const pageAt = (url) => `${decodeURIComponent(url).slice(1)}index.html`;
const unescape = (s) => s.replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#x27;/g, "'").replace(/&amp;/g, "&");

test("every file has a page, and an exact copy", () => {
  for (const { path, bytes } of files.values()) {
    assert.ok(out.has(pageAt(fileUrl(path))), path);
    assert.ok(out.get(`raw/${path}`)?.equals(bytes) || out.get(`raw/${path}.txt`)?.equals(bytes), path);
  }
});

test("colouring changes no character of the code", () => {
  for (const { path, bytes, binary } of files.values()) {
    if (binary || bytes.length > 100_000) continue;
    const code = /<pre class="source"><code>([^]*?)<\/code><\/pre>/.exec(out.get(pageAt(fileUrl(path))))[1];
    assert.equal(unescape(code), bytes.toString("utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n"), path);
  }
});

test("every sample shows BioLang and each SDK the catalogue does not rule out", () => {
  const samples = samplesOf(files);
  assert.ok(samples.length >= 25);
  for (const s of samples) {
    const page = out.get(`samples/${s.area}/${s.name}/index.html`);
    for (const c of s.code) assert.ok(page.includes(`id="pane-${c.id}"`), `${s.name} ${c.id}`);
    const without = Object.keys(s.facts.not_applicable ?? {}).length;
    const own = s.code.filter((c) => !["biopython", "bioconductor"].includes(c.id));
    assert.ok(own.length + without >= 8, `${s.area}/${s.name}: ${own.map((c) => c.id)}`);
  }
});

test("every link and picture inside the site leads somewhere", () => {
  const own = /^\/(site\.(css|js)|favicon\.svg|design\/)/, broken = new Set();
  for (const [path, text] of out) {
    if (!path.endsWith("index.html") || path.startsWith("raw/")) continue;
    for (const [, url] of text.matchAll(/\s(?:href|src|data-copy)="(\/[^"#]*)/g)) {
      const at = decodeURIComponent(url).slice(1);
      if (!own.test(url) && !out.has(at) && !out.has(`${at}index.html`)) broken.add(`${path} -> ${url}`);
    }
  }
  assert.deepEqual([...broken], []);
});

test("a project's download holds its files, unchanged", () => {
  const zip = out.get("downloads/go.zip");
  const names = new Set();
  for (let at = 0; zip.readUInt32LE(at) === 0x04034b50;) {
    const packed = zip.readUInt32LE(at + 18), length = zip.readUInt16LE(at + 26);
    const name = zip.toString("utf8", at + 30, at + 30 + length), start = at + 30 + length;
    assert.ok(inflateRawSync(zip.subarray(start, start + packed)).equals(files.get(name.replace("biolang-samples/", "")).bytes), name);
    names.add(name);
    at = start + packed;
  }
  for (const path of files.keys()) if (/^(go|data|expected)\//.test(path)) assert.ok(names.has(`biolang-samples/${path}`), path);
});
