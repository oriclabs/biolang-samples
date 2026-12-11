using System.Runtime.InteropServices;

namespace BioLangMauiSamples.WinUI;

public partial class App : MauiWinUIApplication
{
    public App()
    {
        // The engine library is in native\ (see BioLangMauiSamples.csproj:
        // next to BioLang.dll it would replace it).
        NativeLibrary.SetDllImportResolver(typeof(BioLang.Session).Assembly, (name, _, _) =>
            name == "biolang"
                ? NativeLibrary.Load(Path.Combine(AppContext.BaseDirectory, "native", "biolang.dll"))
                : IntPtr.Zero);
        InitializeComponent();
    }

    protected override MauiApp CreateMauiApp() => MauiProgram.CreateMauiApp();
}
