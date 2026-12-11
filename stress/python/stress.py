"""The stress harness's Python driver. stress/run_stress.py runs it; see
stress/README.md for what each area does and the report format.

    python stress.py roundtrip --out report.json
    python stress.py large <test> <size>            (prints one JSON line)
    python stress.py builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
    python stress.py lifecycle --out report.json
"""

import argparse
import contextlib
import io
import json
import math
import sys
import threading
import time

import biolang as bl

SDK = "python"


# ---------------------------------------------------------------- helpers

def describe(v, limit=160):
    """A short, exact-enough text for a value: its type and repr."""
    try:
        if isinstance(v, bl.Table):
            text = f"Table(columns={v.columns}, rows={len(v.rows)}, first={v.rows[:2]!r})"
        else:
            text = repr(v)
    except Exception as e:  # noqa: BLE001
        text = f"<repr failed: {e}>"
    if len(text) > limit:
        text = text[: limit - 3] + "..."
    return text


def same(a, b):
    """Equal and of the same type, treating NaN as equal to NaN and -0.0 as distinct from 0.0."""
    if type(a) is not type(b):
        return False
    if isinstance(a, float):
        if math.isnan(a) and math.isnan(b):
            return True
        return a == b and math.copysign(1, a) == math.copysign(1, b)
    if isinstance(a, (list, tuple)):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    if isinstance(a, dict):
        return a.keys() == b.keys() and all(same(a[k], b[k]) for k in a)
    if isinstance(a, bl.Table):
        return a.columns == b.columns and same(a.rows, b.rows)
    try:
        return bool(a == b)
    except Exception:  # noqa: BLE001
        return False


def rss_mb():
    try:
        import psutil
        return round(psutil.Process().memory_info().rss / 2**20, 1)
    except Exception:  # noqa: BLE001
        return None


# ---------------------------------------------------------------- round trips

def roundtrip_values():
    import numpy as np
    import pandas as pd

    big = "ACGT" * 250_000
    cases = [
        ("int_0", 0, "0"), ("int_neg1", -1, "-1"), ("int_2p31", 2**31, "2147483648"),
        ("int_2p53p1", 2**53 + 1, "9007199254740993"), ("int_max64", 2**63 - 1, "9223372036854775807"),
        ("int_min64", -(2**63), None), ("int_2p64", 2**64, None),
        ("float_0.1", 0.1, "0.1"), ("float_neg0", -0.0, "-0.0"), ("float_1e308", 1e308, "1e308"),
        ("float_5e-324", 5e-324, "5e-324"), ("float_nan", float("nan"), None),
        ("float_inf", float("inf"), None), ("float_neginf", float("-inf"), None),
        ("float_whole", 2.0, "2.0"),
        ("str_empty", "", '""'), ("str_unicode", "héllo wörld ñ", '"héllo wörld ñ"'),
        ("str_emoji", "DNA 🧬 test", '"DNA 🧬 test"'), ("str_combining", "é ä", None),
        ("str_nul", "a\x00b", None), ("str_long", "x" * 1_000_000, None),
        ("bool_true", True, "true"), ("bool_false", False, "false"), ("null", None, "nil"),
        ("list_empty", [], "[]"), ("list_nested", [[1, 2], [3, [4, 5]]], "[[1, 2], [3, [4, 5]]]"),
        ("list_mixed", [1, 2.5, "x", None, True], '[1, 2.5, "x", nil, true]'),
        ("map_nested", {"a": {"b": {"c": 1}}}, "{a: {b: {c: 1}}}"),
        ("map_unicode_keys", {"ключ": 1, "名前": 2}, None),
        ("map_nonident_keys", {"a b": 1, "1x": 2, "": 3, "a-b": 4}, None),
        ("map_empty", {}, "{}"),
        ("set", {1, 2, 3}, "set([1, 2, 3])"), ("tuple", (1, "a"), None),
        ("dna", bl.DNA("ATGC"), 'dna"ATGC"'), ("rna", bl.RNA("AUGC"), 'rna"AUGC"'),
        ("protein", bl.Protein("MKV"), 'protein"MKV"'), ("dna_lower", bl.DNA("atgc"), None),
        ("dna_invalid", bl.DNA("ATGX"), None), ("dna_1M", bl.DNA(big), None),
        ("table_mixed", bl.Table(["i", "f", "s", "b"], [[1, 1.5, "x", True], [2, 2.5, "y", False]]), None),
        ("table_nulls", bl.Table(["i", "f", "s", "b"], [[None, None, None, None], [1, 1.5, "x", True]]), None),
        ("table_0rows", bl.Table(["a", "b"], []), None),
        ("table_1col", bl.Table(["only"], [[1], [2]]), None),
        ("table_unicode_cols", bl.Table(["名前", "a b"], [[1, 2]]), None),
        # Python-specific
        ("np_int64", np.int64(7), None), ("np_float32", np.float32(0.1), None),
        ("np_bool", np.bool_(True), None), ("np_array_f64", np.array([1.0, 2.5]), None),
        ("np_array_i32", np.array([1, 2], dtype=np.int32), None),
        ("np_array_2d", np.array([[1.0, 2.0], [3.0, 4.0]]), None),
        ("np_nan_array", np.array([1.0, np.nan]), None),
        ("pd_int64", pd.DataFrame({"a": pd.array([1, 2], dtype="int64")}), None),
        ("pd_nan", pd.DataFrame({"f": [1.0, float("nan")]}), None),
        ("pd_NA_Int64", pd.DataFrame({"i": pd.array([1, None], dtype="Int64")}), None),
        ("pd_NA_string", pd.DataFrame({"s": pd.array(["a", None], dtype="string")}), None),
        ("pd_datetime", pd.DataFrame({"d": pd.to_datetime(["2024-01-02"])}), None),
        ("pd_category", pd.DataFrame({"c": pd.Categorical(["x", "y", "x"])}), None),
        ("pd_series", pd.Series([1, 2, 3]), None),
        ("bytes", b"abc", None), ("decimal", __import__("decimal").Decimal("1.10"), None),
        ("complex", 1 + 2j, None), ("datetime", __import__("datetime").date(2024, 1, 2), None),
    ]
    return cases


