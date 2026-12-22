// Writes samples.biolang.dev: node site/build.mjs <output folder>
//
// A viewer for this repository: every file in git, under its own name, with
// its code coloured; and each sample in all its languages on one page. The
// pages are read only. Nothing is listed by hand: files come from git, the
// samples from catalogue/, so the site always shows what the repository has.
import { execFileSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, posix } from "node:path";
import { fileURLToPath } from "node:url";
import hljs from "highlight.js";
import { Marked } from "marked";
import { zip } from "./zip.mjs";

const here = dirname(fileURLToPath(import.meta.url));
const repo = join(here, "..");
const GITHUB = "https://github.com/oriclabs/biolang-samples";
const git = (...args) => execFileSync("git", args, { cwd: repo, encoding: "utf8", maxBuffer: 1 << 26 });

globalThis.window ??= globalThis;
await import("./biolang-highlight.js");
globalThis.registerBioLang(hljs);

const LANGUAGES = [
  ["javascript", "JavaScript", (a, n) => `javascript/${a}/${n}.mjs`],
  ["biolang", "BioLang", (a, n) => `bl/${a}/${n}.bl`],
  ["python", "Python", (a, n) => `python/${a}/${n}.py`],
  ["r", "R", (a, n) => `r/${a}/${n}.R`],
  ["dotnet", "C#", (a, n) => `dotnet/${pascal(a)}/${pascal(n)}.cs`],
  ["go", "Go", (a, n) => `go/${a}/${n}/main.go`],
  ["dart", "Dart", (a, n) => `dart/bin/${a}/${n}.dart`],
  ["c", "C", (a, n) => `c/${a}/${n}.c`],
  ["biopython", "Biopython", (a, n) => `biopython/${a}/${n}.py`],
  ["bioconductor", "Bioconductor", (a, n) => `bioconductor/${a}/${n}.R`],
];
const AREAS = { core: "Core", formats: "File formats", sequences: "Sequences", singlecell: "Single cell", stats: "Statistics", tables: "Tables", visualization: "Plots", workflows: "Workflows" };
// What "By project" shows, under its headings: [folder, name]. The repository's
// other folders (its tests, tools and records) are on GitHub.
export const GROUPS = [
  ["Languages", [["javascript", "JavaScript"], ["bl", "BioLang"], ["python", "Python"], ["r", "R"], ["dotnet", "C#"], ["go", "Go"], ["dart", "Dart"], ["c", "C"], ["biopython", "Biopython"], ["bioconductor", "Bioconductor"]]],
  ["Data", [["data", "Data files"], ["expected", "Expected results"]]],
  ["Small examples", [["bio-tools", "bio.tools examples"]]],
  ["Phone and web apps", [["mobile/flutter", "Flutter"], ["mobile/maui", ".NET MAUI"], ["mobile/react-native", "React Native"], ["apps/shiny", "Shiny"], ["apps/streamlit", "Streamlit"]]],
];
const SHOWN_FOLDERS = [...new Set(GROUPS.flatMap(([, list]) => list.map(([folder]) => folder.split("/")[0])))];
export const shown = (path) => SHOWN_FOLDERS.some((folder) => path.startsWith(`${folder}/`));
// The folders with a download of their own. The phone apps have none: they are
// made ready by mobile/tools from the whole repository, beside a BioLang one.
export const PROJECTS = GROUPS.flatMap(([, list]) => list.map(([folder]) => folder)).filter((folder) => !/^(data|expected|mobile)\b/.test(folder));
// What goes with each: its READMEs run tools/run_samples.py, which reads catalogue/.
const WITH_IT = /^(data|expected|catalogue|tools)\/|^(LICENSE|README\.md|run-all\.(sh|ps1)|apps\/README\.md)$/;
// The small examples stand alone: their files are all they need.
export const ALONE = ["bio-tools"];
/** The files of a project's download, or of the whole repository's. */
export const inDownload = (folder) => (path) => ALONE.includes(folder) ? path === "LICENSE" || path.startsWith(`${folder}/`) : !folder || path.startsWith(`${folder}/`) || (WITH_IT.test(path) && (path !== "apps/README.md" || folder.startsWith("apps/")));
const COLOURS = { bl: "biolang", mjs: "javascript", cjs: "javascript", js: "javascript", jsx: "javascript", ts: "typescript", tsx: "typescript", py: "python", r: "r", cs: "csharp", go: "go", mod: "go", dart: "dart", c: "c", h: "c", cpp: "cpp", cc: "cpp", m: "objectivec", mm: "objectivec", java: "java", kt: "kotlin", kts: "kotlin", swift: "swift", gradle: "gradle", json: "json", yaml: "yaml", yml: "yaml", md: "markdown", sh: "bash", ps1: "powershell", bat: "dos", cmake: "cmake", rb: "ruby", podfile: "ruby", gemfile: "ruby", properties: "properties", toml: "ini", xcconfig: "ini", pro: "ini", gitignore: "ini", gitattributes: "ini", css: "css", xml: "xml", html: "xml", svg: "xml", xaml: "xml", csproj: "xml", config: "xml", plist: "xml", storyboard: "xml", appxmanifest: "xml", manifest: "xml", xcscheme: "xml", xcworkspacedata: "xml", xcsettings: "xml", entitlements: "xml", xcprivacy: "xml", pbxproj: "javascript", "cmakelists.txt": "cmake", makefile: "makefile", gradlew: "bash" };
const IMAGES = /\.(png|jpe?g|gif|webp|ico|svg)$/i;
const SHOWN = 400_000; // characters of a file on its page; the whole is a link away

