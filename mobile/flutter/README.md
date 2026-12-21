# BioLang samples in a Flutter app

The Dart samples of this repository (`dart/`) in a Flutter app. "Run all"
runs each bundled sample on a background isolate and compares its output
with `expected/<area>/<sample>.txt` (see [../README.md](../README.md)); tap
a sample for its output, the expected output and, for a sample that draws, the
pictures it drew. "Check device" reports the
engine version, the ABI, how long a 1,000,000-element list and a
100,000-row table take to go into a session and back, and whether a running
`evalAsync` stops when `interrupt()` is called.

- `lib/samples/<area>_<sample>.dart`: the desktop samples, ported by
  `../tools/port_samples.py` (`String run()` returns what was printed);
  `lib/support.dart` is `dart/lib/samples.dart` with a settable data folder.
- `lib/compare.dart`: the comparison of `tools/run_samples.py`.
- `lib/runner.dart`: copies the data from the assets to the app's
  temporary folder, runs and judges a sample; the device check.
- `lib/main.dart`: the screen.
- `integration_test/samples_test.dart`: runs every sample and fails on a
  mismatch or an error (a known mismatch is allowed), then the device check,
  then the app's own "Run all" button. Each result is printed as a line
  starting with `RESULT`.
  The outputs of all samples are printed too, as JSON in `RESULT_JSON` lines,
  which `../tools/check_results.py <log> --app flutter` reads. With
  `--dart-define=PICTURE=true` the result of one sample then stays on the
  screen for 30 seconds, for a picture.

## The BioLang package

`pubspec.yaml` depends on the Dart package by path, as
`sdk/dart/flutter_example` does, with a BioLang checkout next to this
repository (`../biolang`); a `pubspec_overrides.yaml` can point it at
another. Its build hook bundles the engine library into the app. Here the
hook is given the library built by `../tools/build-android-libs.sh`
(`hooks: user_defines: biolang: prebuilt:` in `pubspec.yaml`), the x86_64
one for the emulator; for a phone, point it at
`../native/android/arm64-v8a/libbiolang.so`. Without `prebuilt`, the hook
runs cargo in the checkout itself for the device's ABI (it needs Rust with
the Android target; a release build takes a quarter of an hour).

`prebuilt` is one path for every ABI, so a build for several ABIs at once
(`flutter build apk` makes arm64-v8a, armeabi-v7a and x86_64) would bundle
the same library for all of them; build one ABI at a time
(`flutter build apk --target-platform android-arm64`) with the matching
library.

## Build and run

Flutter 3.47 or later, the Android SDK and NDK. The Android and iOS projects are
those Flutter 3.50 creates (Android Gradle plugin 9.3.1, Kotlin 2.4.20, Gradle
9.5). The app builds for Android with Flutter 3.47.0 and 3.50.3, and not with
3.41, whose Gradle plugin is older; `material_ui` needs 3.47 too.

```sh
python mobile/tools/port_samples.py           # once: the samples' data and expected outputs
mobile/tools/build-android-libs.sh ../biolang x86_64
cd mobile/flutter
flutter run -d emulator-5554
flutter test integration_test -d emulator-5554
# compiled (AOT) instead of debug:
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/samples_test.dart -d emulator-5554
```

### iOS

On a Mac, with Xcode. The engine goes into the app as a dynamic library,
which Flutter wraps in a framework. With the released package, remove the
`hooks:` section from `pubspec.yaml` and write a `pubspec_overrides.yaml`:

```yaml
dependency_overrides:
  biolang: 1.9.1
```

The package's build hook then downloads the library for the simulator or the
phone and checks its SHA-256. To use libraries you have (the `dylib` folder
of BioLang's `biolang-c-ios` archive), name them instead:

```yaml
hooks:
  user_defines:
    biolang:
      prebuilt: ../native/ios/libbiolang-{target}.dylib
```

Then `flutter test integration_test -d <simulator>`. The workflow in
[../README.md](../README.md#on-simulators-and-emulators-in-ci) runs it on an
iPhone simulator: on 2026-12-13 all 32 samples passed on an iPhone 17 Pro
(iOS 26.4).

## Results

2026-12-13: all 31 samples pass on the emulator `biolang_sdk_test` in a debug
build, see [../README.md](../README.md#results).

Before that, with the first 25 samples: on the emulator `biolang_sdk_test` (Android 14, API 34, x86_64, ABI
`android_x64`), engine from the branch engine-fixes, Dart SDK from sdk-fixes:
`flutter test integration_test` (debug) and `flutter drive --profile` both
pass all three tests: 25 of 25 samples pass, the device check is good, and the
app's own "Run all" gives "25 of 25 run: 25 pass". The times are in
[../README.md](../README.md#results): 1.9 s for all samples in profile mode,
2.5 s in debug; a 1,000,000-element list goes into a session and back in
1.8 s (profile), a 100,000-row table in 1.0 s, and an endless loop stops 18
to 28 ms after `interrupt()`.
