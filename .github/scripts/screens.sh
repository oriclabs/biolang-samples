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
# Each picture is <copy to>/screen-<name>.png, 600 pixels wide. Runs until it is stopped; a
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

taken=""
while true; do
  name=$(current)
  if [ -n "$name" ] && [[ " $taken " != *" $name "* ]]; then
    taken="$taken $name"
    # The app has drawn it; let any scrolling settle.
    sleep 1
    if [ "$system" = ios ]; then bash "$here/ios-picture.sh" "$udid" "$out/screen-$name.png"
    else bash "$here/android-picture.sh" "$out/screen-$name.png"; fi || echo "::warning::no picture of the $name screen"
    # 600 pixels wide is enough for a web page (Learn shows them at about 270);
    # left as taken when neither tool is there.
    if [ -f "$out/screen-$name.png" ]; then
      if command -v sips >/dev/null; then sips --resampleWidth 600 "$out/screen-$name.png" >/dev/null
      elif command -v convert >/dev/null; then convert "$out/screen-$name.png" -resize 600x "$out/screen-$name.png"; fi
    fi
  fi
  sleep 1
done