const pascal = (s) => s.split("_").map((w) => w[0].toUpperCase() + w.slice(1)).join("");
const WORDS = { blast: "BLAST", orf: "ORF", qc: "QC", pca: "PCA", genbank: "GenBank", kmers: "k-mers" };
const NAMES = { errors_sessions: "Errors and sessions", blast_protein: "BLAST and proteins", fastq_qc: "FASTQ quality control" };
const spoken = (name) => NAMES[name] ?? name.split("_").map((w, i) => WORDS[w] ?? (i ? w : w[0].toUpperCase() + w.slice(1))).join(" ").replace(/^k-/, "K-");
const html = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
const size = (n) => (n < 1000 ? `${n} bytes` : n < 1e6 ? `${(n / 1000).toFixed(n < 1e4 ? 1 : 0)} kB` : `${(n / 1e6).toFixed(1)} MB`);
const web = (path) => path.split("/").map(encodeURIComponent).join("/");

/** Every file git has, with its content. */
export function repository() {
  const files = new Map();
  for (const path of git("ls-files", "-z").split("\0").filter(Boolean).sort()) {
    if (!existsSync(join(repo, path))) continue;
    const bytes = readFileSync(join(repo, path));
    files.set(path, { path, bytes, binary: bytes.subarray(0, 8000).includes(0) });
  }
  return files;
}

/** Each entry of the catalogue, with the languages that have it. */
export function samplesOf(files) {
  return [...files.keys()].map((p) => /^catalogue\/([^/]+)\/([^/]+)\.json$/.exec(p)).filter(Boolean).map(([path, area, name]) => {
    const facts = JSON.parse(files.get(path).bytes.toString("utf8"));
    const colon = facts.title.indexOf(": ");
    let [short, about] = colon > 0 && colon < 40 ? [facts.title.slice(0, colon), facts.title.slice(colon + 2)] : [facts.title, ""];
    // A long title is what the sample is about; its name is its file's.
    if (short.length > 40) [short, about] = [spoken(name), facts.title];
    return {
      area, name, facts, short, about,
      code: LANGUAGES.map(([id, label, where]) => ({ id, label, path: where(area, name) })).filter((c) => files.has(c.path)),
      expected: files.has(`expected/${area}/${name}.txt`) ? `expected/${area}/${name}.txt` : null,
    };
  });
}

// Where things are. A file's page is a folder, so its address is its path; the
// raw copy of a text is .txt, or a web page in the repository would run here.
export const fileUrl = (path) => (path ? `/files/${web(path).replace(/(^|\/)index\.html$/, "$1index.html-file")}/` : "/files/");
const rawUrl = (file) => `/raw/${web(file.path)}${file.binary || IMAGES.test(file.path) ? "" : ".txt"}`;
const sampleUrl = (s) => `/samples/${s.area}/${s.name}/`;

function coloured(path, text) {
  const name = path.split("/").pop().toLowerCase();
  const language = COLOURS[name] ?? COLOURS[name.split(".").pop()];
  return language && text.length < 200_000 ? hljs.highlight(text, { language, ignoreIllegals: true }).value : html(text);
}

