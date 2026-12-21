#!/usr/bin/env bash
# Installs a sample app on a booted simulator, starts it with --autorun and
# waits for the results file it writes in its cache folder.
#
#   ios-autorun.sh <udid> <app> <bundle id> <file in the data container> <text that ends it> <copy to>
#
# <copy to> is a folder: log.txt, biolang-results.json (from the same folder as
# the file), screen.png, a picture of the sample the app left on the screen,
# and screen-<name>.png for each screen the app named in screen.txt, in that
# folder too (see screens.sh).
#
# The file is read rather than the simulator's log, which drops lines. If it
# does not come within 10 minutes, or the app stops, the app's log and crash
# report are shown.
set -euo pipefail
udid=$1 app=$2 id=$3 file=$4 last=$5 out=$6
process=$(basename "$app" .app)
here=$(dirname "$0")
mkdir -p "$out"

xcrun simctl install "$udid" "$app"
data=$(xcrun simctl get_app_container "$udid" "$id" data)
rm -f "$out/.ready"
bash "$here/screens.sh" ios "$udid" "file:$data/$(dirname "$file")/screen.txt" "$out" "file:$data/$(dirname "$file")" &
screens=$!
trap 'kill "$screens" 2> /dev/null || true' EXIT
# The status bar first (it took over a minute on a new iOS simulator): the app's first screen waits for no one.
for _ in $(seq 1 180); do [ -f "$out/.ready" ] && break; sleep 1; done
xcrun simctl launch "$udid" "$id" --autorun

gone=0
for _ in $(seq 1 120); do
  sleep 5
  if grep -q "$last" "$data/$file" 2> /dev/null; then
    cp "$data/$file" "$out/log.txt"
    cat "$out/log.txt"
    cp "$data/$(dirname "$file")/biolang-results.json" "$out/"
    kill "$screens" 2> /dev/null || true
    # A picture never decides whether the run passed.
    bash "$here/ios-picture.sh" "$udid" "$out/screen.png" || echo "::warning::no picture of the screen"
    exit 0
  fi
  # Into a variable first: with pipefail, a grep that stops reading early
  # would look like an app that is gone.
  running=$(xcrun simctl spawn "$udid" launchctl list || true)
  if [[ "$running" == *"$id"* ]]; then gone=0; else gone=$((gone + 1)); fi
  if [ "$gone" -ge 3 ]; then echo "The app is no longer running."; break; fi
done

echo "::error::$id did not finish its run"
if [ -f "$data/$file" ]; then
  echo "What it wrote:"
  cp "$data/$file" "$out/log.txt"
  cat "$out/log.txt"
fi
echo "Its log:"
xcrun simctl spawn "$udid" log show --last 15m --info --style compact --predicate "process == \"$process\"" 2> /dev/null | tail -150 || true
# shellcheck disable=SC2012 # the newest; these names have no spaces
for report in $(ls -t ~/Library/Logs/DiagnosticReports/"$process"* 2> /dev/null | head -1); do
  echo "Crash report $report:"
  head -c 8000 "$report"
done
exit 1
