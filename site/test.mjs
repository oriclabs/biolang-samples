// node --test site/test.mjs: the site is the repository's projects, whole and unchanged.
import assert from "node:assert/strict";
import { posix } from "node:path";
import { test } from "node:test";
import { ALONE, build, fileUrl, inDownload, PROJECTS, repository, samplesOf, shown } from "./build.mjs";
import { unpack } from "./unpack.mjs";

const all = repository();
const files = new Map([...all].filter(([path]) => shown(path)));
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
  const samples = samplesOf(all);
  assert.ok(samples.length >= 25);
  for (const s of samples) {
    const page = out.get(`samples/${s.area}/${s.name}/index.html`);
    for (const c of s.code) assert.ok(page.includes(`id="pane-${c.id}"`), `${s.name} ${c.id}`);
    const without = Object.keys(s.facts.not_applicable ?? {}).length;
    const own = s.code.filter((c) => !["biopython", "bioconductor"].includes(c.id));
    assert.ok(own.length + without >= 8, `${s.area}/${s.name}: ${own.map((c) => c.id)}`);
  }
});

test("every sample says what it does, when to use it and what to look at", () => {
  for (const s of samplesOf(all)) {
    const { what, when, look, learn } = s.facts.about ?? {}, name = `${s.area}/${s.name}`;
    for (const text of [what, when, look]) assert.ok(text?.length >= 30 && text.length <= 190 && /[.?!]$/.test(text), `${name}: ${text}`);
    if (learn) assert.match(learn, /^https:\/\/learn\.biolang\.dev\/tutorials\/[a-z-]+\/$/, name);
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
  for (const [name, bytes] of unpack(out.get("downloads/go.zip"))) assert.ok(bytes.equals(all.get(name.replace("biolang-samples/", "")).bytes), name);
});

// What a folder's own files ask for that is not in its download: what its
// README's commands name, and what its manifests and settings point to.
function missing(folder) {
  const has = [...all.keys()].filter(inDownload(folder)), inside = (path) => has.some((p) => p === path || p.startsWith(`${path}/`));
  const inRepo = (path) => [...all.keys()].some((p) => p === path || p.startsWith(`${path}/`)), gone = new Set();
  for (const path of has.filter((p) => p.startsWith(`${folder}/`))) {
    const text = all.get(path).binary ? "" : all.get(path).bytes.toString("utf8");
    if (path.endsWith("README.md")) for (const [, code] of text.matchAll(/^```\w*\n([^]*?)^```/gm)) {
      for (const word of code.split(/[\s"'=;()]+/)) { const at = word.replace(/^\.\//, "").replace(/\/$/, ""); if (/\/|\.(sh|ps1|py)$/.test(word) && !inside(`${folder}/${at}`) && inRepo(at) && !inside(at)) gone.add(at); }
    }
    if (/(\.(csproj|yaml|yml|toml|props|targets)|\/(package|tsconfig|metro\.config|react-native\.config)\.(json|js)|NuGet\.config|go\.mod|CMakeLists\.txt)$/i.test(path)) {
      for (const [ref] of text.matchAll(/(?:\.\.\/)+[\w@.-]+(?:\/[\w@.-]+)*/g)) { const at = posix.normalize(posix.join(posix.dirname(path), ref)); if (!inside(at)) gone.add(at); }
    }
  }
  return [...gone];
}
test("a download has everything its project asks for", () => {
  for (const folder of PROJECTS) assert.deepEqual(missing(folder), [], folder);
  for (const folder of PROJECTS.filter((f) => !ALONE.includes(f))) for (const need of ["data/", "expected/", "catalogue/", "tools/run_samples.py", "LICENSE", `${folder}/README.md`]) assert.ok([...all.keys()].filter(inDownload(folder)).some((p) => p.startsWith(need)), `${folder}: ${need}`);
});
test("a small example stands alone, and its download is only its own files", () => {
  for (const folder of ALONE) {
    const names = [...unpack(out.get(`downloads/${folder}.zip`)).keys()].map((n) => n.replace("biolang-samples/", ""));
    assert.ok(names.includes(`${folder}/README.md`) && names.includes("LICENSE"), folder);
    assert.deepEqual(names.filter((n) => n !== "LICENSE" && !n.startsWith(`${folder}/`)), []);
  }
});
test("the bio.tools scripts that are samples too are the same script and data", () => {
  const text = (path) => all.get(path).bytes.toString("utf8").replace(/\r\n/g, "\n");
  for (const [own, sample] of [["alignment", "sequences/alignment"], ["diff_expr", "workflows/diff_expr"], ["variants", "formats/vcf"]]) {
    for (const [copy, from] of [[`${own}.bl`, `bl/${sample}.bl`], [`python/${own}.py`, `python/${sample}.py`], [`r/${own}.R`, `r/${sample}.R`], [`javascript/${own}.mjs`, `javascript/${sample}.mjs`]]) {
      const here = text(from).replaceAll('"data/', '"').replace('import { root } from "../lib/root.mjs";\n', "").replace("../lib/format.mjs", "./format.mjs").replaceAll("root()", "process.cwd()");
      assert.equal(text(`bio-tools/${copy}`), here, copy);
    }
    assert.ok(text("bio-tools/expected.txt").includes(text(`expected/${sample}.txt`)), own);
  }
  for (const data of ["de_counts.tsv", "sample_calls.vcf"]) assert.equal(text(`bio-tools/${data}`), text(`data/${data}`), data);
});
test("the phone apps, which need more than their folder, have no download of their own", () => {
  for (const folder of ["mobile/flutter", "mobile/maui", "mobile/react-native"]) {
    assert.notDeepEqual(missing(folder), [], `${folder} now has all it needs: it may have a download`);
    assert.ok(!out.has(`downloads/${folder.split("/")[1]}.zip`)); assert.ok(String(out.get(`files/${folder}/index.html`)).includes("/downloads/biolang-samples.zip"));
  }
  const whole = unpack(out.get("downloads/biolang-samples.zip")); assert.equal(whole.size, all.size);
});

test("each language's project can be downloaded from the front page and from its samples", () => {
  const home = String(out.get("index.html"));
  for (const id of ["bl", "javascript", "python", "r", "dotnet", "go", "dart", "c", "biopython", "bioconductor"]) {
    assert.ok(out.has(`downloads/${id}.zip`), id);
    assert.ok(home.includes(`href="/downloads/${id}.zip"`), id);
    assert.ok(files.has(`${id}/README.md`), `${id} says how to run it`);
  }
  assert.deepEqual([...new Set([...files.keys()].map((p) => p.split("/")[0]))].sort(), ["apps", "bio-tools", "bioconductor", "biopython", "bl", "c", "dart", "data", "dotnet", "expected", "go", "javascript", "mobile", "python", "r"]);
  const pane = String(out.get("samples/formats/fastq/index.html")).split('id="pane-javascript"')[1].split("</section>")[0];
  assert.ok(pane.includes('href="/downloads/javascript.zip"'));
});
