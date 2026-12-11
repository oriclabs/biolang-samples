"""Writes stress/builtins/cases.jsonl: one BioLang program per builtin, which
every SDK and `bl run` execute so their results can be compared.

    bl metadata > stress/builtins/metadata.json
    python stress/builtins/gen_cases.py

A builtin with an `example` in the metadata uses it (kind "example"). The
rest get a probe: a call whose arguments are chosen from the parameter
names (kind "probe"). Both run after a prelude that defines the variables
the examples name (`groups`, `trial`, `values`...). The program's last
expression is kept in `__r`, so a runner can read `str(__r)` and fetch
`__r` back into the host language.

Builtins that need the network, credentials, an external program or the
terminal are written with "skip" and the reason, and not run.
"""

import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent

PRELUDE = """set_seed(42)
let values = [12.1, 12.4, 13.0, 29.0, 14.2, 15.5, 11.8, 13.3]
let groups = [[1.0, 2.0, 3.0, 4.0], [2.0, 3.5, 4.5, 5.0], [5.0, 6.0, 7.5, 8.0]]
let a = [1.2, 2.3, 3.1, 4.8, 5.0, 6.1]
let b = [2.2, 3.9, 4.1, 5.8, 6.4, 7.9]
let x = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
let y = [2.1, 3.9, 6.2, 7.8, 10.1, 12.2]
let before = [5.1, 4.9, 5.6, 5.8, 6.0]
let after = [4.8, 4.6, 5.0, 5.9, 5.2]
let labels = ["red", "blue", "red", "green", "blue", "red"]
let clusters = [1, 1, 2, 2, 3, 3, 1, 2]
let series = [1.0, 3.0, 2.0, 4.0, 3.5, 5.0, 4.5, 6.0, 5.5, 7.0, 6.5, 8.0]
let weights = [1.0, 2.0, 1.0, 3.0, 1.0, 2.0, 1.0, 1.0]
let time = [5.0, 8.0, 12.0, 3.0, 9.0, 15.0]
let event = [1, 0, 1, 1, 0, 1]
let predictors = [[1.0, 0.5], [2.0, 1.5], [3.0, 1.0], [4.0, 2.5], [5.0, 2.0], [6.0, 3.5]]
let outcome = [0, 0, 1, 0, 1, 1]
let subject_ids = ["s1", "s1", "s2", "s2", "s3", "s3"]
let trial = table([
  {patient: "P1", subject: "S1", arm: "A", run: 1, visit: 1, score: 3.2, response: 1.1},
  {patient: "P2", subject: "S1", arm: "B", run: 1, visit: 2, score: 4.1, response: 2.3},
  {patient: "P3", subject: "S2", arm: "A", run: 2, visit: 1, score: 2.9, response: 0.7},
  {patient: "P4", subject: "S2", arm: "B", run: 2, visit: 2, score: 5.0, response: 2.9},
  {patient: "P5", subject: "S3", arm: "A", run: 1, visit: 1, score: 3.6, response: 1.4},
  {patient: "P6", subject: "S3", arm: "B", run: 2, visit: 2, score: 4.4, response: 2.0}
])
let counts = [[10.0, 0.0, 3.0], [2.0, 8.0, 1.0], [0.0, 1.0, 9.0], [4.0, 4.0, 4.0]]
let counts_matrix = matrix(counts)
let genes = ["TP53", "BRCA1", "EGFR"]
let gene_sets = {apoptosis: ["TP53", "BAX", "CASP3"], growth: ["EGFR", "KRAS", "MYC"]}
let background = ["TP53", "BAX", "CASP3", "EGFR", "KRAS", "MYC", "BRCA1", "GAPDH", "ACTB", "CDK2"]
let report = stats_explore(values)
"""

SEQ = 'dna"ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG"'
TABLE = 'table([{a: 1, b: 2.5, c: "x"}, {a: 2, b: 3.5, c: "y"}, {a: 3, b: 1.0, c: "x"}])'

# Parameter name -> BioLang expression for a probe argument.
ARGS = {
    "seq": SEQ, "seq1": 'dna"ATCGATCG"', "seq2": 'dna"ATGGATCC"', "sequence": SEQ,
    "sequences": f'[{SEQ}, dna"ATCGGGCC"]', "s1": '"kitten"', "s2": '"sitting"',
    "x": "x", "y": "y", "a": "a", "b": "b", "values": "values", "list": "values",
    "data": "values", "list1": "[1, 2, 3]", "list2": "[2, 3, 4]", "set1": "set([1, 2, 3])",
    "set2": "set([2, 3, 4])", "collection": "[3, 1, 2]", "groups": "groups",
    "n": "3", "k": "3", "size": "3", "width": "3", "p": "0.3", "prob": "0.3",
    "q": "0.3", "lambda": "2.0", "shape": "2.0", "value": "2.5", "val": "2.5",
    "table": TABLE, "df": TABLE, "df1": TABLE, "df2": TABLE, "left": TABLE, "right": TABLE,
    "records": '[{a: 1, b: "x"}, {a: 2, b: "y"}]', "col": '"a"', "key": '"a"',
    "name": '"a"', "field": '"a"', "id": '"a"', "matrix": "counts_matrix", "m": "counts_matrix",
    "fn": "|v| v", "str": '"Hello, World"', "text": '"Hello, World"', "pattern": '"o"',
    "path": '"probe_missing.txt"', "date_str": '"2024-03-15"', "date": '"2024-03-15"',
    "points": "x", "method": '"bh"', "outcome": "outcome", "predictors": "predictors",
    "counts": "counts", "weights": "weights", "labels": "labels", "clusters": "clusters",
    "chrom": '"chr1"', "start": "100", "end": "200", "kmer": '"ACG"', "map": "{a: 1, b: 2}",
    "item": "2", "times": "time", "events": "event", "code": '"I21.9"', "codes": '["I21.9", "E11.9"]',
    "query": '"TP53"', "input": '"ACGT"', "message": '"probe"', "header": '"h"', "src": '"probe_missing.txt"',
    "dst": '"probe_copy.txt"', "fmt": '"%Y-%m-%d"', "unit": '"days"', "op": '"+"', "c": "2", "d": "1",
    "report": "report", "radians": "1.0", "statistic": '"mean"', "strata": "[1, 1, 2, 2, 1, 2]",
    "exp": "2", "object": "values", "indices": "[0, 1]", "tree": '"((A:1,B:2):1,C:3);"',
    "edges": '[["a", "b"], ["b", "c"]]', "formula": '"score ~ visit"', "embedding": "predictors",
    "categories": "labels", "cases": "[10, 20]", "doses": "[1.0, 2.0, 4.0, 8.0]",
    "responses": "[0.1, 0.3, 0.6, 0.9]", "alignment": 'align(dna"ATCG", dna"ATGG")',
    "stream": "to_stream([1, 2, 3])", "sets": "gene_sets",
}
GENERIC = "values"

