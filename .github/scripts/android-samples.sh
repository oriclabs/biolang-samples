#!/usr/bin/env bash
# Runs every sample of one of the mobile apps on the running emulator, and
# checks the results.
#
#   android-samples.sh <flutter|maui|react-native> <copy to>
#
# The app is $RUNNER_TEMP/app.apk; Flutter's is built by its own test. <copy to>
# is a folder: the app's log, its outputs, results.json and screen.png.
set -uo pipefail
app=$1 out=$2
code=0 results="$out/biolang-results.json"
# No "Pixel Launcher isn't responding" over the app on a slow emulator.
adb shell settings put global hide_error_dialogs 1
case "$app" in
  flutter)
    title="Flutter" results="$out/log.txt"
    (cd mobile/flutter && timeout 2400 bash ../../.github/scripts/flutter-samples.sh "$(adb get-serialno)" android "$out") || code=$? ;;
  maui)
    title=".NET MAUI"
    bash .github/scripts/android-autorun.sh "$RUNNER_TEMP/app.apk" dev.biolang.mauisamples dev.biolang.mauisamples.MainActivity \
      BioLangSamples "RESULT done" "$out" || code=$? ;;
  react-native)
    title="React Native"
    # "RESULT saved" is logged when the results file is there.
    bash .github/scripts/android-autorun.sh "$RUNNER_TEMP/app.apk" dev.biolang.rnsamples .MainActivity \
      ReactNativeJS "RESULT saved" "$out" || code=$? ;;
esac
python3 mobile/tools/check_results.py "$results" --app "$app" --log "$out/log.txt" \
  --title "$title on the Android emulator" --sdk-version "${VERSION:-}" --run-url "${RUN_URL:-}" --simulator \
  --system "Android $(adb shell getprop ro.build.version.release | tr -d '\r') (API $(adb shell getprop ro.build.version.sdk | tr -d '\r'))" \
  --device "$(adb shell getprop ro.product.model | tr -d '\r')" --out "$out/results.json" || [ "$code" != 0 ] || code=1
exit "$code"
