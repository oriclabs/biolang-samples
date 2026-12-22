// The viewer around the pages: the tree, search, the languages, copying, and
// moving between pages without loading the frame again. Without it every page
// still shows its code, and every link works.
const view = document.getElementById("view");
const side = document.getElementById("side");
const treeBox = document.getElementById("tree");
const find = document.getElementById("find");
const said = document.getElementById("said");
const opener = document.getElementById("open-tree");
const make = (tag, props = {}, ...inside) => { const el = Object.assign(document.createElement(tag), props); el.append(...inside); return el; };

// ── The choice of language, shared with every biolang.dev site ──
const remembered = (key) => {
  const kept = document.cookie.match(new RegExp(`(?:^|; )biolang_${key}=([^;]*)`));
  return kept ? decodeURIComponent(kept[1]) : null;
};
const remember = (key, value) => {
  let text = `biolang_${key}=${encodeURIComponent(value)}; Path=/; SameSite=Lax; Max-Age=31536000`;
  if (location.protocol === "https:") text += "; Secure";
  if (/(^|\.)biolang\.dev$/.test(location.hostname)) text += "; Domain=.biolang.dev";
  document.cookie = text;
};

// ── Tabs ──
function tabs(list, show) {
  const buttons = [...list.querySelectorAll('[role="tab"]')];
  const pick = (button, focus) => {
    for (const b of buttons) { b.setAttribute("aria-selected", String(b === button)); b.tabIndex = b === button ? 0 : -1; }
    // Only the row of tabs moves, never the page.
    if (button.offsetLeft < list.scrollLeft || button.offsetLeft + button.offsetWidth > list.scrollLeft + list.clientWidth) list.scrollLeft = button.offsetLeft - 16;
    if (focus) button.focus();
    show(button);
  };
  for (const [i, button] of buttons.entries()) {
    button.addEventListener("click", () => pick(button));
    button.addEventListener("keydown", (event) => {
      const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
      if (step) { event.preventDefault(); pick(buttons[(i + step + buttons.length) % buttons.length], true); }
    });
  }
  return pick;
}

// ── A sample's page: one language, or two side by side ──
function samplePage() {
  const chooser = view.querySelector(".chooser");
  if (!chooser) return;
  const panes = [...view.querySelectorAll(".pane")], beside = view.querySelector("#beside");
  const has = (id) => panes.some((p) => p.dataset.language === id);
  const asked = new URLSearchParams(location.search);
  let first = [asked.get("lang"), remembered("language"), "javascript", "biolang"].find((id) => id && has(id)) ?? panes[0].dataset.language;
  let second = [asked.get("beside"), asked.has("lang") ? null : remembered("beside")].find((id) => id && has(id)) ?? "";
  const draw = () => {
    for (const p of panes) {
      const at = [first, second].indexOf(p.dataset.language);
      p.hidden = at < 0;
      p.classList.toggle("second", at === 1 && first !== second);
    }
    beside.value = second;
    view.querySelector(".panes").classList.toggle("two", Boolean(second) && second !== first);
    const query = new URLSearchParams({ lang: first, ...(second && second !== first && { beside: second }) });
    history.replaceState(history.state, "", `${location.pathname}?${query}${location.hash}`);
  };
  chooser.hidden = false;
  const pick = tabs(chooser.querySelector('[role="tablist"]'), (button) => { first = button.dataset.language; draw(); });
  chooser.addEventListener("click", (event) => { if (event.target.dataset.language) remember("language", first); });
  beside.addEventListener("change", () => { second = beside.value; remember("beside", second || "none"); draw(); });
  pick(chooser.querySelector(`[data-language="${first}"]`));

  const below = view.querySelector('.below [role="tablist"]');
  if (below?.children.length) {
    const box = view.querySelector(".below"), fold = view.querySelector("#fold"), taller = view.querySelector("#taller");
    below.parentElement.hidden = false;
    box.classList.add("tabbed");
    // "hidden", "tall" or "": kept from sample to sample.
    const size = (how, keep = true) => {
      box.classList.toggle("folded", how === "hidden");
      box.classList.toggle("tall", how === "tall");
      fold.querySelector("span").textContent = how === "hidden" ? "Show" : "Hide";
      fold.setAttribute("aria-expanded", String(how !== "hidden"));
      taller.hidden = how === "hidden";
      taller.textContent = how === "tall" ? "Shrink" : "Expand";
      taller.setAttribute("aria-pressed", String(how === "tall"));
      if (keep) try { localStorage.setItem("samples-panel", how); } catch { /* nothing is kept */ }
    };
    let opened = false;
    tabs(below, (button) => {
      for (const p of view.querySelectorAll(".panel")) p.hidden = p.id !== button.getAttribute("aria-controls");
      // Picking a tab of the folded panel opens it.
      if (opened && box.classList.contains("folded")) size("");
      opened = true;
    })(below.firstElementChild);
    const turn = () => size(box.classList.contains("folded") ? "" : "hidden");
    fold.addEventListener("click", turn);
    // So do the tab that is open, and the empty part of the bar.
    let was = null;
    below.addEventListener("pointerdown", (event) => { was = !box.classList.contains("folded") && event.target.closest?.('[aria-selected="true"]'); });
    below.parentElement.addEventListener("click", (event) => {
      if (event.target === below || event.target === below.parentElement || (was && event.target === was)) turn();
      was = null;
    });
    taller.addEventListener("click", () => size(box.classList.contains("tall") ? "" : "tall"));
    let kept = "";
    try { kept = localStorage.getItem("samples-panel") ?? ""; } catch { /* nothing was kept */ }
    size(kept, false);
  }
}

