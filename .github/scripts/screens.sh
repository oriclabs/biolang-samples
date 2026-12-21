#!/usr/bin/env bash
# Takes a picture of each screen a sample app shows at the end of its
# auto-run: the app names the screen it has just drawn (samples, plots,
# result), holds it for some seconds, then draws the next.
#
#   screens.sh ios <udid> <source> <copy to>
#   screens.sh android - <source> <copy to>
#
# <source> says where the name is:
#   file:<path>  a file on this machine holding the name (an iOS app's
#                screen.txt in its data container);
#   adb:<path>   such a file on the emulator;
#   log:<path>   a log on this machine; the name is the last "RESULT screen".
# Each picture is <copy to>/screen-<name>.png (shrink-pictures.sh makes them smaller). Runs until it is stopped; a
# picture never decides whether the run passed.
set -uo pipefail
system=$1 udid=$2 source=$3 out=$4
here=$(dirname "$0")
mkdir -p "$out"

current() {
  case "$source" in
    file:*) cat "${source#file:}" 2> /dev/null ;;
    adb:*) adb shell cat "${source#adb:}" 2> /dev/null | tr -d '\r' ;;
    log:*) grep -o 'RESULT screen [a-z]*' "${source#log:}" 2> /dev/null | tail -1 | cut -d' ' -f3 ;;
  esac
}

# The status bar every picture shows, set once: as ios-picture.sh sets it, and
# Android's demo mode. Setting it before each picture took up to half a
# minute the first time on Android, long enough to miss a screen.
if [ "$system" = ios ]; then
  xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 || true
else
  bash "$here/android-picture.sh" --bar || true
fi

taken=""
while true; do
  name=$(current)
  if [ -n "$name" ] && [[ " $taken " != *" $name "* ]]; then
    taken="$taken $name"
    # The app has drawn it; let any scrolling settle.
    sleep 1
    # Quick, so that no screen is missed: the status bar is set once, and the
    # pictures are made smaller after the run (shrink-pictures.sh).
    if [ "$system" = ios ]; then xcrun simctl io "$udid" screenshot "$out/screen-$name.png" > /dev/null
    else bash "$here/android-picture.sh" --now "$out/screen-$name.png"; fi || echo "::warning::no picture of the $name screen"
    echo "picture of the $name screen"
  fi
  sleep 1
done
