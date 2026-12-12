namespace BioLangMauiSamples;

/// <summary>
/// The test path: started with the auto-run argument, the app checks the
/// device, runs every sample, writes one "RESULT ..." line for each to
/// <see cref="ResultLog"/> and all the outputs to biolang-results.json, leaves
/// one sample's result on the screen, and ends with "RESULT done".
///
/// Android: adb shell am start -n dev.biolang.mauisamples/dev.biolang.mauisamples.MainActivity --ez autorun true
///          then adb logcat -s BioLangSamples
/// iOS:     xcrun simctl launch booted dev.biolang.mauisamples --autorun
///          then read Library/Caches/biolang-samples.txt in the app's data container
/// Windows: BioLangMauiSamples.exe --autorun [--results results.txt] (the app closes when done)
/// </summary>
public static class AutoRun
{
    public static bool Requested { get; set; }
    public static string? ResultsPath { get; set; }

    static AutoRun()
    {
        var args = Environment.GetCommandLineArgs();
        if (args.Contains("--autorun")) Requested = true;
        var i = Array.IndexOf(args, "--results");
        if (i >= 0 && i + 1 < args.Length) ResultsPath = args[i + 1];
    }
}