// ── A line of a file: #L12 marks it ──
function markLine(scroll) {
  const block = view.dataset.kind === "file" && view.querySelector(".code");
  if (!block) return;
  block.querySelector(".marked")?.remove();
  const line = Number(/^#L(\d+)$/.exec(location.hash)?.[1]);
  if (!line) return;
  const mark = make("div", { className: "marked" });
  mark.style.setProperty("--line", line);
  block.append(mark);
  if (scroll) mark.scrollIntoView({ block: "center" });
}
document.addEventListener("click", (event) => {
  const numbers = event.target.closest?.(".numbers");
  if (!numbers || view.dataset.kind !== "file") return;
  const height = parseFloat(getComputedStyle(numbers).lineHeight), top = parseFloat(getComputedStyle(numbers).paddingTop);
  const line = Math.floor((event.clientY - numbers.getBoundingClientRect().top - top) / height) + 1;
  history.replaceState(history.state, "", `#L${Math.max(1, line)}`);
  markLine(false);
});

// ── Copying ──
document.addEventListener("click", async (event) => {
  const button = event.target.closest?.("[data-copy]");
  if (!button) return;
  let done = "Copied";
  try { await navigator.clipboard.writeText(await (await fetch(button.dataset.copy)).text()); } catch { done = "Not copied"; }
  button.textContent = done;
  said.textContent = done;
  setTimeout(() => { button.textContent = "Copy"; }, 1500);
});

// ── The tree ──
let data = null;
const fileUrl = (path) => `/files/${path.split("/").map(encodeURIComponent).join("/").replace(/(^|\/)index\.html$/, "$1index.html-file")}/`;
const here = () => location.pathname;

function folderTree(paths) {
  const root = { folders: new Map(), files: [] };
  for (const path of paths) {
    const parts = path.split("/"), name = parts.pop();
    let at = root;
    for (const part of parts) {
      if (!at.folders.has(part)) at.folders.set(part, { folders: new Map(), files: [] });
      at = at.folders.get(part);
    }
    at.files.push([name, path]);
  }
  return root;
}
const sorted = (list) => list.sort(([a], [b]) => a.localeCompare(b, "en"));
function fillFolder(list, node, prefix) {
  for (const [name, inside] of sorted([...node.folders])) {
    const path = prefix + name, url = fileUrl(path);
    const inner = make("ul"), box = make("details", {}, make("summary", {}, name), inner);
    // Made when it opens: the phone apps have hundreds of files.
    const fill = () => { if (!inner.firstChild) fillFolder(inner, inside, `${path}/`); };
    box.addEventListener("toggle", () => { if (box.open) fill(); });
    if (here().startsWith(url)) { box.open = true; fill(); }
    list.append(make("li", {}, box));
  }
  for (const [name, path] of sorted(node.files)) list.append(make("li", {}, make("a", { href: fileUrl(path), textContent: name })));
}

function drawTree() {
  if (!data) return;
  const words = find.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
  treeBox.replaceChildren();
  const list = make("ul");
  if (words.length) {
    const hit = (text) => words.every((w) => text.toLowerCase().includes(w));
    const samples = data.samples.filter((s) => hit(s.words)), files = data.files.filter(hit);
    for (const s of samples) list.append(make("li", {}, make("a", { href: s.url }, s.name, make("small", { textContent: s.area }))));
    for (const path of files.slice(0, 100)) list.append(make("li", {}, make("a", { href: fileUrl(path) }, path.split("/").pop(), make("small", { textContent: path }))));
    const count = samples.length + files.length;
    treeBox.append(make("p", { className: "count", textContent: count ? `${samples.length} samples, ${files.length} files${files.length > 100 ? " (the first 100 shown)" : ""}` : "Nothing found" }));
    said.textContent = `${count} found`;
  } else if (view.dataset.view === "samples") {
    for (const area of new Set(data.samples.map((s) => s.area))) {
      const inner = make("ul", {}, ...data.samples.filter((s) => s.area === area).map((s) => make("li", {}, make("a", { href: s.url, textContent: s.name }))));
      list.append(make("li", {}, make("details", { open: true, className: "category" }, make("summary", {}, make("span", { textContent: area }), make("small", { textContent: inner.children.length })), inner)));
    }
  } else {
    const root = folderTree(data.files);
    for (const [label, projects] of data.groups) {
      const inner = make("ul");
      for (const [folder, name] of projects) {
        const url = fileUrl(folder), files = make("ul"), box = make("details", { open: here().startsWith(url) }, make("summary", {}, name), files);
        const fill = () => { if (files.firstChild) return; files.append(make("li", {}, make("a", { href: url, textContent: label === "Data" || folder.startsWith("mobile/") ? "About" : "About and download" }))); fillFolder(files, folder.split("/").reduce((at, part) => at.folders.get(part), root), `${folder}/`); };
        box.addEventListener("toggle", () => { if (box.open) fill(); });
        if (box.open) fill();
        inner.append(make("li", {}, box));
      }
      list.append(make("li", {}, make("details", { open: true, className: "category" }, make("summary", {}, make("span", { textContent: label }), make("small", { textContent: projects.length })), inner)));
    }
  }
  treeBox.append(list);
  current();
}
function current() {
  for (const a of treeBox.querySelectorAll("a")) {
    if (new URL(a.href).pathname === here()) { a.setAttribute("aria-current", "page"); a.scrollIntoView({ block: "nearest" }); } else a.removeAttribute("aria-current");
  }
}
// Up and down move through what the tree shows; left and right close and open.
side.addEventListener("keydown", (event) => {
  const on = event.target;
  if (event.key === "ArrowDown" || event.key === "ArrowUp") {
    const all = [...treeBox.querySelectorAll("a, summary")].filter((el) => el.offsetParent);
    const at = all.indexOf(on), next = event.key === "ArrowDown" ? all[at + 1] : at > 0 ? all[at - 1] : find;
    if (next) { event.preventDefault(); next.focus(); }
  } else if (on.tagName === "SUMMARY" && (event.key === "ArrowRight" || event.key === "ArrowLeft")) {
    event.preventDefault();
    on.parentElement.open = event.key === "ArrowRight";
  } else if (event.key === "Escape") {
    if (find.value) { find.value = ""; drawTree(); find.focus(); } else drawer(false);
  } else if (event.key === "Enter" && on === find) treeBox.querySelector("a")?.click();
});
find.addEventListener("input", drawTree);
document.addEventListener("keydown", (event) => {
  if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey || /^(INPUT|SELECT|TEXTAREA)$/.test(event.target.tagName)) return;
  event.preventDefault();
  drawer(true);
  find.focus();
  find.select();
});

