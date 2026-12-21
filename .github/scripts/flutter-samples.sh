#!/usr/bin/env bash
# Runs the Flutter app's integration test on a device, and takes a picture of
# the sample it leaves on the screen.
#
#   flutter-samples.sh <device> <ios|android> <copy to>
#
# Run in mobile/flutter. <copy to> is a folder: log.txt, screen.png and
# screen-<name>.png for each screen the test names (see screens.sh).
set -uo pipefail
device=$1 system=$2 out=$3
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
: > "$out/log.txt"

# The test says when the result is on the screen, and keeps it there.
(
  while ! grep -q "RESULT shown" "$out/log.txt"; do sleep 1; done
  if [ "$system" = ios ]; then bash "$here/ios-picture.sh" "$device" "$out/screen.png"
  # The bar is left set: screens.sh may still take the result's picture.
  else bash "$here/android-picture.sh" --bar && bash "$here/android-picture.sh" --now "$out/screen.png"
  fi || echo "::warning::no picture of the screen"
) &
watcher=$!
# The test prints the folder it reads taken.txt from ("RESULT folder").
if [ "$system" = ios ]; then udid=$device reply="file:@log"
else udid=- reply="run-as:dev.biolang.biolang_mobile_samples:@log"; fi
rm -f "$out/.ready"
bash "$here/screens.sh" "$system" "$udid" "log:$out/log.txt" "$out" "$reply" &
screens=$!
for _ in $(seq 1 180); do [ -f "$out/.ready" ] && break; sleep 1; done
# On iOS, flutter's own steps go to the log too: runs from 18d9896 sometimes stopped
# after the build with nothing more heard, and this shows where if it happens again.
verbose=""; [ "$system" = ios ] && verbose=--verbose
flutter test integration_test $verbose --dart-define=PICTURE=true --reporter expanded -d "$device" 2>&1 | tee "$out/log.txt"
code=${PIPESTATUS[0]}
kill "$watcher" "$screens" 2> /dev/null
wait "$watcher" "$screens" 2> /dev/null
exit "$code"
