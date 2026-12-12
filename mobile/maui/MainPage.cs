// The BioLang samples on a phone (or Windows): "Run all" runs each bundled
// sample (the desktop .NET sample, ported to return its output) and compares
// the output with expected/<area>/<sample>.txt the way tools/run_samples.py
// does. Tap a sample for its output and the expected output. "Check device"
// reports the engine, the architecture, how long large values take to cross,
// and whether a running eval can be interrupted.
using System.Diagnostics;
using BioLangSamples;

namespace BioLangMauiSamples;

public sealed class MainPage : ContentPage
{
    SampleSet? _samples;
    readonly Dictionary<string, SampleResult> _results = [];
    readonly Dictionary<string, (Label Status, Label Detail)> _rows = [];
    readonly Button _runAll = new() { Text = "Run all", AutomationId = "runAll", IsEnabled = false };
    readonly Button _check = new() { Text = "Check device", AutomationId = "check" };
    readonly Label _summary = new() { AutomationId = "summary", VerticalOptions = LayoutOptions.Center };
    readonly VerticalStackLayout _checkLines = new() { Spacing = 2 };
    readonly VerticalStackLayout _list = new();
    bool _busy;
    static bool _autoRunStarted;

    public MainPage()
    {
        Title = "BioLang samples";
        _runAll.Clicked += async (_, _) => await RunAll();
        _check.Clicked += async (_, _) => await Check();
        var page = new VerticalStackLayout
        {
            Padding = new Thickness(16, 12),
            Spacing = 8,
            Children =
            {
                new Grid
                {
                    ColumnDefinitions = { new(GridLength.Star), new(GridLength.Auto) },
                    Children = { new Label { Text = "Device check", FontSize = 18, VerticalOptions = LayoutOptions.Center } },
                }.Also(g => g.Add(_check, 1)),
                _checkLines,
                new BoxView { HeightRequest = 1, Color = Colors.LightGray, Margin = new Thickness(0, 8) },
                new HorizontalStackLayout { Spacing = 12, Children = { _runAll, _summary } },
                _list,
            },
        };
        Content = new ScrollView { Content = page };
        Loaded += async (_, _) => await Load();
    }

    async Task Load()
    {
        if (_samples is not null) return;
        try
        {
            _samples = await SampleSet.LoadAsync();
        }
        catch (Exception e)
        {
            _summary.Text = "could not load the samples: " + e.Message;
            ResultLog.Write("RESULT load failed: " + e);
            return;
        }
        foreach (var info in _samples.Samples) _list.Add(Row(info));
        _summary.Text = $"{_samples.Samples.Count} samples";
        _runAll.IsEnabled = true;
        if (AutoRun.Requested && !_autoRunStarted)
        {
            _autoRunStarted = true;
            await AutoRunAll();
        }
    }

    View Row(SampleInfo info)
    {
        var status = new Label { Text = "not run", FontSize = 13, TextColor = Colors.Gray };
        var detail = new Label { Text = info.Title, FontSize = 12, TextColor = Colors.Gray, LineBreakMode = LineBreakMode.TailTruncation };
        _rows[info.Name] = (status, detail);
        var row = new VerticalStackLayout
        {
            Padding = new Thickness(0, 6),
            Children = { new Label { Text = info.Name, FontSize = 15 }, status, detail },
        };
        var tap = new TapGestureRecognizer();
        tap.Tapped += async (_, _) =>
        {
            if (_results.TryGetValue(info.Name, out var r)) await Navigation.PushAsync(new DetailPage(r));
            else if (!_busy) await RunOne(info);
        };
        row.GestureRecognizers.Add(tap);
        return row;
    }

    void Show(SampleResult r)
    {
        _results[r.Info.Name] = r;
        var (status, detail) = _rows[r.Info.Name];
        status.Text = $"{StatusText.Of(r.Status)} · {r.Ms:F0} ms";
        status.TextColor = r.Status switch
        {
            Status.Pass or Status.PassRounding => Colors.Green,
            Status.KnownMismatch => Colors.DarkOrange,
            Status.Mismatch or Status.Error => Colors.Red,
            _ => Colors.Gray,
        };
        detail.Text = r.Note ?? r.Info.Title;
    }

    async Task RunOne(SampleInfo info)
    {
        _busy = true;
        _rows[info.Name].Status.Text = "running...";
        Show(await _samples!.RunAsync(info));
        _busy = false;
    }

    async Task<TimeSpan> RunAll()
    {
        _busy = true;
        _runAll.IsEnabled = false;
        _results.Clear();
        var watch = Stopwatch.StartNew();
        foreach (var info in _samples!.Samples)
        {
            _rows[info.Name].Status.Text = "running...";
            var r = await _samples.RunAsync(info);
            Show(r);
            if (AutoRun.Requested)
                ResultLog.Write($"RESULT {info.Name,-30} {StatusText.Of(r.Status),-21} {r.Ms,9:F1} ms"
                    + (r.Status is Status.Mismatch or Status.Error ? " | " + r.Note?.Replace('\n', ' ')
                       : r.Status is Status.KnownMismatch ? " | " + r.Note?[(r.Note.IndexOf("First difference") is var at and >= 0 ? at : 0)..] : ""));
        }
        var total = watch.Elapsed;
        var counts = _results.Values.GroupBy(r => r.Status).OrderBy(g => g.Key)
            .Select(g => $"{g.Count()} {StatusText.Of(g.Key)}");
        _summary.Text = $"{_results.Count} of {_samples.Samples.Count} run in {total.TotalSeconds:F1} s: {string.Join(", ", counts)}";
        _runAll.IsEnabled = true;
        _busy = false;
        return total;
    }