// ── The tree on a phone ──
function drawer(open) {
  document.body.classList.toggle("browsing", open);
  opener.setAttribute("aria-expanded", String(open));
}
opener.hidden = false;
opener.addEventListener("click", () => { const open = !document.body.classList.contains("browsing"); drawer(open); if (open) find.focus(); });

// ── From page to page ──
function arrive(focus) {
  samplePage();
  markLine(true);
  for (const a of side.querySelectorAll(".views a")) a.dataset.view === view.dataset.view ? a.setAttribute("aria-current", "true") : a.removeAttribute("aria-current");
  if (focus) { view.focus({ preventScroll: true }); said.textContent = document.title; }
}
let going = 0;
async function go(url, push) {
  const turn = ++going;
  let text;
  try {
    const answer = await fetch(url.pathname);
    if (!answer.ok) throw new Error(answer.status);
    text = await answer.text();
  } catch { location.href = url.href; return; }
  if (turn !== going) return;
  const next = new DOMParser().parseFromString(text, "text/html"), main = next.getElementById("view");
  if (!main) { location.href = url.href; return; }
  if (push) history.pushState(null, "", url.href);
  document.title = next.title;
  const other = main.dataset.view !== view.dataset.view;
  Object.assign(view.dataset, { view: main.dataset.view, kind: main.dataset.kind });
  view.replaceChildren(...main.childNodes);
  view.scrollTop = 0;
  scrollTo(0, 0);
  drawer(false);
  if (other && !find.value) drawTree();
  else if (view.dataset.view === "files" && !find.value) drawTree();
  else current();
  arrive(true);
  if (url.hash && !/^#L\d+$/.test(url.hash)) document.getElementById(decodeURIComponent(url.hash.slice(1)))?.scrollIntoView();
}
document.addEventListener("click", (event) => {
  const link = event.target.closest?.("a[href]");
  if (!link || event.defaultPrevented || event.button || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey || link.target || link.hasAttribute("download")) return;
  const url = new URL(link.href);
  if (url.origin !== location.origin || /^\/(raw|downloads)\//.test(url.pathname) || (url.hash && url.pathname === location.pathname)) return;
  event.preventDefault();
  go(url, true);
});

addEventListener("popstate", () => go(new URL(location.href), false));

// ── Light and dark ──
const theme = document.getElementById("theme");
if (window.BioLangTheme) {
  const name = () => {
    const dark = BioLangTheme.get() === "dark";
    theme.textContent = dark ? "Light" : "Dark";
    theme.setAttribute("aria-label", dark ? "Use the light colours" : "Use the dark colours");
  };
  theme.hidden = false;
  theme.addEventListener("click", () => BioLangTheme.toggle());
  document.addEventListener("biolang:theme", name);
  name();
}

find.parentElement.hidden = false;
arrive(false);
fetch("/tree.json").then((r) => r.json()).then((tree) => { data = tree; drawTree(); });
