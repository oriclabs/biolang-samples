# Helpers for .github/workflows/samples.yml. Each step sources this file
# (bash, on Linux, macOS and Windows' Git Bash) after the "Paths" step has
# put V, SRC_REF, MODE and the platform names in the environment.
#
#   V        the BioLang version under test, such as 1.9.0
#   SRC_REF  the oriclabs/biolang ref checked out in biolang-src/ (v<V>, or
#            the biolang_ref input)
#   MODE     auto: registry first, then the GitHub release, then a build
#            from biolang-src/; source: build everything from biolang-src/

set -euo pipefail

REPO=oriclabs/biolang

# A path the native programs on every platform understand (D:/a/_temp on
# Windows, rather than D:\a\_temp or /d/a/_temp).
native() {
    if command -v cygpath > /dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi
}

T=$(native "$RUNNER_TEMP")
SRC=$(native "$GITHUB_WORKSPACE/biolang-src")
export CARGO_TARGET_DIR="$SRC/target"
EXE=""
if [ "$RUNNER_OS" = Windows ]; then EXE=.exe; fi

# setenv NAME VALUE: for this step and every later one.
setenv() {
    export "$1=$2"
    echo "$1=$2" >> "$GITHUB_ENV"
}

# used WHAT HOW DETAIL: says in the log, the run's annotations and the job
# summary which way WHAT was installed.
used() {
    echo "::notice title=${1//,/%2C}::$2: $3"
    printf '| %s | %s | %s |\n' "$1" "$2" "$3" >> "$T/install-paths.md"
}

# failed WHAT DETAIL: the same for something that could not be installed.
# The step then fails, the job goes on (continue-on-error), the samples of
# WHAT do not run, and the final check fails the job for that.
failed() {
    echo "::error title=${1//,/%2C}::not installed: $2"
    printf '| %s | **not installed** | %s |\n' "$1" "$2" >> "$T/install-paths.md"
}

# A step sets WHAT to what it installs; if the step then fails, the job
# summary says so.
WHAT=""
trap 'rc=$?; if [ "$rc" -ne 0 ] && [ -n "$WHAT" ]; then failed "$WHAT" "the step failed (exit $rc), see its log"; fi' EXIT

# step TITLE: a heading in the log.
step() {
    echo
    echo "=== $* ==="
}

source_only() { [ "$MODE" = source ]; }

# from_release PATTERN DIR: downloads the files of release v$V that match
# PATTERN into DIR. Fails when there is no such release or file, and in
# source mode.
from_release() {
    source_only && return 1
    mkdir -p "$2"
    gh release download "v$V" -R "$REPO" -p "$1" -D "$2" --clobber
}

# cargo_release PACKAGE: a release build of one crate of biolang-src/.
cargo_release() {
    step "cargo build --release -p $1 (biolang-src at $SRC_REF)"
    cargo build --release --manifest-path "$SRC/Cargo.toml" -p "$1"
}

venv_python() {
    if [ -f "$1/Scripts/python.exe" ]; then native "$1/Scripts/python.exe"; else echo "$1/bin/python"; fi
}
