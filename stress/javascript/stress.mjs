// The stress harness's JavaScript (Node, WebAssembly) driver. Same command
// line and report format as stress/python/stress.py; stress/run_stress.py runs it.
//
//   node stress.mjs roundtrip --out report.json
//   node stress.mjs large <test> <size>
//   node stress.mjs builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
//   node stress.mjs lifecycle --out report.json
//
// The WebAssembly engine runs on the calling thread and has no interrupt, so
// a builtins case that never returns is stopped by the orchestrator (it kills
// the process and starts again after that case).
import { appendFileSync, readFileSync, writeFileSync } from "node:fs";
import { BioLang } from "biolang";

const SDK = "javascript";
const BIG = 2 ** 31; // inline limit for values we want back as data, not a handle

const args = process.argv.slice(2);
const area = args[0];
const opt = (name, fallback) => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 ? args[i + 1] : fallback;
};

const rssMb = () => Math.round(process.memoryUsage().rss / 2 ** 20 * 10) / 10;

function describe(v, limit = 160) {
  let text;
  try {
    if (typeof v === "bigint") text = `${v}n`;
    else if (v === undefined) text = "undefined";
    else if (typeof v === "number" && Object.is(v, -0)) text = "-0";
    else if (v instanceof Map) text = `Map(${JSON.stringify([...v])})`;
    else if (v instanceof Set) text = `Set(${JSON.stringify([...v], (_, x) => (typeof x === "bigint" ? `${x}n` : x))})`;
    else if (ArrayBuffer.isView(v)) text = `${v.constructor.name}[${[...v].slice(0, 8)}]`;
    else if (v && typeof v === "object" && v.constructor && v.constructor.name !== "Object" && !Array.isArray(v)) {
      text = `${v.constructor.name} ${JSON.stringify(v, (_, x) => (typeof x === "bigint" ? `${x}n` : x))}`;
    } else {
      text = JSON.stringify(v, (_, x) => {
        if (typeof x === "bigint") return `${x}n`;
        if (typeof x === "number" && !Number.isFinite(x)) return String(x);
        return x;
      });
    }
  } catch (e) {
    text = `<describe failed: ${e.message}>`;
  }
  if (text === undefined) text = String(v);
  return text.length > limit ? text.slice(0, limit - 3) + "..." : text;
}

function typeName(v) {
  if (v === null) return "null";
  if (v === undefined) return "undefined";
  if (typeof v === "object") return v.constructor?.name ?? "Object";
  return typeof v;
}

function same(a, b) {
  if (typeName(a) !== typeName(b)) return false;
  if (typeof a === "number") return Object.is(a, b) || (Number.isNaN(a) && Number.isNaN(b));
  if (Array.isArray(a) || ArrayBuffer.isView(a)) return a.length === b.length && [...a].every((x, i) => same(x, b[i]));
  if (a instanceof Set) return a.size === b.size && [...a].every((x) => b.has(x));
  if (a instanceof Map) return a.size === b.size && [...a].every(([k, x]) => same(x, b.get(k)));
  if (a && typeof a === "object") {
    const ka = Object.keys(a), kb = Object.keys(b);
    return ka.length === kb.length && ka.every((k) => same(a[k], b[k]));
  }
  return a === b;
}

// ------------------------------------------------------------------ round trips

