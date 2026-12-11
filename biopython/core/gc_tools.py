"""Functions the errors_sessions sample loads into a namespace (the Python
counterpart of data/gc_tools.bl)."""

from Bio.SeqUtils import gc_fraction


def gc_percent(seq):
    return round(gc_fraction(seq) * 100.0, 1)


def classify(seq):
    gc = gc_percent(seq)
    if gc >= 60.0:
        return "GC-rich"
    if gc <= 40.0:
        return "AT-rich"
    return "balanced"
