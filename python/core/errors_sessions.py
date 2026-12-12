# BioLang errors as Python exceptions, variables that stay inside one
# session, and functions loaded from a .bl file into a session and called
# with Python values. core/biolang_code shows how to send data to BioLang code
# and get it back.

import biolang as bl


def outcome(action):
    """Run a call and say whether it raised a BioLang error."""
    try:
        action()
        return "not caught"
    except bl.BioLangError:
        return "caught"


# 1. Errors: an undefined name, a wrong argument type, an index out of range.
#    Each raises bl.BioLangError (its .kind names the error).
print(f"error undefined name: {outcome(lambda: bl.eval('undefined_name + 1'))}")
print(f"error wrong type: {outcome(lambda: bl.gc_content(42))}")
print(f"error index out of range: {outcome(lambda: bl.eval('[1, 2, 3][10]'))}")

with bl.Session() as a, bl.Session() as b:
    # 2. Session a keeps threshold and a function that reads it.
    a["threshold"] = 30
    a.eval("fn above(xs) { xs |> filter(|x| x > threshold) }")
    print(f"session a above: {a.call('above', [10, 35, 50])}")
    a["threshold"] = 40
    print(f"session a above after change: {a.call('above', [10, 35, 50])}")

    # Session b has a namespace of its own.
    try:
        b.eval("threshold")
        seen = "yes"
    except bl.BioLangError:
        seen = "no"
    print(f"session b sees threshold: {seen}")

    # 3. The functions of data/gc_tools.bl, imported into session a and
    #    called with bl.DNA values made in Python.
    a.eval('import "data/gc_tools.bl"')
    for s in ["GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC"]:
        seq = bl.DNA(s)
        print(f"classify {s} {a.call('gc_percent', seq):.1f} {a.call('classify', seq)}")