async function roundtrip(out) {
  const bl = await BioLang.create({ network: false, onOutput: () => {} });
  bl.evalValue("fn id(x) { x }");
  const cases = [
    ["int_0", 0, "0"], ["int_neg1", -1, "-1"], ["int_2p31", 2 ** 31, "2147483648"],
    ["int_2p53p1", 2n ** 53n + 1n, "9007199254740993"], ["int_max64", 2n ** 63n - 1n, "9223372036854775807"],
    ["int_min64", -(2n ** 63n), null], ["int_2p64", 2n ** 64n, null],
    ["int_2p53_number", 2 ** 53, "9007199254740992"],
    ["float_0.1", 0.1, "0.1"], ["float_neg0", -0, "-0.0"], ["float_1e308", 1e308, "1e308"],
    ["float_5e-324", 5e-324, "5e-324"], ["float_nan", NaN, null], ["float_inf", Infinity, null],
    ["float_neginf", -Infinity, null], ["float_whole", 2.0, "2.0"],
    ["str_empty", "", '""'], ["str_unicode", "héllo wörld ñ", '"héllo wörld ñ"'],
    ["str_emoji", "DNA 🧬 test", '"DNA 🧬 test"'], ["str_combining", "é ä", null],
    ["str_nul", "a\u0000b", null], ["str_long", "x".repeat(1_000_000), null],
    ["str_lone_surrogate", "a\ud800b", null],
    ["bool_true", true, "true"], ["bool_false", false, "false"], ["null", null, "nil"],
    ["undefined", undefined, null],
    ["list_empty", [], "[]"], ["list_nested", [[1, 2], [3, [4, 5]]], "[[1, 2], [3, [4, 5]]]"],
    ["list_mixed", [1, 2.5, "x", null, true], '[1, 2.5, "x", nil, true]'],
    ["list_sparse", [1, , 3], null], // eslint-disable-line no-sparse-arrays
    ["map_nested", { a: { b: { c: 1 } } }, "{a: {b: {c: 1}}}"],
    ["map_unicode_keys", { "ключ": 1, "名前": 2 }, null],
    ["map_nonident_keys", { "a b": 1, "1x": 2, "": 3, "a-b": 4 }, null],
    ["map_empty", {}, "{}"], ["js_Map", new Map([["a", 1]]), null],
    ["set", new Set([1, 2, 3]), "set([1, 2, 3])"],
    ["dna", bl.dna("ATGC"), 'dna"ATGC"'],
    ["typed_f64", new Float64Array([1, 2.5]), null], ["typed_i32", new Int32Array([1, 2]), null],
    ["typed_u8", new Uint8Array([1, 2, 255]), null], ["date", new Date("2024-01-02T00:00:00Z"), null],
    ["function", (x) => x, null], ["symbol", Symbol("s"), null],
    ["table_mixed", bl.table([{ i: 1, f: 1.5, s: "x", b: true }, { i: 2, f: 2.5, s: "y", b: false }]), null],
    ["table_nulls", bl.table([{ i: null, f: null, s: null, b: null }, { i: 1, f: 1.5, s: "x", b: true }]), null],
    ["table_1col", bl.table([{ only: 1 }, { only: 2 }]), null],
    ["table_unicode_cols", bl.table([{ "名前": 1, "a b": 2 }]), null],
  ];
  // RNA and protein through BioLang's own constructors.
  for (const [id, code] of [["rna", 'rna"AUGC"'], ["protein", 'protein"MKV"'], ["dna_lower", 'dna("atgc")']]) {
    try { cases.push([id, bl.evalValue(code), code]); } catch (e) { cases.push([id, `<could not make: ${e.message}>`, null]); }
  }
  const results = [];
  for (const [id, value, literal] of cases) {
    const routes = [
      ["set_get", (v) => { bl.setValue("v", v); return bl.getValue("v", { maximumInlineBytes: BIG }); }],
      ["call_id", (v) => bl.callValue("id", [v], { maximumInlineBytes: BIG })],
    ];
    for (const [route, fn] of routes) {
      const rec = { id, route, input: describe(value) };
      try {
        const back = fn(value);
        rec.ok = true;
        rec.back_type = typeName(back);
        rec.back = describe(back);
        rec.verdict = same(value, back) ? "exact" : "changed";
        if (route === "set_get") {
          try {
            rec.bl_type = bl.evalValue("type(v)");
            rec.bl_str = describe(bl.evalValue("str(v)"), 120);
          } catch (e) { rec.bl_type = `error ${e.message.split("\n")[0]}`; }
        }
      } catch (e) {
        rec.ok = false; rec.verdict = "error"; rec.error = `${e.name}: ${String(e.message).split("\n")[0]}`;
      }
      results.push(rec);
    }
    if (literal) {
      const rec = { id, route: "eval_literal", input: literal };
      try {
        const back = bl.evalValue(literal, { maximumInlineBytes: BIG });
        Object.assign(rec, { ok: true, back_type: typeName(back), back: describe(back), verdict: same(value, back) ? "exact" : "changed" });
      } catch (e) {
        Object.assign(rec, { ok: false, verdict: "error", error: `${e.name}: ${String(e.message).split("\n")[0]}` });
      }
      results.push(rec);
    }
  }
  bl.dispose();
  write(out, "roundtrip", results);
}

// ------------------------------------------------------------------ large data

const BL_TABLE = (n) => `let t = table({id: range(0, ${n}), score: range(0, ${n}) |> map(|i| i * 0.5), ` +
  `name: range(0, ${n}) |> map(|i| "g" + str(i)), flag: range(0, ${n}) |> map(|i| i % 2 == 0), ` +
  `maybe: range(0, ${n}) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})`;

function hostRows(n) {
  const rows = new Array(n);
  for (let i = 0; i < n; i++) {
    rows[i] = { id: i, score: i * 0.5, name: `g${i}`, flag: i % 2 === 0, maybe: i % 10 === 0 ? null : i * 0.25 };
  }
  return rows;
}

