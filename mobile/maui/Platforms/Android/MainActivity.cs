using Android.App;
using Android.Content.PM;
using Android.OS;

namespace BioLangMauiSamples;

[Activity(Name = "dev.biolang.mauisamples.MainActivity", Theme = "@style/Maui.SplashTheme", MainLauncher = true, LaunchMode = LaunchMode.SingleTop, ConfigurationChanges = ConfigChanges.ScreenSize | ConfigChanges.Orientation | ConfigChanges.UiMode | ConfigChanges.ScreenLayout | ConfigChanges.SmallestScreenSize | ConfigChanges.Density)]
public class MainActivity : MauiAppCompatActivity
{
    protected override void OnCreate(Bundle? savedInstanceState)
    {
        // adb shell am start ... --ez autorun true
        if (Intent?.GetBooleanExtra("autorun", false) == true) AutoRun.Requested = true;
        base.OnCreate(savedInstanceState);
    }
}
