using Foundation;
using UIKit;

namespace BioLangMauiSamples;

public static class Program
{
    static void Main(string[] args)
    {
        // xcrun simctl launch booted dev.biolang.mauisamples --autorun
        if (NSProcessInfo.ProcessInfo.Arguments.Contains("--autorun")) AutoRun.Requested = true;
        UIApplication.Main(args, null, typeof(AppDelegate));
    }
}