def run_roundtrip(out):
    s = bl.Session()
    s.eval("fn id(x) { x }")
    results = []
    for cid, value, literal in roundtrip_values():
        routes = [("set_get", lambda v: (s.set("v", v), s.get("v"))[1]),
                  ("call_id", lambda v: s.call("id", v))]
        for route, fn in routes:
            rec = {"id": cid, "route": route, "input": describe(value)}
            try:
                back = fn(value)
                rec.update(ok=True, back_type=type(back).__name__, back=describe(back))
                rec["verdict"] = "exact" if same(value, back) else "changed"
                if route == "set_get":
                    try:
                        rec["bl_type"] = s.eval("type(v)")
                        rec["bl_str"] = describe(s.eval("str(v)"), 120)
                    except bl.BioLangError as e:
                        rec["bl_type"] = f"error {e.kind}"
            except bl.BioLangError as e:
                rec.update(ok=False, verdict="error", error=f"{e.kind}: {str(e).splitlines()[0]}")
            except Exception as e:  # noqa: BLE001
                rec.update(ok=False, verdict="error", error=f"{type(e).__name__}: {e}")
            results.append(rec)
        if literal is not None:
            rec = {"id": cid, "route": "eval_literal", "input": literal}
            try:
                back = s.eval(literal)
                rec.update(ok=True, back_type=type(back).__name__, back=describe(back))
                rec["verdict"] = "exact" if same(value, back) else "changed"
            except bl.BioLangError as e:
                rec.update(ok=False, verdict="error", error=f"{e.kind}: {str(e).splitlines()[0]}")
            results.append(rec)
    s.close()
    write(out, "roundtrip", results)


# ---------------------------------------------------------------- large data

def host_table(n):
    import pandas as pd
    return pd.DataFrame({
        "id": range(n),
        "score": [i * 0.5 for i in range(n)],
        "name": [f"g{i}" for i in range(n)],
        "flag": [i % 2 == 0 for i in range(n)],
        "maybe": [None if i % 10 == 0 else i * 0.25 for i in range(n)],
    })


BL_TABLE = ('let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), '
            'name: range(0, N) |> map(|i| "g" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), '
            'maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})')


