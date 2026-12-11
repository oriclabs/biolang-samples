# Provenance and checkpoints, which only BioLang has: with_provenance wraps a
# value with a record of where it came from, provenance reads that record
# back, provenance_chain follows the parent links, and checkpoint /
# resume_checkpoint save a value under a name and fetch it again.
# A wrapped value is a plain dict {"__value", "__provenance"} in Python, so
# it can be passed back as another step's parent.
#
# Only deterministic things are printed: with_provenance stamps each record
# with the current time, so the sample checks the timestamp's form, not its
# value. checkpoint writes ~/.biolang/checkpoints/<name>.json.

import biolang as bl


def show(v):
    """Print a value the way BioLang does: [a, 1], true, nil."""
    if isinstance(v, bool):
        return str(v).lower()
    if v is None:
        return "nil"
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(show(x) for x in v) + "]"
    return str(v)


counts = [12, 7, 30, 5, 18]

# Three steps, each wrapping its result and pointing at the step before.
loaded = bl.with_provenance(counts, {"operation": "load", "source": "inline list"})
kept = bl.with_provenance([x for x in loaded["__value"] if x >= 10],
                          {"operation": "filter", "rule": "x >= 10", "parent": loaded})
total = bl.with_provenance(sum(kept["__value"]), {"operation": "sum", "parent": kept})

print(f"wrapped keys {show(sorted(total))}")
print(f"values load {show(loaded['__value'])} filter {show(kept['__value'])} sum {total['__value']}")

meta = bl.provenance(total)
meta_keys = [k for k in sorted(meta) if k != "parent"]
print(f"provenance keys {show(meta_keys)} operation {meta['operation']}")
rfc3339 = r"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$"
print(f"provenance timestamp is RFC 3339 {show(bl.regex_match(meta['timestamp'], rfc3339))}")
print(f"provenance filter rule {bl.provenance(kept)['rule']} source {bl.provenance(loaded)['source']}")

# The chain runs from the last step back to the first.
chain = bl.provenance_chain(total)
print(f"chain length {len(chain)} operations {show([p['operation'] for p in chain])}")
print(f"chain from filter {show([p['operation'] for p in bl.provenance_chain(kept)])}")

# A string as the metadata is taken as the operation's name.
scaled = bl.provenance(bl.with_provenance(2.5, "scale"))
print(f"string meta keys {show(sorted(scaled))} operation {scaled['operation']}")

# Values without provenance.
print(f"provenance of a plain list {show(bl.provenance(counts))} of a string {show(bl.provenance('text'))}")
print(f"chain of a plain list {show(bl.provenance_chain(counts))}")

# Checkpoints: checkpoint returns its value unchanged; resume_checkpoint gives
# back what was saved under the name (its printed text), and None for a name
# never saved.
summary = {"genes": ["TP53", "BRCA1"], "kept": len(kept["__value"]), "total": total["__value"]}
saved = bl.checkpoint("biolang_samples_core_provenance", summary)
print(f"checkpoint returns its value {show(saved == summary)}")
resumed = bl.resume_checkpoint("biolang_samples_core_provenance")
print(f"resume_checkpoint text {bl.str(resumed)}")
print(f"resume_checkpoint same text as saved {show(bl.str(resumed) == bl.str(summary))}")
print(f"resume_checkpoint never saved {show(bl.resume_checkpoint('biolang_samples_core_provenance_never_saved'))}")