/** A file's text with its line numbers beside it, which are not copied with it. */
function codeBlock(file) {
  let text = file.bytes.toString("utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n");
  const lines = text.replace(/\n$/, "").split("\n").length;
  let cut = "";
  if (text.length > SHOWN) {
    text = text.slice(0, text.lastIndexOf("\n", SHOWN) + 1);
    cut = `<p class="cut">The first ${text.split("\n").length - 1} of ${lines} lines. <a href="${rawUrl(file)}">Open the whole file</a></p>`;
  }
  const shown = text.replace(/\n$/, "").split("\n").length;
  return `<div class="code" tabindex="0" role="region" aria-label="${html(file.path)}"><pre class="numbers" aria-hidden="true">${Array.from({ length: shown }, (_, i) => i + 1).join("\n")}</pre><pre class="source"><code>${coloured(file.path, text)}</code></pre></div>${cut}`;
}

const actions = (file, more = "") => `<span class="actions">${file.binary ? "" : `<button type="button" data-copy="${rawUrl(file)}">Copy</button>`}<a class="button" href="${rawUrl(file)}" download="${html(file.path.split("/").pop())}">Download${more ? " file" : ""}</a>${more}<a class="button" href="${GITHUB}/blob/main/${web(file.path)}">GitHub</a></span>`;

