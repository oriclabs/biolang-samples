#!/usr/bin/env bash
# Takes a picture of each screen a sample app shows at the end of its
# auto-run: the app names the screen it has just drawn (samples, plots,
# result) and keeps it until it reads, in taken.txt, that its picture is
# taken; then it draws the next. A picture can take over ten seconds on the
# iOS simulator, so a fixed wait missed screens or caught the next one.
#
#   screens.sh ios <udid> <source> <copy to> <reply>
#   screens.sh android - <source> <copy to> <reply>
#
# <source> says where the name is:
#   file:<path>  a file on this machine holding the name (an iOS app's
#                screen.txt in its data container);
#   adb:<path>   such a file on the emulator;
#   log:<path>   a log on this machine; the name is the last "RESULT screen".
# <reply> says where taken.txt goes, the app's folder:
#   file:<dir>             a folder on this machine (an iOS app's data container);
#   adb:<dir>              a folder on the emulator the shell can write to;
#   run-as:<package>:<dir> a folder of a debuggable app on the emulator.
# A <dir> of @log is the last "RESULT folder <path>" in the log of log:<path>.
# Each picture is <copy to>/screen-<name>.png (shrink-pictures.sh makes them smaller). <copy to>/.ready is
# there once Android's status bar is set: start the app after it. Runs until it is stopped; a picture never decides
# whether the run passed.
set -uo pipefail
system=$1 udid=$2 source=$3 out=$4 reply=${5:-}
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
# minute the first time on Android, long enough to miss a screen. On iOS it is
# set before the first picture, once the app is up: set before Flutter's test
# had started the app, the test never started (no result in 15 minutes, twice).
ios_bar=""
if [ "$system" != ios ]; then
  bash "$here/android-picture.sh" --bar || true
fi

# Tells the app its picture is taken.
taken_by_app() {
  local where=${reply#*:} package=""
  case "$reply" in run-as:*) package=${where%%:*} where=${where#*:} ;; esac
  if [ "$where" = @log ]; then
    where=$(grep -o 'RESULT folder .*' "${source#log:}" 2> /dev/null | tail -1 | cut -d' ' -f3- | tr -d '\r')
  fi
  [ -n "$where" ] || return 1
  case "$reply" in
    file:*) printf '%s' "$1" > "$where/taken.txt" ;;
    adb:*) adb shell "printf '%s' '$1' > '$where/taken.txt'" ;;
    run-as:*) adb shell "run-as $package sh -c \"printf '%s' '$1' > '$where/taken.txt'\"" ;;
    *) return 1 ;;
  esac
}

: > "$out/.ready"
taken=""
while true; do
  name=$(current)
  if [ -n "$name" ] && [[ " $taken " != *" $name "* ]]; then
    taken="$taken $name"
    # The app has drawn it; let any scrolling settle.
    sleep 1
    # The app waits for the picture, so time is no worry here. Android's demo
    # bar is set again each time: starting Flutter's test leaves demo mode.
    # The pictures are made smaller after the run (shrink-pictures.sh).
    if [ "$system" = ios ] && [ -z "$ios_bar" ]; then
      xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
        --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 || true
      ios_bar=set
      sleep 1
    fi
    if [ "$system" = ios ]; then xcrun simctl io "$udid" screenshot "$out/screen-$name.png" > /dev/null
    else bash "$here/android-picture.sh" --bar && bash "$here/android-picture.sh" --now "$out/screen-$name.png"
    fi || echo "::warning::no picture of the $name screen"
    echo "picture of the $name screen"
    taken_by_app "$name" || echo "::warning::could not tell the app the $name picture is taken"
  fi
  sleep 1
done