async function large(test, n) {
  const bl = await BioLang.create({ network: false, onOutput: () => {} });
  const rec = { sdk: SDK, test, size: n, ok: true };
  let t0 = performance.now();
  const secs = () => (performance.now() - t0) / 1000;
  try {
    if (test === "table_in") {
      const rows = hostRows(n);
      t0 = performance.now();
      bl.setValue("t", bl.table(rows)); // bl.table runs table() on the rows, then setValue passes it back
      rec.seconds = secs();
      rec.check = bl.evalValue("nrow(t)");
    } else if (test === "table_out") {
      bl.evalValue(BL_TABLE(n) + "\nnil");
      t0 = performance.now();
      const back = bl.getValue("t", { maximumInlineBytes: BIG });
      rec.seconds = secs();
      rec.back_type = typeName(back);
      const t1 = performance.now();
      const rows = back.toRows ? back.toRows() : back;
      rec.to_rows_seconds = (performance.now() - t1) / 1000;
      rec.check = rows.length;
    } else if (test === "list_in") {
      const data = Array.from({ length: n }, (_, i) => i * 0.5);
      t0 = performance.now();
      bl.setValue("l", data);
      rec.seconds = secs();
      rec.check = bl.evalValue("len(l)");
    } else if (test === "list_out") {
      bl.evalValue(`let l = range(0, ${n}) |> map(|i| i * 0.5)\nnil`);
      t0 = performance.now();
      const back = bl.getValue("l", { maximumInlineBytes: BIG });
      rec.seconds = secs();
      rec.back_type = typeName(back);
      rec.check = back.length;
    } else if (test === "dna_in") {
      const seq = bl.dna("ACGT".repeat(n / 4));
      t0 = performance.now();
      bl.setValue("d", seq);
      rec.seconds = secs();
      rec.check = bl.evalValue("len(d)");
    } else if (test === "dna_out") {
      bl.evalValue(`let d = dna(str_repeat("ACGT", ${n / 4}))\nnil`);
      t0 = performance.now();
      const back = bl.getValue("d", { maximumInlineBytes: BIG });
      rec.seconds = secs();
      rec.back_type = typeName(back);
      rec.check = String(back).length;
    } else if (test === "calls") {
      t0 = performance.now();
      for (let i = 0; i < n; i++) bl.callValue("abs", [-1]);
      rec.seconds = secs();
      rec.us_per_call = rec.seconds / n * 1e6;
      t0 = performance.now();
      for (let i = 0; i < n; i++) bl.abs(-1);
      rec.method_us_per_call = secs() / n * 1e6;
      rec.check = n;
    } else if (test === "leak") {
      const rows = bl.table(hostRows(n));
      const rss = [];
      t0 = performance.now();
      for (let i = 0; i < 50; i++) {
        bl.setValue("t", rows);
        bl.getValue("t", { maximumInlineBytes: BIG });
        rss.push(rssMb());
      }
      rec.seconds = secs();
      rec.rss_mb_by_iteration = rss;
      rec.check = 50;
    } else {
      throw new Error(`unknown test ${test}`);
    }
  } catch (e) {
    Object.assign(rec, { ok: false, error: `${e.name}: ${String(e.message).slice(0, 300)}`, seconds: secs() });
  }
  rec.rss_mb = rssMb();
  bl.dispose();
  console.log(JSON.stringify(rec));
}

// ------------------------------------------------------------------ builtins

async function builtins(casesPath, start, resultsPath) {
  const cases = readFileSync(casesPath, "utf8").split("\n").filter(Boolean).map((l) => JSON.parse(l));
  const put = (rec) => appendFileSync(resultsPath, JSON.stringify(rec) + "\n");
  for (const c of cases.slice(start)) {
    if (!c.program) { put({ id: c.id, status: "skip", reason: c.skip }); continue; }
    if (!c.wasm) { put({ id: c.id, status: "not_in_wasm" }); continue; }
    put({ id: c.id, status: "started" });
    let printed = "";
    const bl = await BioLang.create({ network: false, onOutput: (t) => { printed += t; } });
    const rec = { id: c.id };
    const t0 = performance.now();
    try {
      bl.evalValue(c.program + "\nnil");
      Object.assign(rec, { status: "ok", output: printed });
      try { rec.str = bl.evalValue("str(__r)", { maximumInlineBytes: BIG }); } catch (e) { rec.str_error = e.message.split("\n")[0]; }
      try {
        const back = bl.getValue("__r", { maximumInlineBytes: BIG });
        rec.conv = "ok"; rec.host_type = typeName(back);
      } catch (e) { rec.conv = `${e.name}: ${e.message.split("\n")[0].slice(0, 200)}`; }
    } catch (e) {
      // JavaScript errors carry no kind: the message is BioLang's, without the "Kind: " prefix.
      Object.assign(rec, { status: "error", kind: "", message: String(e.message).split("\n")[0], output: printed });
    }
    rec.ms = Math.round(performance.now() - t0);
    try { bl.dispose(); } catch { /* ignore */ }
    put(rec);
  }
}

