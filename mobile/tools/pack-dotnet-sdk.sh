#!/usr/bin/env bash
# Packs the .NET SDK (sdk/dotnet/BioLang of a BioLang checkout) with the
# engine libraries built here, into mobile/maui/local-packages, as
# BioLang 1.9.0-local: the package the MAUI app references. The libraries go
# where the release puts them in BioLang.nupkg:
#
#   runtimes/android-arm64/native/libbiolang.so   (mobile/native/android/arm64-v8a)
#   runtimes/android-x64/native/libbiolang.so     (mobile/native/android/x86_64)
#   runtimes/win-x64/native/biolang_native.dll    (the windows biolang.dll given, renamed:
#                                                  next to BioLang.dll it would replace it)
#
#   mobile/tools/pack-dotnet-sdk.sh <biolang checkout> [biolang.dll]
set -euo pipefail
src=${1:?usage: pack-dotnet-sdk.sh <biolang checkout> [biolang.dll]}
dll=${2:-${CARGO_TARGET_DIR:-$src/target}/release/biolang.dll}
here=$(cd "$(dirname "$0")/.." && pwd)
version=1.9.0-local
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/BioLang"
(cd "$src/sdk/dotnet/BioLang" && tar --exclude=bin --exclude=obj --exclude=runtimes -cf - .) | (cd "$work/BioLang" && tar -xf -)
for pair in arm64-v8a:android-arm64 x86_64:android-x64; do
  abi=${pair%%:*}; rid=${pair#*:}
  if [ -f "$here/native/android/$abi/libbiolang.so" ]; then
    mkdir -p "$work/BioLang/runtimes/$rid/native"
    cp "$here/native/android/$abi/libbiolang.so" "$work/BioLang/runtimes/$rid/native/"
  else
    echo "no $abi library (run tools/build-android-libs.sh); left out" >&2
  fi
done
if [ -f "$dll" ]; then
  mkdir -p "$work/BioLang/runtimes/win-x64/native"
  cp "$dll" "$work/BioLang/runtimes/win-x64/native/biolang_native.dll"
else
  echo "no $dll; the Windows library is left out" >&2
fi
mkdir -p "$here/maui/local-packages"
rm -f "$here/maui/local-packages/BioLang.$version.nupkg"
dotnet pack "$work/BioLang/BioLang.csproj" -c Release -p:Version=$version -o "$here/maui/local-packages" --nologo
# A package of the same version restored earlier would be used instead.
rm -rf "${NUGET_PACKAGES:-$HOME/.nuget/packages}/biolang/$version"
unzip -l "$here/maui/local-packages/BioLang.$version.nupkg" | grep runtimes/