/** A README as GitHub lays it out, its links and pictures pointing here. */
function markdown(files, from, text) {
  const target = (href, picture) => {
    if (/^([a-z]+:|#|\/\/)/i.test(href)) return href;
    const [, path, hash = ""] = /^([^#]*)(#.*)?$/.exec(href);
    const full = posix.normalize(posix.join(posix.dirname(from), decodeURIComponent(path))).replace(/\/$/, "").replace(/^\.$/, "");
    if (picture && files.has(full)) return rawUrl(files.get(full));
    if (picture) return `https://raw.githubusercontent.com/oriclabs/biolang-samples/main/${web(full)}`;
    const known = files.has(full) || !full || [...files.keys()].some((p) => p.startsWith(`${full}/`));
    return known ? fileUrl(full) + hash : `${GITHUB}/blob/main/${full}${hash}`;
  };
  const used = new Map();
  const marked = new Marked({
    walkTokens(token) {
      if (token.type === "link") token.href = target(token.href);
      if (token.type === "image") token.href = target(token.href, true);
      if (token.type === "html") token.text = token.text.replace(/(<img[^>]*\ssrc=")([^"]+)"/g, (_, start, src) => `${start}${target(src, true)}"`);
    },
    renderer: {
      code({ text: code, lang }) {
        const language = { bl: "biolang", biolang: "biolang" }[lang] ?? (hljs.getLanguage(lang ?? "") ? lang : null);
        return `<pre tabindex="0"><code>${language ? hljs.highlight(code, { language, ignoreIllegals: true }).value : html(code)}</code></pre>\n`;
      },
      // The same anchors as on GitHub, which the READMEs link to.
      heading({ tokens, depth }) {
        const inner = this.parser.parseInline(tokens);
        const id = inner.replace(/<[^>]+>/g, "").replace(/&[a-z]+;/g, "").toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, "").trim().replace(/\s/g, "-");
        const again = used.get(id) ?? 0;
        used.set(id, again + 1);
        return `<h${depth} id="${id}${again ? `-${again}` : ""}">${inner}</h${depth}>\n`;
      },
    },
  });
  return `<article class="readme">${marked.parse(text).replace(/<table>/g, '<div class="scroll" tabindex="0"><table>').replace(/<\/table>/g, "</table></div>")}</article>`;
}

const crumbs = (path) => {
  const parts = path.split("/").filter(Boolean);
  return `<nav class="crumbs" aria-label="Where this is"><a href="/files/">biolang-samples</a>${parts.map((part, i) => ` / ${i + 1 === parts.length ? `<b>${html(part)}</b>` : `<a href="${fileUrl(parts.slice(0, i + 1).join("/"))}">${html(part)}</a>`}`).join("")}</nav>`;
};

function shell({ title, description, view, kind, body }) {
  const nav = (id, href, text) => `<a href="${href}" data-view="${id}"${view === id ? ' aria-current="true"' : ""}>${text}</a>`;
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${html(title)}</title><meta name="description" content="${html(description)}"><link rel="icon" href="/favicon.svg">
<script src="/design/theme.js"></script>
<link rel="stylesheet" href="/design/tokens.css"><link rel="stylesheet" href="/design/base.css"><link rel="stylesheet" href="/site.css"></head>
<body><a class="skip" href="#view">Skip to the content</a>
<header class="top"><button type="button" id="open-tree" aria-expanded="false" aria-controls="side" hidden>Browse</button><a class="brand" href="/"><img src="/favicon.svg" alt="" width="26" height="26">BioLang Samples</a><span class="sections"><a href="https://biolang.dev/docs/">Docs</a><a href="https://learn.biolang.dev/">Learn</a><a href="${GITHUB}">GitHub</a></span><button id="theme" type="button" hidden>Dark</button></header>
<div class="frame"><aside id="side" aria-label="Browse"><div class="views">${nav("samples", "/", "By sample")}${nav("files", "/files/", "By project")}</div>
<div class="find" hidden><input id="find" type="search" placeholder="Search (press /)" aria-label="Search samples and files" autocomplete="off" spellcheck="false"></div><nav id="tree" aria-label="Contents"></nav></aside>
<main id="view" tabindex="-1" data-view="${view}" data-kind="${kind}">
${body}
</main></div>
<div class="sr" id="said" aria-live="polite"></div>
<script src="/site.js"></script></body></html>
`;
}

/** Every page and copied file: a map from its path in the site to its content. */
export function build() {
  const all = repository();
  const files = new Map([...all].filter(([path]) => shown(path)));
  const samples = samplesOf(all);
  const out = new Map();
  const page = (url, about) => out.set(`${decodeURIComponent(url).slice(1)}index.html`, shell(about));

  const folders = new Map([["", new Set()]]);
  for (const path of files.keys()) {
    const parts = path.split("/");
    for (let i = 0; i < parts.length; i++) {
      const folder = parts.slice(0, i).join("/");
      if (!folders.has(folder)) folders.set(folder, new Set());
      folders.get(folder).add(parts.slice(0, i + 1).join("/"));
    }
  }

  for (const file of files.values()) {
    out.set(decodeURIComponent(rawUrl(file)).slice(1), file.bytes);
    const picture = IMAGES.test(file.path) ? `<p class="picture"><img src="${rawUrl(file)}" alt="${html(file.path.split("/").pop())}"></p>` : "";
    const text = file.binary ? "" : file.path.endsWith(".md")
      ? `${markdown(files, file.path, file.bytes.toString("utf8"))}<details class="as-written"><summary>As written</summary>${codeBlock(file)}</details>` : codeBlock(file);
    page(fileUrl(file.path), {
      title: `${file.path} - BioLang Samples`, description: `${file.path} in the BioLang samples repository.`, view: "files", kind: "file",
      body: `<div class="bar">${crumbs(file.path)}<span class="size">${size(file.bytes.length)}</span>${actions(file)}</div>${picture}${text || picture ? text : '<p class="pad">This file is not text. Download it to open it.</p>'}`,
    });
  }

  for (const [folder, inside] of folders) {
    const entries = [...inside].sort((a, b) => folders.has(b) - folders.has(a) || a.localeCompare(b, "en"));
    const readme = files.get(folder ? `${folder}/README.md` : "README.md");
    const project = PROJECTS.includes(folder);
    if (project || !folder) {
      const name = folder ? folder.split("/").pop() : "biolang-samples";
      const wanted = inDownload(folder);
      out.set(`downloads/${name}.zip`, zip([...all.values()].filter((f) => wanted(f.path)).map((f) => ({ name: `biolang-samples/${f.path}`, bytes: f.bytes }))));
    }
    const name = folder ? folder.split("/").pop() : "biolang-samples";
    const archive = out.get(`downloads/${name}.zip`);
    if (!folder) continue; // its page is below, once every download is made
    page(fileUrl(folder), {
      title: `${folder || "All projects"} - BioLang Samples`, description: `The files of ${folder || "the BioLang samples repository"}.`, view: "files", kind: "folder",
      body: `<div class="bar">${crumbs(folder)}<span class="actions">${project ? `<a class="button" href="/downloads/${name}.zip" download>Download this project (${size(archive.length)})</a>` : folder.startsWith("mobile/") ? `<a class="button" href="/downloads/biolang-samples.zip" download title="The app is made ready from the whole repository: see mobile/README.md">Download the whole repository</a>` : ""}<a class="button" href="${GITHUB}/tree/main/${web(folder)}">GitHub</a></span></div>
<ul class="listing">${entries.map((p) => `<li><a href="${fileUrl(p)}" class="${folders.has(p) ? "folder" : "file"}">${html(p.split("/").pop())}</a>${folders.has(p) ? "" : `<span>${size(files.get(p).bytes.length)}</span>`}</li>`).join("")}</ul>${readme ? markdown(files, readme.path, readme.bytes.toString("utf8")) : ""}`,
    });
  }

  // A language's folder as one download, with the data and expected results it needs.
  const project = (id) => `/downloads/${id.split("/").pop()}.zip`;
  const weight = (id) => size(out.get(project(id).slice(1)).length);
  const cards = (list) => `<ul class="projects">${list.map(([folder, label]) => PROJECTS.includes(folder)
    ? `<li><a href="${fileUrl(folder)}"><b>${html(label)}</b><span>Files and how to run</span></a><a class="get" href="${project(folder)}" download>Download<span class="sr"> the ${html(label)} project</span> (${weight(folder)})</a></li>`
    : `<li><a href="${fileUrl(folder)}"><b>${html(label)}</b><span>${folder.startsWith("mobile/") ? "Files and how to build" : "Used by every language"}</span></a></li>`).join("")}</ul>`;
  const phones = `<p>The phone apps are built from the <a href="/downloads/biolang-samples.zip" download>whole repository (${weight("biolang-samples")})</a>, beside a copy of BioLang's own: <a href="${fileUrl("mobile")}">what you need first</a>.</p>`;
  const whole = (path) => { const id = path.split("/")[0]; return `<a class="button" href="${project(id)}" download title="Every ${html(GROUPS[0][1].find((l) => l[0] === id)[1])} sample, with its data (${weight(id)})">Download project</a>`; };

  for (const s of samples) {
    const { facts } = s;
    const inputs = (facts.inputs ?? []).filter((p) => files.has(p));
    const missing = Object.entries(facts.not_applicable ?? {}).map(([id, why]) => `<li><b>${html(LANGUAGES.find(([l, , where]) => where(s.area, s.name).split("/")[0] === id || l === id)?.[1] ?? id)}</b>: ${html(why?.reason ?? why)}</li>`);
    const plots = s.area === "visualization" ? [...files.keys()].filter((p) => /^docs\/.*\.(svg|png)$/.test(p)) : [];
    const panels = [
      s.expected && ["output", "Output", `<p class="note">Every language prints this. It comes from the versions without BioLang (Biopython, Bioconductor).</p>${codeBlock(files.get(s.expected))}`],
      plots.length && ["plots", "Plots", `<div class="plots">${plots.map((p) => `<figure><a href="${fileUrl(p)}"><img loading="lazy" src="${rawUrl(files.get(p))}" alt="${html(p.split("/").slice(-2).join(", "))}"></a><figcaption>${html(p.split("/").slice(-2).join("/"))}</figcaption></figure>`).join("")}</div>`],
      inputs.length && ["data", "Data", `<ul class="listing">${inputs.map((p) => `<li><a class="file" href="${fileUrl(p)}">${html(p)}</a><span>${size(files.get(p).bytes.length)}</span></li>`).join("")}</ul>`],
      (facts.notes?.length || missing.length) && ["notes", "How it compares", `<p class="note">For checking: where BioLang, Biopython and Bioconductor differ, and how each version deals with it.</p><ul class="notes">${(facts.notes ?? []).map((n) => `<li>${html(n)}</li>`).join("")}${missing.join("")}</ul>`],
    ].filter(Boolean);
    page(sampleUrl(s), {
      title: `${s.short} in BioLang and ${s.code.length - 1} other languages`, description: facts.title, view: "samples", kind: "sample",
      body: `<div class="bar"><h1>${html(s.short)}</h1></div>
<details class="intro" open><summary>About this sample</summary><dl><div><dt>What it does</dt><dd>${html(facts.about.what)}</dd></div><div><dt>When you would use it</dt><dd>${html(facts.about.when)}</dd></div><div><dt>What to look at</dt><dd>${html(facts.about.look)}${facts.about.learn ? ` <a href="${facts.about.learn}">Learn more in the tutorial</a>` : ""}</dd></div></dl></details>
<div class="chooser" hidden><div role="tablist" aria-label="Language">${s.code.map((c) => `<button type="button" role="tab" id="tab-${c.id}" aria-controls="pane-${c.id}" data-language="${c.id}">${html(c.label)}</button>`).join("")}</div><label>Beside it <select id="beside"><option value="">nothing</option>${s.code.map((c) => `<option value="${c.id}">${html(c.label)}</option>`).join("")}</select></label></div>
<div class="panes">${s.code.map((c) => `<section class="pane" id="pane-${c.id}" data-language="${c.id}" aria-label="${html(c.label)}"><div class="file-bar"><b>${html(c.label)}</b><a href="${fileUrl(c.path)}">${html(c.path)}</a>${actions(files.get(c.path), whole(c.path))}</div>${codeBlock(files.get(c.path))}</section>`).join("\n")}</div>
<div class="below"><div class="below-bar" hidden><div role="tablist" aria-label="About this sample">${panels.map(([id, label]) => `<button type="button" role="tab" id="about-${id}" aria-controls="panel-${id}">${label}</button>`).join("")}</div><span><button type="button" id="taller" aria-pressed="false">Expand</button> <button type="button" id="fold" aria-expanded="true"><svg viewBox="0 0 16 16" aria-hidden="true"><path d="M3 5.5 8 10.5 13 5.5"/></svg><span>Hide</span></button></span></div>${panels.map(([id, label, inner]) => `<section class="panel" id="panel-${id}" aria-label="${label}"><h2>${label}</h2>${inner}</section>`).join("\n")}</div>`,
    });
  }

  const areas = [...new Set(samples.map((s) => s.area))];
  page("/", {
    title: "BioLang Samples", description: "Bioinformatics samples in BioLang, JavaScript, Python, R, C#, Go, Dart and C, beside Biopython and Bioconductor.", view: "samples", kind: "home",
    body: `<div class="home"><h1>${samples.length} samples, each in up to ${LANGUAGES.length} languages</h1>
<p>Each sample does one task in BioLang, in every BioLang SDK, and in Biopython and Bioconductor. All of them print the same result, which is checked. Choose a sample to read it in your language, or two side by side.</p>
<h2 id="download">Download a project</h2><p>Every sample in one language, with its data and expected results.</p>${cards(GROUPS[0][1])}
${areas.map((area) => `<h2>${html(AREAS[area] ?? area)}</h2><ul class="samples">${samples.filter((s) => s.area === area).map((s) => `<li><a href="${sampleUrl(s)}"><b>${html(s.short)}</b>${s.about ? `<span>${html(s.about)}</span>` : ""}</a></li>`).join("")}</ul>`).join("\n")}
<h2>Phone and web apps</h2>${phones}${cards(GROUPS.find(([label]) => label.startsWith("Phone"))[1])}
<h2>Small examples</h2><p>The six scripts of <a href="https://bio.tools/biolang">BioLang's entry on bio.tools</a>, in BioLang, Python, R and JavaScript, with their data in one small download.</p>${cards(GROUPS.find(([label]) => label.startsWith("Small"))[1])}</div>`,
  });

  page("/files/", {
    title: "Projects - BioLang Samples", description: "The BioLang samples as one project for each language, to read or download.", view: "files", kind: "home",
    body: `<div class="home"><h1>Projects</h1><p>The samples as one project for each language. A download has the project with its data and expected results.</p>
${GROUPS.map(([label, list]) => `<h2>${html(label)}</h2>${label.startsWith("Phone") ? phones : ""}${cards(list)}`).join("\n")}
<p>Everything is <a href="${GITHUB}">on GitHub</a>, with the tests and tools too, or in <a href="/downloads/biolang-samples.zip" download>one download (${weight("biolang-samples")})</a>.</p></div>`,
  });

  out.set("tree.json", JSON.stringify({
    groups: GROUPS,
    samples: samples.map((s) => ({ area: AREAS[s.area] ?? s.area, name: s.short, url: sampleUrl(s), words: `${s.name} ${s.facts.title} ${(s.facts.builtins ?? []).join(" ")}` })),
    files: [...files.keys()],
  }));
  page("/404/", { title: "Not found - BioLang Samples", description: "No such page.", view: "files", kind: "missing", body: '<div class="home"><h1>There is nothing at this address</h1><p>The file may have been moved. Search for it on the left, or start from <a href="/">the samples</a>.</p></div>' });
  out.set("404.html", out.get("404/index.html"));
  out.delete("404/index.html");
  out.set("_headers", `/*
  Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; font-src 'self'; img-src 'self' https:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
/raw/*
  X-Robots-Tag: noindex
`);
  return out;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === join(process.argv[1])) {
  const folder = process.argv[2];
  if (!folder) throw new Error("usage: node site/build.mjs <output folder>");
  const out = build();
  for (const [path, content] of out) {
    mkdirSync(dirname(join(folder, path)), { recursive: true });
    writeFileSync(join(folder, path), content);
  }
  for (const own of ["site.css", "site.js", "favicon.svg", "design"]) cpSync(join(here, own), join(folder, own), { recursive: true });
  console.log(`${out.size} files written to ${folder}`);
}
