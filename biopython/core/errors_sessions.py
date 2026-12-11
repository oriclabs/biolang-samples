"""Errors caught as exceptions, names that stay inside one namespace, and
functions loaded from another file into a namespace.
Each "session" is a dict used as the globals of exec(): names defined in one
are not seen by the other."""

from pathlib import Path

from Bio.Seq import Seq
from Bio.SeqUtils import gc_fraction


def outcome(action, error):
    try:
        action()
        return "not caught"
    except error:
        return "caught"


# 1. Errors: an undefined name, a wrong argument type, an index out of range.
print(f"error undefined name: {outcome(lambda: undefined_name + 1, NameError)}")  # noqa: F821
print(f"error wrong type: {outcome(lambda: gc_fraction(Seq(42)), TypeError)}")
print(f"error index out of range: {outcome(lambda: [1, 2, 3][10], IndexError)}")

# 2. Session a keeps threshold and a function that reads it.
a, b = {}, {}
exec("threshold = 30", a)
exec("def above(xs):\n    return [x for x in xs if x > threshold]", a)
print(f"session a above: {a['above']([10, 35, 50])}")
exec("threshold = 40", a)
print(f"session a above after change: {a['above']([10, 35, 50])}")

# Session b has a namespace of its own.
print(f"session b sees threshold: {'yes' if 'threshold' in b else 'no'}")

# 3. A file run in session a; its functions are then called from here.
exec(Path("biopython/core/gc_tools.py").read_text(encoding="utf-8"), a)
for s in ["GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC"]:
    seq = Seq(s)
    print(f"classify {s} {a['gc_percent'](seq):.1f} {a['classify'](seq)}")
