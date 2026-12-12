#!/usr/bin/env bash
# Runs the Flutter app's integration test on a device, and takes a picture of
# the sample it leaves on the screen.
#
#   flutter-samples.sh <device> <ios|android> <copy to>
#
# Run in mobile/flutter. <copy to> is a folder: log.txt and screen.png.
set -uo pipefail
device=$1 system=$2 out=$3
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
: > "$out/log.txt"

# The test says when the result is on the screen, and keeps it there.
(
  while ! grep -q "RESULT shown" "$out/log.txt"; do sleep 1; done
  if [ "$system" = ios ]; then bash "$here/ios-picture.sh" "$device" "$out/screen.png"
  else bash "$here/android-picture.sh" "$out/screen.png"; fi || echo "::warning::no picture of the screen"
) &
watcher=$!
flutter test integration_test --dart-define=PICTURE=true --reporter expanded -d "$device" 2>&1 | tee "$out/log.txt"
code=${PIPESTATUS[0]}
kill "$watcher" 2> /dev/null
wait "$watcher" 2> /dev/null
exit "$code"