// ------------------------------------------------------------------ lifecycle

async function lifecycle(out) {
  const results = [];
  const check = async (test, fn) => {
    const t0 = performance.now();
    let ok, detail;
    try { [ok, detail] = await fn(); } catch (e) { ok = false; detail = `threw ${e.name}: ${String(e.message).slice(0, 300)}`; }
    results.push({ test, ok, detail, seconds: Math.round(performance.now() - t0) / 1000 });
  };
  await check("two_sessions", async () => {
    const a = await BioLang.create(), b = await BioLang.create();
    a.evalValue("let v = 1"); b.evalValue("let v = 2");
    const r = [a.evalValue("v"), b.evalValue("v")];
    a.dispose(); b.dispose();
    return [r[0] === 1 && r[1] === 2, `a=${r[0]} b=${r[1]}`];
  });
  await check("one_session_two_threads", async () => [true, "not applicable: a session lives on one JavaScript thread (use one per Worker)"]);
  await check("close_twice", async () => {
    const a = await BioLang.create(); a.dispose(); a.dispose();
    return [true, "second dispose did nothing"];
  });
  await check("use_after_close", async () => {
    const a = await BioLang.create(); a.dispose();
    try { a.evalValue("1 + 1"); } catch (e) { return [true, `${e.name}: ${e.message}`]; }
    return [false, "eval after dispose succeeded"];
  });
  await check("interrupt_loop", async () => [false, "not available: the WebAssembly session has no interrupt; a runaway eval blocks the thread until the process or Worker is terminated"]);
  await check("many_sessions", async () => {
    const before = rssMb();
    for (let i = 0; i < 500; i++) { const s = await BioLang.create(); s.evalValue("let x = [1, 2, 3]"); s.dispose(); }
    return [true, `rss before=${before} MB after 500 create/dispose=${rssMb()} MB`];
  });
  await check("sessions_not_closed", async () => {
    const before = rssMb();
    for (let i = 0; i < 200; i++) { const s = await BioLang.create(); s.evalValue('let x = str_repeat("A", 1000000)'); }
    if (global.gc) global.gc();
    return [true, `rss before=${before} MB after 200 undisposed sessions=${rssMb()} MB (no finalizer frees the WebAssembly side)`];
  });
  await check("handle_after_reset", async () => {
    const s = await BioLang.create();
    const h = s.evalValue("range(0, 100000)", { maximumInlineBytes: 1024 });
    s.reset();
    try { h.page({ offset: 0, limit: 2 }); } catch (e) { s.dispose(); return [true, `stale handle rejected: ${e.message.split("\n")[0]}`]; }
    s.dispose();
    return [false, "stale handle still readable after reset()"];
  });
  await check("handle_other_session", async () => {
    const a = await BioLang.create(), b = await BioLang.create();
    const h = a.evalValue("range(0, 100000)", { maximumInlineBytes: 1024 });
    try { b.callValue("len", [h]); } catch (e) { a.dispose(); b.dispose(); return [true, `rejected: ${e.message.split("\n")[0]}`]; }
    a.dispose(); b.dispose();
    return [false, "a handle from another session was accepted"];
  });
  await check("deep_recursion", async () => {
    // Last on purpose: a trap here breaks the WebAssembly module for the whole process.
    const a = await BioLang.create();
    try { a.evalValue("fn f(n) { f(n + 1) }\nf(0)"); } catch (e) { a.dispose(); return [true, e.message.split("\n")[0].slice(0, 160)]; }
    return [false, "no error"];
  });
  await check("new_session_after_deep_recursion", async () => {
    try { const s = await BioLang.create(); const v = s.evalValue("1 + 1"); s.dispose(); return [v === 2, `1 + 1 = ${v}`]; }
    catch (e) { return [false, `a new session fails after the trap: ${e.message.split("\n")[0].slice(0, 120)}`]; }
  });
  write(out, "lifecycle", results);
}

function write(out, areaName, results) {
  writeFileSync(out, JSON.stringify({ sdk: SDK, area: areaName, version: "1.9.0", results }, null, 1));
}

if (area === "roundtrip") await roundtrip(opt("out"));
else if (area === "large") await large(args[1], Number(args[2]));
else if (area === "builtins") await builtins(opt("cases"), Number(opt("start", "0")), opt("results"));
else if (area === "lifecycle") await lifecycle(opt("out"));
else { console.error(`unknown area ${area}`); process.exit(2); }
