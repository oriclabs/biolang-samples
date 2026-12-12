# Running BioLang code from Python. The other samples call BioLang's builtins
# as Python functions and need none of this; code is for what those cannot do,
# or do more slowly (see "SDK methods or BioLang code?" in the README).
# Data always goes in as a variable or an argument, never pasted into the code
# with an f-string: it then arrives as it is, whatever quotes it holds, and
# text from a file or a user can never run as code.
# Errors and sessions have a sample of their own: core/errors_sessions.

import pandas as pd

import biolang as bl

session = bl.Session()

# 1. eval() runs code and returns the value of its last expression.
print("1. run BioLang code")
gc = session.eval('gc_content(dna"GGCCATTA")')
print(f"gc content of GGCCATTA {gc}")

# 2. session["name"] = value makes a BioLang variable from a Python value. A
#    dict becomes a Record, None becomes nil and a DataFrame a Table.
print("2. send data in")
genes = pd.DataFrame({
    "gene": ["TP53", "MYC", "EGFR", "KRAS", "BRCA1"],
    "tissue": ["tumor", "normal", "tumor", "normal", "tumor"],
    "count": [120, 45, 300, 80, 15],
    "length_kb": [2.5, 1.5, 4.0, 1.25, 7.1],
})
session["count"] = 42
session["ratio"] = 0.5
session["name"] = "O'Brien said \"hi\" {1 + 1}"
session["scores"] = [5.1, 4.8, 6.2]
session["gene"] = {"name": "TP53", "start": 7668402}
session["missing"] = None
session["genes"] = genes
print(f"count {session.eval('typeof(count)')}")
print(f"ratio {session.eval('typeof(ratio)')}")
print(f"name {session.eval('typeof(name)')}, {session.eval('len(name)')} characters")
print(f"scores {session.eval('typeof(scores)')}")
print(f"gene {session.eval('typeof(gene)')}")
print(f"missing {session.eval('typeof(missing)')}")
print(f"genes {session.eval('typeof(genes)')}")

# 3. Results come back as Python's own types: float, str, list, dict, None.
#    A Table is a bl.Table, and to_pandas() makes it a DataFrame.
print("3. get data out")
print(f"number {session.eval('mean(scores)'):.4f}")
print(f"text {session.eval('gene.name')}")
print(f"list {session.eval('sort(scores)')}")
longer = session.eval("{name: gene.name, end: gene.start + 19149}")
print(f"record {longer['name']} {longer['end']}")
print(f"missing {'true' if session.eval('missing') is None else 'false'}")
table = session.eval("genes").to_pandas()
print(f"table {len(table)} rows, first {table['gene'][0]} {table['count'][0]}")

# 4. A function defined once stays in the session; call() runs it by name
#    with Python values.
session.eval("""
fn reads_per_kb(count, length_kb) {
    if length_kb <= 0.0 { error("length_kb must be above 0") }
    count / length_kb
}
""")
print("4. define a BioLang function once")
print(f"reads_per_kb(120, 2.5) {session.call('reads_per_kb', 120, 2.5):.4f}")


# 5. An ordinary Python function around it: its callers see no BioLang code.
def reads_per_kb(count: int, length_kb: float) -> float:
    """Reads per kilobase of a gene."""
    return session.call("reads_per_kb", count, length_kb)


print("5. wrap it in a function")
for g in genes.itertuples():
    print(f"{g.gene} {reads_per_kb(g.count, g.length_kb):.4f}")

# 6. A Variant has no Python type. It stays in the engine; Python holds a
#    bl.Value, reads its fields, and passes it back to code or to a builtin.
#    Python frees it like any object, when nothing holds it any more. An
#    interval tree is a table, so it comes out as one and goes back in as one.
print("6. values that stay in the engine")
v = session.eval('variant("chr1", 150, "A", "G")')
session["v"] = v
snp = "true" if session.eval("is_snp(v)") else "false"
transition = "true" if session.call("is_transition", v) else "false"
print(f"variant {v.chrom} {v.pos} snp {snp} transition {transition}")
regions = pd.DataFrame({"chrom": ["chr1", "chr1"], "start": [100, 400], "end": [200, 900],
                        "name": ["GENE_A", "GENE_B"]})
tree = session.call("interval_tree", regions)
hits = session.call("query_overlaps", tree, v.chrom, v.pos - 1, v.pos)
print(f"interval tree {hits.to_pandas()['name'][0]}")
del v

# 7. An error in the code is a bl.BioLangError, with the kind and the message.
print("7. an error in the code")
try:
    reads_per_kb(120, 0.0)
except bl.BioLangError as e:
    print(f"caught: {'true' if 'length_kb must be above 0' in str(e) else 'false'}")

# 8. One job twice: reads per kb of the genes with count > 20, averaged for
#    each tissue. With methods, the steps that take a function are pandas, and
#    every step sends the table over again. The pipeline gets it once.
print("8. one job, two ways")


def by_methods(genes: pd.DataFrame) -> list[dict]:
    kept = genes[genes["count"] > 20]
    kept = kept.assign(per_kb=kept["count"] / kept["length_kb"])
    groups = bl.group_by(kept, "tissue")
    return [{"tissue": t, "genes": bl.nrow(groups[t]), "mean_per_kb": bl.mean(bl.col(groups[t], "per_kb"))}
            for t in sorted(groups)]


session.eval("""
fn per_kb_by_tissue(genes) {
    genes
        |> filter(|g| g.count > 20)
        |> mutate("per_kb", |g| g.count / g.length_kb)
        |> group_by("tissue")
        |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
        |> arrange("tissue")
}
""")


def by_pipeline(genes: pd.DataFrame) -> list[dict]:
    return session.call("per_kb_by_tissue", genes).to_dicts()


for way, job in (("methods", by_methods), ("pipeline", by_pipeline)):
    print(way)
    for r in job(genes):
        print(f"{r['tissue']} {r['genes']} {r['mean_per_kb']:.4f}")

session.close()
