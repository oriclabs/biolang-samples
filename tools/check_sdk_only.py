"""Fails when a sample runs BioLang code that is not meant to.

The samples use the SDKs' own methods. Two show BioLang code on purpose:
core/biolang_code (how to use it from an SDK) and core/errors_sessions (its
errors, and names kept in sessions). Any other sample that needs it must be in
EXCEPTIONS with the reason: the methods cannot do it, or were measured to be
slower. The copies of the samples in the mobile apps are checked too.

    python tools/check_sdk_only.py
    python tools/check_sdk_only.py --test    # checks that the check works
"""

from __future__ import annotations

import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

TEACHING = {"core/biolang_code", "core/errors_sessions"}

# (where, sample): reason. `where` is a key of FOLDERS.
EXCEPTIONS: dict[tuple[str, str], str] = {
    # nls takes the curve to fit as a function. JavaScript passes its own; the
    # others have no function to pass, so they make one in BioLang.
    (where, "stats/nist_nonlinear"): "nls needs its model as a BioLang function"
    for where in ("python", "r", "dotnet", "go", "dart", "c")
}

# Where the samples are, what they end in, and the calls that run BioLang code.
JS = r"\.(?:evalValue|eval|run)\s*\("
FOLDERS = {
    "python": ("python", ".py", r"\bbl\.eval\s*\(|\b\w+\.eval\s*\("),
    "r": ("r", ".R", r"\bbl_eval\s*\(|\bbl_eval\b(?=\s*[,)])"),
    "javascript": ("javascript", ".mjs", JS),
    "dotnet": ("dotnet", ".cs", r"\.Eval(?:Async)?\s*\("),
    "go": ("go", ".go", r"\.Eval\w*\s*\("),
    "dart": ("dart/bin", ".dart", r"\.eval(?:Async)?\s*\("),
    "c": ("c", ".c", r"\b(?:bl_eval|(?:try_)?evalf?)\s*\("),
    "flutter": ("mobile/flutter/lib/samples", ".dart", r"\.eval(?:Async)?\s*\("),
    "maui": ("mobile/maui/Samples", ".cs", r"\.Eval(?:Async)?\s*\("),
    "react-native": ("mobile/react-native/src/samples", ".js", JS),
}
COMMENT = re.compile(r"\s*(?://|#|\*|/\*)")


def snake(name: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower()


def sample_name(where: str, path: Path, names: set[str]) -> str | None:
    """The sample a file belongs to, or None (shared code, build output)."""
    parts = path.parts
    if where == "go":
        name = "/".join(parts[:2]) if len(parts) == 3 else ""
    elif where in ("flutter", "react-native"):
        name = path.stem.replace("_", "/", 1)
    else:
        name = "/".join([*map(snake, parts[:-1]), snake(path.stem)])
    return name if name in names else None


def check(root: Path, exceptions: dict[tuple[str, str], str]) -> list[str]:
    names = {p.relative_to(root / "catalogue").with_suffix("").as_posix() for p in (root / "catalogue").rglob("*.json")}
    found, used, seen = [], set(), 0
    for where, (folder, suffix, pattern) in FOLDERS.items():
        call = re.compile(pattern)
        for path in sorted((root / folder).rglob(f"*{suffix}")):
            name = sample_name(where, path.relative_to(root / folder), names)
            if name is None:
                continue
            seen += 1
            if name in TEACHING:
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if COMMENT.match(line) or not call.search(line):
                    continue
                if (where, name) in exceptions:
                    used.add((where, name))
                else:
                    found.append(f"{path.relative_to(root).as_posix()}:{number}: runs BioLang code: {line.strip()[:100]}")
    for where, name in exceptions.keys() - used:
        found.append(f"EXCEPTIONS: {name} in {where} runs no BioLang code any more; take it out")
    if not seen:
        found.append("no samples found")
    return found


def test() -> list[str]:
    """Plants one sample of each language that runs BioLang code, and one that does not."""
    bad = {
        "python/core/utilities.py": 's.eval("1 + 1")', "r/core/utilities.R": 'x <- bl_eval("1 + 1")',
        "javascript/core/utilities.mjs": 'bl.evalValue("1 + 1");', "dotnet/Core/Utilities.cs": 'bl.Eval("1 + 1");',
        "go/core/utilities/main.go": 's.Eval("1 + 1")', "dart/bin/core/utilities.dart": "bl.eval('1 + 1');",
        "c/core/utilities.c": 'json_free(eval(bl, "1 + 1"));',
        "mobile/flutter/lib/samples/core_utilities.dart": "bl.eval('1 + 1');",
        "mobile/maui/Samples/Core/Utilities.cs": 'bl.Eval("1 + 1");',
        "mobile/react-native/src/samples/core_utilities.js": 'bl.evalValue("1 + 1");',
    }
    fine = {"python/core/errors_sessions.py": 's.eval("1 + 1")', "python/core/streams.py": '# bl.eval("1")\nbl.mean([1])'}
    problems = []
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        for name in ("utilities", "errors_sessions", "streams"):
            (root / "catalogue/core").mkdir(parents=True, exist_ok=True)
            (root / f"catalogue/core/{name}.json").write_text("{}")
        for file, text in {**bad, **fine}.items():
            (root / file).parent.mkdir(parents=True, exist_ok=True)
            (root / file).write_text(text)
        found = check(root, {})
        for file in bad:
            if not any(line.startswith(f"{file}:1:") for line in found):
                problems.append(f"did not catch {file}")
        for file in fine:
            if any(line.startswith(file) for line in found):
                problems.append(f"complained about {file}")
        if any("python/core/utilities.py" in line for line in check(root, {("python", "core/utilities"): "a reason"})):
            problems.append("did not honour an exception")
        if not any("take it out" in line for line in check(root, {("python", "core/streams"): "a reason"})):
            problems.append("did not notice an exception that is not needed")
    return problems


def main() -> int:
    testing = "--test" in sys.argv[1:]
    found = test() if testing else check(ROOT, EXCEPTIONS)
    for line in found:
        print(line)
    if not found:
        print("the check catches what it should" if testing else
              "no sample runs BioLang code outside core/biolang_code and core/errors_sessions"
              + (f", apart from {len(EXCEPTIONS)} listed exceptions" if EXCEPTIONS else ""))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