    async Task<(List<(string Label, string Value)> Lines, bool Ok)> Check()
    {
        _check.IsEnabled = false;
        _check.Text = "Checking...";
        var (lines, ok) = await DeviceCheck.RunAsync();
        _checkLines.Clear();
        foreach (var (label, value) in lines)
        {
            _checkLines.Add(new Label { Text = $"{label}: {value}", FontSize = 13 });
            if (AutoRun.Requested) ResultLog.Write($"RESULT {label}: {value}");
        }
        if (AutoRun.Requested) ResultLog.Write($"RESULT device check {(ok ? "ok" : "FAILED")}");
        _check.Text = "Check device";
        _check.IsEnabled = true;
        return (lines, ok);
    }

    async Task AutoRunAll()
    {
        ResultLog.Write("RESULT start");
        try
        {
            var (lines, ok) = await Check();
            await RunAll();
            ResultLog.Write("RESULT summary: " + _summary.Text);
            var json = AutoRun.ResultsPath is { } log ? Path.ChangeExtension(log, ".json") : Path.Combine(ResultLog.Folder, "biolang-results.json");
            ResultLog.WriteJson(json, _results.Values, lines, ok);
            if (AutoRun.ResultsPath is null && _results.TryGetValue(SampleList.Picture, out var picture))
            {
                // One sample's result stays on the screen, for a picture of it.
                var page = new DetailPage(picture);
                // In the window there is now: Android may have replaced this page's.
                var window = Application.Current?.Windows.LastOrDefault();
                await (window?.Page?.Navigation ?? Navigation).PushAsync(page, false);
                await page.Drawn;
                ResultLog.Write("RESULT shown " + SampleList.Picture);
            }
        }
        catch (Exception e)
        {
            ResultLog.Write("RESULT failed: " + e.ToString().Replace('\n', ' '));
        }
        ResultLog.Write("RESULT done");
        if (AutoRun.ResultsPath is { } path)
        {
            lock (ResultLog.Lines) File.WriteAllLines(path, ResultLog.Lines);
            Application.Current?.Quit();
        }
    }
}

/// <summary>One sample's result: its status and time, then its output and the expected output.</summary>
public sealed class DetailPage : ContentPage
{
    static readonly Color Teal = Color.FromArgb("#1F6F6B");
    readonly TaskCompletionSource _drawn = new();

    /// <summary>Done when the output has its place on the screen and a frame has passed.</summary>
    public Task Drawn => _drawn.Task;

    public DetailPage(SampleResult r)
    {
        Title = r.Info.Name;
        var output = Mono(r.Output);
        var expected = Mono(r.Expected);
        output.SizeChanged += (_, _) =>
        {
            if (output.Height > 0) Dispatcher.DispatchDelayed(TimeSpan.FromMilliseconds(500), () => _drawn.TrySetResult());
        };
        var showOutput = new Button { Text = "Output" };
        var showExpected = new Button { Text = "Expected" };
        // The one that is shown is filled, the other only outlined.
        void Show(bool isOutput)
        {
            output.IsVisible = isOutput;
            expected.IsVisible = !isOutput;
            foreach (var (button, selected) in new[] { (showOutput, isOutput), (showExpected, !isOutput) })
            {
                button.BackgroundColor = selected ? Teal : Colors.White;
                button.TextColor = selected ? Colors.White : Teal;
                SemanticProperties.SetDescription(button, button.Text + (selected ? ", selected" : ""));
            }
        }
        showOutput.Clicked += (_, _) => Show(true);
        showExpected.Clicked += (_, _) => Show(false);
        Show(true);
        Content = new ScrollView
        {
            Content = new VerticalStackLayout
            {
                Padding = 12,
                Spacing = 8,
                Children =
                {
                    new Label { Text = $"{StatusText.Of(r.Status)} · {r.Ms:F1} ms", FontSize = 16 },
                    new Label { Text = r.Note ?? "", FontSize = 12, IsVisible = r.Note is not null },
                    new HorizontalStackLayout { Spacing = 8, Children = { showOutput, showExpected } },
                    output,
                    expected,
                },
            },
        };
    }

    static Label Mono(string text) => new()
    {
        Text = text,
        FontFamily = DeviceInfo.Platform == DevicePlatform.WinUI ? "Consolas"
            : DeviceInfo.Platform == DevicePlatform.iOS ? "Menlo" : "monospace",
        FontSize = 12,
    };
}

static class ViewExtensions
{
    public static T Also<T>(this T value, Action<T> action)
    {
        action(value);
        return value;
    }
}
