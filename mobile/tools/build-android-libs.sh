#!/usr/bin/env bash
# Builds the BioLang C library (crates/bl-ffi) for Android with the NDK, the
# way the BioLang release workflow does, and puts the stripped libraries in
# mobile/native/android/<abi>/libbiolang.so, where both apps find them.
#
#   mobile/tools/build-android-libs.sh <biolang checkout> [abi ...]
#
# ABIs: arm64-v8a (phones), x86_64 (the emulator); both by default.
# Needs Rust with the Android targets (rustup target add
# aarch64-linux-android x86_64-linux-android) and an NDK (ANDROID_NDK_HOME,
# or the newest one in the Android SDK). Honours CARGO_TARGET_DIR and
# CARGO_BUILD_JOBS.
set -euo pipefail

src=${1:?usage: build-android-libs.sh <biolang checkout> [abi ...]}
shift
abis=("$@")
[ ${#abis[@]} -eq 0 ] && abis=(x86_64 arm64-v8a)

here=$(cd "$(dirname "$0")/.." && pwd)
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-${LOCALAPPDATA:-$HOME}/Android/Sdk}}
ndk=${ANDROID_NDK_HOME:-$(ls -d "$sdk"/ndk/* | sort -V | tail -1)}
host=$(ls "$ndk/toolchains/llvm/prebuilt" | head -1)
bin="$ndk/toolchains/llvm/prebuilt/$host/bin"
ext=""; exe=""
case "$host" in windows*) ext=".cmd"; exe=".exe" ;; esac
api=24   # Android 7.0, Flutter's default minimum
target_dir=${CARGO_TARGET_DIR:-$src/target}

for abi in "${abis[@]}"; do
  case "$abi" in
    arm64-v8a) target=aarch64-linux-android ;;
    x86_64) target=x86_64-linux-android ;;
    *) echo "unknown ABI $abi" >&2; exit 1 ;;
  esac
  env_target=${target//-/_}
  upper=$(echo "$env_target" | tr a-z A-Z)
  echo "== $abi ($target) with $(basename "$ndk")"
  # The C++ runtime (for Annoy) linked in statically, with libc++abi.
  (cd "$src" && env "CARGO_TARGET_${upper}_LINKER=$bin/${target}${api}-clang$ext" \
      "CC_${env_target}=$bin/${target}${api}-clang$ext" \
      "CXX_${env_target}=$bin/${target}${api}-clang++$ext" \
      "AR_${env_target}=$bin/llvm-ar$exe" \
      "CXXSTDLIB_${env_target}=c++_static" \
      "CARGO_TARGET_${upper}_RUSTFLAGS=-Clink-arg=-lc++abi" \
      cargo build --release -p bl-ffi --target "$target")
  mkdir -p "$here/native/android/$abi"
  "$bin/llvm-strip$exe" -o "$here/native/android/$abi/libbiolang.so" \
      "$target_dir/$target/release/libbiolang.so"
  echo "   needs: $("$bin/llvm-readelf$exe" -d "$here/native/android/$abi/libbiolang.so" | grep NEEDED | sed 's/.*\[\(.*\)\]/\1/' | tr '\n' ' ')"
  if "$bin/llvm-nm$exe" -D --undefined-only "$here/native/android/$abi/libbiolang.so" | grep -E '_Z|__cxa' | grep -v '@LIBC'; then
    echo "missing C++ symbols in $abi" >&2; exit 1
  fi
  ls -la "$here/native/android/$abi/libbiolang.so"
done
