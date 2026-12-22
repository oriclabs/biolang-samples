#!/usr/bin/env bash
# Takes a picture of an emulator's screen, with a status bar that is the same
# in every run (Android's demo mode).
#
#   android-picture.sh <file.png>     sets the bar, takes the picture, and leaves demo mode
#   android-picture.sh --bar          only sets the bar (screens.sh, once, before its pictures)
#   android-picture.sh --now <file>   only takes the picture, the bar as it is
set -euo pipefail
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" > /dev/null; }
bar() {
  adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS > /dev/null
  adb shell settings put global sysui_demo_allowed 1
  demo enter
  demo clock -e hhmm 0941
  demo battery -e level 100 -e plugged false
  demo network -e wifi show -e level 4 -e fully true
  demo network -e mobile hide
  demo notifications -e visible false
  # The bar is redrawn after the broadcast returns.
  sleep 2
}
picture() { mkdir -p "$(dirname "$1")"; adb exec-out screencap -p > "$1"; }
case "$1" in
  --bar) bar ;;
  --now) picture "$2" ;;
  *) bar; picture "$1"; demo exit ;;
esac
