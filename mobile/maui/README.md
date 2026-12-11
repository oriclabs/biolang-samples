# BioLang samples in a .NET MAUI app

The .NET samples of this repository (`dotnet/`) in a .NET MAUI app for
Android and Windows. "Run all" runs each bundled sample and compares its
output with `expected/<area>/<sample>.txt` (see [../README.md](../README.md));
tap a sample for its output and the expected output. "Check device" reports
the engine, the architecture, how long a 1,000,000-element list and a
100,000-row table take to go into a session and back, and whether a running
eval stops when interrupted, both by cancelling `EvalAsync`'s token and by
`Session.Interrupt()`.

- `Samples/<Area>/<Sample>.cs`: the desktop samples, ported by
  `../tools/port_samples.py` (`string Run()` returns what was printed);
  `Samples/Common.cs` is `dotnet/Common.cs` with a settable root,
  `Samples/Comparer.cs` the comparison of `tools/run_samples.py`.
- `Runner.cs`: copies the data from the app package to the cache folder,
  runs a sample on a worker thread and judges it; the device check.
- `MainPage.cs`: the screen. `AutoRun.cs`: the test path.

## The BioLang package

The app references the NuGet package `BioLang`, as an app of yours would; it
carries the engine library for each platform in
`runtimes/<rid>/native/` (`android-arm64`, `android-x64`, `win-x64`), and
.NET puts the one for the target into the app. Until a release carries the
Android libraries, pack one from a BioLang checkout with the libraries built
here:

```sh
mobile/tools/build-android-libs.sh ../biolang          # see ../README.md
(cd ../biolang && cargo build --release -p bl-ffi)     # biolang.dll for Windows
mobile/tools/pack-dotnet-sdk.sh ../biolang             # -> maui/local-packages/BioLang.1.9.0-local.nupkg
```

`NuGet.config` takes `BioLang` from `local-packages/` only. With a release
that has them: `dotnet build -p:BioLangVersion=<version>` (and drop the
package source mapping).

On Android the package is used as it is: .NET for Android puts
`runtimes/android-x64/native/libbiolang.so` and
`runtimes/android-arm64/native/libbiolang.so` into the APK's
`lib/x86_64/` and `lib/arm64-v8a/`, and the SDK's `LibraryImport("biolang")`
finds it there.

On Windows it is not, yet: a build for one runtime identifier (every WinUI
app is one; so is `dotnet run -r win-x64` or `dotnet publish -r win-x64` of
a console app) copies the native `biolang.dll` into the same folder as the
managed `BioLang.dll`. Windows file names ignore case, so the native library
replaces the assembly and the app stops with "Could not load file or
assembly 'BioLang'". The project works around it: for the Windows target it
references the package with `ExcludeAssets="native"`, copies the library to
`native\biolang.dll`, and `Platforms/Windows/App.xaml.cs` loads it from there
with `NativeLibrary.SetDllImportResolver`.

## Build and run

.NET 9 with the `maui-android` and `maui-windows` workloads (`global.json`
picks a 9.0 SDK: the installed workloads here build .NET 9 apps).

```sh
python mobile/tools/port_samples.py            # once: the samples' data and expected outputs
cd mobile/maui

# Android (an emulator or a phone attached)
dotnet build -t:Run -f net9.0-android

# Windows
dotnet build -f net9.0-windows10.0.19041.0
bin/Debug/net9.0-windows10.0.19041.0/win10-x64/BioLangMauiSamples.exe
```

## The test path

Started with the auto-run argument, the app checks the device, runs every
sample and writes a `RESULT` line for each, then `RESULT done`:

```sh
# Android: install, start with the extra, read the log. (An APK installed with
# adb install instead needs -p:EmbedAssembliesIntoApk=true in a Debug build.)
dotnet build -t:Install -f net9.0-android -p:RuntimeIdentifier=android-x64
adb shell am start -n dev.biolang.mauisamples/dev.biolang.mauisamples.MainActivity --ez autorun true
adb logcat -s BioLangSamples:I

# Windows: the app writes the lines to the file and closes
BioLangMauiSamples.exe --autorun --results results.txt
```

## Results

Engine from the branch engine-fixes, .NET SDK from sdk-fixes, packed as
above. All 25 samples pass and the device check is good in every run:

- Android emulator `biolang_sdk_test` (Android 14, API 34, x86_64): Debug and
  Release builds for android-x64, and a Release build for android-arm64
  installed with `adb install --abi arm64-v8a` (the emulator runs it by
  translation; the process reports Arm64 and android-arm64), so both packed
  libraries load. The Release builds are trimmed, and the SDK works trimmed.
- Windows 11 x64: Debug and Release, started as
  `BioLangMauiSamples.exe --autorun --results results.txt`.

The times are in [../README.md](../README.md#results). On Android a Debug
build is slow at sending large values: 9.9 s to set a 1,000,000-element list
(2.5 s in Release, 0.8 s on Windows); the SDK builds a JsonNode for each
element.