def run_large(test, n):
    s = bl.Session()
    rec = {"sdk": SDK, "test": test, "size": n, "ok": True}
    t0 = time.perf_counter()
    try:
        if test == "table_in":
            data = host_table(n)
            t0 = time.perf_counter()
            s.set("t", data)
            rec["seconds"] = time.perf_counter() - t0
            rec["check"] = s.eval("nrow(t)")
        elif test == "table_out":
            import pandas  # noqa: F401  (imported before the clock starts)
            s.eval(BL_TABLE.replace("N", str(n)))
            t0 = time.perf_counter()
            back = s.get("t")
            rec["seconds"] = time.perf_counter() - t0
            t1 = time.perf_counter()
            frame = back.to_pandas()
            rec["to_pandas_seconds"] = time.perf_counter() - t1
            rec["check"] = len(frame)
        elif test == "list_in":
            data = [i * 0.5 for i in range(n)]
            t0 = time.perf_counter()
            s.set("l", data)
            rec["seconds"] = time.perf_counter() - t0
            rec["check"] = s.eval("len(l)")
        elif test == "list_out":
            s.eval(f"let l = range(0, {n}) |> map(|i| i * 0.5)")
            t0 = time.perf_counter()
            back = s.get("l")
            rec["seconds"] = time.perf_counter() - t0
            rec["check"] = len(back)
        elif test == "dna_in":
            data = bl.DNA("ACGT" * (n // 4))
            t0 = time.perf_counter()
            s.set("d", data)
            rec["seconds"] = time.perf_counter() - t0
            rec["check"] = s.eval("len(d)")
        elif test == "dna_out":
            s.eval(f'let d = dna(str_repeat("ACGT", {n // 4}))')
            t0 = time.perf_counter()
            back = s.get("d")
            rec["seconds"] = time.perf_counter() - t0
            rec["check"] = len(back)
        elif test == "calls":
            t0 = time.perf_counter()
            for _ in range(n):
                s.call("abs", -1)
            rec["seconds"] = time.perf_counter() - t0
            rec["us_per_call"] = rec["seconds"] / n * 1e6
            rec["check"] = n
        elif test == "leak":
            data = host_table(n)
            rss = []
            t0 = time.perf_counter()
            for _ in range(50):
                s.set("t", data)
                s.get("t")
                rss.append(rss_mb())
            rec["seconds"] = time.perf_counter() - t0
            rec["rss_mb_by_iteration"] = rss
            rec["check"] = 50
        else:
            raise ValueError(test)
    except Exception as e:  # noqa: BLE001
        rec.update(ok=False, error=f"{type(e).__name__}: {str(e)[:300]}", seconds=time.perf_counter() - t0)
    rec["rss_mb"] = rss_mb()
    s.close()
    print(json.dumps(rec), flush=True)


# ---------------------------------------------------------------- builtins

def run_builtins(cases_path, start, results_path, timeout):
    cases = [json.loads(line) for line in open(cases_path, encoding="utf-8")]
    with open(results_path, "a", encoding="utf-8") as out:
        for case in cases[start:]:
            rec = {"id": case["id"]}
            if "program" not in case:
                rec.update(status="skip", reason=case["skip"])
                out.write(json.dumps(rec, ensure_ascii=False) + "\n")
                out.flush()
                continue
            out.write(json.dumps({"id": case["id"], "status": "started"}) + "\n")
            out.flush()
            s = bl.Session()
            timer = threading.Timer(timeout, s.interrupt)
            timer.start()
            printed = io.StringIO()
            t0 = time.perf_counter()
            try:
                with contextlib.redirect_stdout(printed):
                    s.eval(case["program"])
                rec.update(status="ok", output=printed.getvalue())
                try:
                    rec["str"] = s.eval("str(__r)")
                except bl.BioLangError as e:
                    rec["str_error"] = f"{e.kind}: {str(e).splitlines()[0]}"
                try:
                    back = s.get("__r")
                    rec["conv"] = "ok"
                    rec["host_type"] = type(back).__name__
                except Exception as e:  # noqa: BLE001
                    rec["conv"] = f"{type(e).__name__}: {str(e).splitlines()[0][:200]}"
            except bl.BioLangError as e:
                line = str(e).splitlines()[0]
                message = line[len(e.kind) + 2:] if line.startswith(e.kind + ": ") else line
                rec.update(status="timeout" if e.kind == "Interrupted" else "error", kind=e.kind,
                           message=message, output=printed.getvalue())
            except Exception as e:  # noqa: BLE001
                rec.update(status="host_error", kind=type(e).__name__, message=str(e)[:300])
            finally:
                timer.cancel()
            rec["ms"] = int((time.perf_counter() - t0) * 1000)
            s.close()
            out.write(json.dumps(rec, ensure_ascii=False) + "\n")
            out.flush()


# ---------------------------------------------------------------- lifecycle

def run_lifecycle(out):
    results = []

    def check(name, fn):
        t0 = time.perf_counter()
        try:
            ok, detail = fn()
        except Exception as e:  # noqa: BLE001
            ok, detail = False, f"raised {type(e).__name__}: {str(e)[:300]}"
        results.append({"test": name, "ok": ok, "detail": detail, "seconds": round(time.perf_counter() - t0, 3)})

    def two_sessions():
        a, b = bl.Session(), bl.Session()
        a.eval("let v = 1")
        b.eval("let v = 2")
        va, vb = a.eval("v"), b.eval("v")
        a.close(), b.close()
        return (va, vb) == (1, 2), f"a={va} b={vb}"

    def two_threads():
        s = bl.Session()
        errors, sums = [], {}

        def work(tag):
            try:
                s.eval(f"let n_{tag} = 0")
                for _ in range(300):
                    s.eval(f"n_{tag} = n_{tag} + 1")
                sums[tag] = s.eval(f"n_{tag}")
            except Exception as e:  # noqa: BLE001
                errors.append(repr(e))

        threads = [threading.Thread(target=work, args=(t,)) for t in ("a", "b")]
        [t.start() for t in threads]
        [t.join() for t in threads]
        s.close()
        return not errors and sums == {"a": 300, "b": 300}, f"sums={sums} errors={errors[:2]}"

    def close_twice():
        s = bl.Session()
        s.close()
        s.close()
        return True, "second close did nothing"

    def use_after_close():
        s = bl.Session()
        s.close()
        try:
            s.eval("1 + 1")
        except Exception as e:  # noqa: BLE001
            return True, f"{type(e).__name__}: {str(e)[:200]}"
        return False, "eval after close succeeded"

    def interrupt_loop():
        s = bl.Session()
        result = {}

        def run():
            try:
                s.eval("let i = 0\nwhile true { i = i + 1 }")
                result["r"] = "finished"
            except bl.BioLangError as e:
                result["r"] = e.kind
        th = threading.Thread(target=run)
        th.start()
        time.sleep(0.5)
        t0 = time.perf_counter()
        s.interrupt()
        th.join(10)
        latency = time.perf_counter() - t0
        alive = th.is_alive()
        after = None if alive else s.eval("1 + 1")
        if not alive:
            s.close()
        return (not alive and result.get("r") == "Interrupted" and after == 2,
                f"result={result.get('r')} stop_latency={latency:.3f}s usable_after={after}")

    def interrupt_builtin():
        s = bl.Session()
        result = {}

        def run():
            try:
                s.eval("len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))")
                result["r"] = "finished"
            except bl.BioLangError as e:
                result["r"] = e.kind
        th = threading.Thread(target=run)
        th.start()
        time.sleep(0.5)
        t0 = time.perf_counter()
        s.interrupt()
        th.join(60)
        latency = time.perf_counter() - t0
        if not th.is_alive():
            s.close()
        return result.get("r") == "Interrupted", f"result={result.get('r')} stop_latency={latency:.3f}s"

    def deep_recursion():
        s = bl.Session()
        try:
            s.eval("fn f(n) { f(n + 1) }\nf(0)")
        except bl.BioLangError as e:
            s.close()
            return True, f"{e.kind}: {str(e).splitlines()[0][:120]}"
        return False, "no error"

    def many_sessions():
        before = rss_mb()
        for _ in range(500):
            s = bl.Session()
            s.eval("let x = [1, 2, 3]")
            s.close()
        return True, f"rss before={before} MB after 500 open/close={rss_mb()} MB"

    def gc_without_close():
        import gc
        before = rss_mb()
        for _ in range(200):
            s = bl.Session()
            s.eval('let x = str_repeat("A", 1000000)')
            del s
        gc.collect()
        return True, f"rss before={before} MB after 200 unclosed sessions={rss_mb()} MB"

    for name, fn in [("two_sessions", two_sessions), ("one_session_two_threads", two_threads),
                     ("close_twice", close_twice), ("use_after_close", use_after_close),
                     ("interrupt_loop", interrupt_loop), ("interrupt_builtin", interrupt_builtin),
                     ("deep_recursion", deep_recursion), ("many_sessions", many_sessions),
                     ("sessions_not_closed", gc_without_close)]:
        check(name, fn)
    write(out, "lifecycle", results)


def write(out, area, results):
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"sdk": SDK, "area": area, "version": bl.__version__, "results": results}, f,
                  indent=1, ensure_ascii=False)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("area")
    ap.add_argument("rest", nargs="*")
    ap.add_argument("--out")
    ap.add_argument("--cases")
    ap.add_argument("--start", type=int, default=0)
    ap.add_argument("--results")
    ap.add_argument("--timeout", type=float, default=20)
    a = ap.parse_args()
    if a.area == "roundtrip":
        run_roundtrip(a.out)
    elif a.area == "large":
        run_large(a.rest[0], int(a.rest[1]))
    elif a.area == "builtins":
        run_builtins(a.cases, a.start, a.results, a.timeout)
    elif a.area == "lifecycle":
        run_lifecycle(a.out)
    else:
        sys.exit(f"unknown area {a.area}")


if __name__ == "__main__":
    main()