NETWORK = re.compile(
    r"^(ncbi_|ensembl_|uniprot_|kegg_|gnomad_|clinvar_|cosmic_|gtex_|geo_|pdb_(entry|search|entity|chains|sequence)|"
    r"reactome_|string_(network|enrichment)|go_(term|annotations|ancestors|children|descendants|parents)|"
    r"nfcore_|galaxy_|biocontainers_|cbio_|datasets_|ucsc_|pubmed_|ot_|biomart_|blast_remote|"
    r"fetch_sra|sra_|bio_fetch|ref_genome|download|upload|http_|ftp_|s3_|gcs_|sftp_|scp|rsync|aspera_|"
    r"api_endpoints|kegg|interop_status|ncbi|notify|email|slack|teams|telegram|discord|chat|chat_code|llm_models)")
EXTERNAL = re.compile(r"^(shell|container_|tool_|tool$|py$|r$|blast$|bgzip|index_file|plan_backend|doctor|galaxy_to_bl|nf_)")
INTERACTIVE = re.compile(r"^(sleep|exit|die|input|read_line|upgrade|bench|time_it|memory_usage|now|timestamp|timestamp_ms)$")


def skip_reason(item: dict) -> str | None:
    name, category = item["name"], item["category"]
    if category in ("api", "transfer", "llm") or NETWORK.match(name):
        return "network"
    if category == "container" or EXTERNAL.match(name):
        return "external tool"
    if INTERACTIVE.match(name):
        return "interactive, time-dependent or ends the process"
    return None


def body_for(item: dict) -> tuple[str, str]:
    example = item.get("example")
    if example:
        lines = [strip_comment(line) for line in example.splitlines()]
        return "example", "\n".join(line for line in lines if line.strip())
    args = []
    for raw in item.get("parameters") or []:
        if raw.endswith("?") or "=" in raw or raw.startswith("{") or raw.startswith("..."):
            continue
        name = raw.rstrip(".").split("|")[0]
        args.append(ARGS.get(name, GENERIC))
    minimum = (item.get("arity") or {}).get("minimum") or 0
    while len(args) < minimum:
        args.append(GENERIC)
    return "probe", f"{item['name']}({', '.join(args)})"


def strip_comment(line: str) -> str:
    """Drops a trailing `# ...` that is outside a string."""
    quoted = False
    for i, ch in enumerate(line):
        if ch == '"':
            quoted = not quoted
        elif ch == "#" and not quoted:
            return line[:i].rstrip()
    return line.rstrip()


def keep_last(body: str) -> str:
    """Rewrites the last statement so its value lands in __r."""
    lines = body.splitlines()
    last = lines[-1]
    m = re.match(r"^let\s+([A-Za-z_][A-Za-z0-9_]*)\s*=", last)
    if m:
        return body + f"\nlet __r = {m.group(1)}"
    return "\n".join(lines[:-1] + [f"let __r = ({last})"])


def main() -> None:
    meta = json.loads((HERE / "metadata.json").read_text(encoding="utf-8"))["builtins"]
    wasm = set(json.loads((HERE / "wasm-builtins.json")
                          .read_text(encoding="utf-8")))
    out = []
    for item in meta:
        kind, body = body_for(item)
        case = {"id": item["name"], "name": item["name"], "category": item["category"], "kind": kind,
                "wasm": item["name"] in wasm, "body": body}
        reason = skip_reason(item)
        if reason:
            case["skip"] = reason
        else:
            case["program"] = PRELUDE + keep_last(body) + "\n"
        out.append(case)
    with open(HERE / "cases.jsonl", "w", encoding="utf-8", newline="\n") as f:
        for case in out:
            f.write(json.dumps(case, ensure_ascii=False) + "\n")
    run = sum(1 for c in out if "program" in c)
    print(f"{len(out)} builtins, {run} to run, {len(out) - run} skipped; "
          f"{sum(1 for c in out if c['kind'] == 'example')} with examples")


if __name__ == "__main__":
    main()
