#!/usr/bin/env bash
# Takes a picture of a booted simulator's screen, with a status bar that is the
# same in every run.
#
#   ios-picture.sh <udid> <file.png>
set -euo pipefail
udid=$1 out=$2
xcrun simctl status_bar "$udid" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
# The bar is redrawn after the command returns.
sleep 2
mkdir -p "$(dirname "$out")"
xcrun simctl io "$udid" screenshot "$out"
