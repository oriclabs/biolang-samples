# BioLang samples in a React Native app

The JavaScript samples of this repository (`javascript/`) in a React Native
app for Android and iOS. "Run all" runs each bundled sample and compares its
output with `expected/<area>/<sample>.txt` (see [../README.md](../README.md));
tap a sample for its output, the expected output and, for a sample that draws,
the pictures it drew. "Check device" reports
the engine version, the ABI, how long a 1,000,000-element list and a
100,000-row table take to go into a session and back, and whether a running
eval stops when `interrupt()` is called.

- `src/samples/*.js`: the desktop samples, ported by
  `../tools/port_samples.py` (the function returns what was printed).
- `src/support.ts`: `javascript/lib` with a settable data folder.
- `src/compare.ts`: the comparison of `tools/run_samples.py`.
- `src/runner.ts`: writes the data to the cache folder, runs and judges a
  sample; the device check.
- `App.tsx`: the screen.

## The BioLang package

`@biolang/react-native` is a TurboModule, so the app needs React Native's New
Architecture (the default). It brings the engine library with it: Gradle and
`pod install` download the ones for the package's version from the BioLang
release and check their SHA-256.

Before that release, or to use libraries you built, install the package from
a file and name the libraries:

```sh
npm install --no-save path/to/biolang-react-native-1.9.0.tgz
# Android: a folder with <abi>/libbiolang.so (../native/android, see ../README.md)
cd android && ./gradlew assembleRelease -PbiolangJniLibs=/path/to/jniLibs
# iOS
cd ios && BIOLANG_IOS_XCFRAMEWORK=/path/to/BioLang.xcframework pod install
```

The surface is close to the npm package `biolang`, which the samples in
`javascript/` use, but not the same. `../tools/react_native_changes.py` holds
each difference:

- it has the native engine, so samples read and write files, and the steps
  the WebAssembly build has to leave out are back (workflows/enrichment is
  one whole sample of them);
- a JavaScript function cannot be passed to a builtin, so `map()`, `filter()`
  and the like are JavaScript's own;
- a record value has `.fields.x`, not `.field('x')`;
- there is no `cwd` option and no `registerModule()`: paths are whole, and
  `import` reads the module's file.

## Files

React Native has no file functions of its own. Rather than add a file-system
package for a few small files, the app does this:

- `port_samples.py` puts the inputs and expected outputs in
  `assets/samples.json`, which Metro bundles with the JavaScript;
- `MainActivity.kt` and `SceneDelegate.swift` pass the path of the app's cache
  folder to the app as a starting property;
- BioLang's own `mkdir` and `write_text` write the inputs to
  `<cache>/biolang_samples`, where the samples find them with `repo('data/...')`.

## Build and run

Node 22.11 or later, and the Android SDK, NDK and JDK 17, or Xcode and
CocoaPods. From the repository root:

```sh
python mobile/tools/port_samples.py            # once: the samples' data and expected outputs
cd mobile/react-native
npm install

# Android (an emulator or a phone attached)
npm run android -- --mode release

# iOS
bundle install && (cd ios && bundle exec pod install)
npm run ios -- --mode Release
```

The samples run on the JavaScript thread, so the screen stands still while
one runs.

## The test path

Started with the auto-run argument, the app checks the device, runs every
sample and logs a `RESULT` line for each, then one line for CI:
`BIOLANG_SAMPLES PASS 31/31`, or `BIOLANG_SAMPLES FAIL` and the names. The
outputs go to `biolang-results.json` and the lines to `results.txt`: on
Android in the app's external files folder, where `adb pull` can read them, on
iOS in `biolang_samples` in the cache folder. The result of one sample stays on
the screen.

```sh
# Android
adb shell am start -n dev.biolang.rnsamples/.MainActivity --ez autorun true
adb logcat -s ReactNativeJS:V

# iOS simulator
xcrun simctl launch booted dev.biolang.rnsamples --autorun
cat "$(xcrun simctl get_app_container booted dev.biolang.rnsamples data)/Library/Caches/biolang_samples/results.txt"
```

`../tools/check_results.py biolang-results.json --app react-native` compares
the outputs and fails unless all the samples pass.

## Results

2026-12-13: `BIOLANG_SAMPLES PASS 31/31` on the emulator `biolang_sdk_test`,
release build, in 2.1 s, see [../README.md](../README.md#results). core/streams
now makes one call for each batch and takes 0.7 s.

Before that, with the first 25 samples: 2026-12-12, on the emulator `biolang_sdk_test` (Android 14, API 34, x86_64,
2 GB), release build with Hermes, `@biolang/react-native` 1.9.0 and its engine
as built by BioLang's CI before the release: `BIOLANG_SAMPLES PASS 25/25` in
three runs, none of the samples only within rounding. All samples take 4.2 to
5.1 s, of which core/streams 3.0 to 4.0 s (it made 40,000 single calls from
JavaScript); the next slowest is formats/fastq with 80 ms. The time of each
sample is in [../README.md](../README.md#results).

The device check: a 1,000,000-element list goes into a session and back in
1.8 to 2.6 s, a 100,000-row table in 0.56 to 0.60 s, and an endless loop stops
0.3 to 3.2 ms after `interrupt()`, with the session still usable.

On an iPhone simulator all 31 pass too. Not run yet: an ARM phone, and a debug
build.
