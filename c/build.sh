#!/bin/sh
# Builds the C samples into c/build/, one program per sample.
#   ./c/build.sh /path/to/biolang-c-linux-x64      (or set BIOLANG_C_DIR)
# Then run one from the repository root: c/build/sequences_basics
set -e
cd "$(dirname "$0")"
dir="${1:-$BIOLANG_C_DIR}"
if [ -z "$dir" ]; then
    echo "usage: c/build.sh <unpacked biolang-c-<platform> folder> (or set BIOLANG_C_DIR)" >&2
    exit 1
fi
case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
        # Git Bash or MSYS2 on Windows: build with MinGW-w64.
        cmake -S . -B build -G "MinGW Makefiles" -DBIOLANG_C_DIR="$dir" -DCMAKE_BUILD_TYPE=Release ;;
    *)
        cmake -S . -B build -DBIOLANG_C_DIR="$dir" -DCMAKE_BUILD_TYPE=Release ;;
esac
cmake --build build --config Release
