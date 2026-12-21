#!/usr/bin/env bash
# Installs a sample app on the running emulator, starts it with the auto-run
# extra, waits for the line that ends its run in the log, then copies the
# results file it wrote and takes a picture of the sample it left on the screen.
#
#   android-autorun.sh <apk> <package> <activity> <log tag> <text that ends it> <copy to>
#
# <copy to> is a folder: log.txt, biolang-results.json, screen.png and
# screen-<name>.png for each screen the app named (see screens.sh).
set -euo pipefail
apk=$1 package=$2 activity=$3 tag=$4 last=$5 out=$6
here=$(dirname "$0")
mkdir -p "$out"

adb install -r "$apk"
adb logcat -c
rm -f "$out/.ready"
bash "$here/screens.sh" android - "adb:/sdcard/Android/data/$package/files/screen.txt" "$out" \
  "adb:/sdcard/Android/data/$package/files" &
screens=$!
trap 'kill "$screens" 2> /dev/null || true' EXIT
# The status bar first (it took over a minute on a new iOS simulator): the app's first screen waits for no one.
for _ in $(seq 1 180); do [ -f "$out/.ready" ] && break; sleep 1; done
adb shell am start -n "$package/$activity" --ez autorun true
found=0
for _ in $(seq 1 120); do
  sleep 5
  adb logcat -d -s "$tag:V" > "$out/log.txt"
  if grep -q "$last" "$out/log.txt"; then found=1; break; fi
  if ! adb shell pidof "$package" > /dev/null; then echo "The app is no longer running."; break; fi
done
kill "$screens" 2> /dev/null || true
cat "$out/log.txt"
adb pull "/sdcard/Android/data/$package/files/biolang-results.json" "$out/biolang-results.json" || true
if [ "$found" = 0 ]; then
  echo "::error::$package did not finish its run"
  adb logcat -d -t 300
  exit 1
fi
# A picture never decides whether the run passed.
bash "$here/android-picture.sh" "$out/screen.png" || echo "::warning::no picture of the screen"
