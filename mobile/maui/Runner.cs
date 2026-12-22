// Runs the bundled samples and the device checks; the page and the auto-run
// both use this.
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.Json.Nodes;
using BioLang;
using BioLangSamples;

namespace BioLangMauiSamples;

public enum Status { NotRun, Pass, PassRounding, KnownMismatch, Mismatch, Error, NotApplicable }

/// <summary>One bundled sample, from samples/manifest.json.</summary>
/// <param name="KnownFailure">The catalogue's note when BioLang is known not to reproduce the
/// expected output (the same on every platform), else null.</param>
public sealed record SampleInfo(string Name, string Title, string? KnownFailure, string? NotApplicable);

public sealed record SampleResult(SampleInfo Info, Status Status, string Output, string Expected, double Ms, string? Note);

public static class StatusText
{
    public static string Of(Status s) => s switch
    {
        Status.NotRun => "not run",
        Status.Pass => "pass",
        Status.PassRounding => "pass within rounding",
        Status.KnownMismatch => "known mismatch",
        Status.Mismatch => "mismatch",
        Status.Error => "error",
        _ => "n/a",
    };
}

/// <summary>The bundled samples, their data copied to a folder BioLang can read.</summary>
public sealed class SampleSet
{
    public required string Root { get; init; }
    public required IReadOnlyList<SampleInfo> Samples { get; init; }
    public required IReadOnlyDictionary<string, string> Expected { get; init; }

    static async Task<string> ReadAsset(string name)
    {
        using var stream = await FileSystem.OpenAppPackageFileAsync(name);
        using var reader = new StreamReader(stream);
        return await reader.ReadToEndAsync();
    }

    static Task<SampleSet>? _loading;

    /// <summary>
    /// Copies the data files from the app package to the app's cache folder, once: Android may make
    /// a second window while the first is still loading, and the two would write the same files.
    /// </summary>
    public static Task<SampleSet> LoadAsync()
    {
        if (_loading is null || _loading.IsFaulted) _loading = CopyAsync();
        return _loading;
    }

    static async Task<SampleSet> CopyAsync()
    {
        var manifest = JsonNode.Parse(await ReadAsset("samples/manifest.json"))!;
        var root = Path.Combine(FileSystem.CacheDirectory, "biolang_samples").Replace('\\', '/');
        // Where the scripts that stand alone save their files.
        Directory.CreateDirectory(Path.Combine(root, "out"));
        foreach (var rel in manifest["files"]!.AsArray().Select(f => (string)f!))
        {
            var path = Path.Combine(root, rel);
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            using var source = await FileSystem.OpenAppPackageFileAsync("samples/" + rel);
            using var target = File.Create(path);
            await source.CopyToAsync(target);
        }
        var samples = new List<SampleInfo>();
        var expected = new Dictionary<string, string>();
        foreach (var s in manifest["samples"]!.AsArray())
        {
            var name = (string)s!["name"]!;
            samples.Add(new SampleInfo(name, (string)s["title"]!, (string?)s["dotnet"], (string?)s["not_applicable"]?["dotnet"]));
            expected[name] = await ReadAsset($"samples/expected/{name}.txt");
        }
        return new SampleSet { Root = root, Samples = samples, Expected = expected };
    }

    /// <summary>Runs one sample on a worker thread, times it, and compares its output with the expected one.</summary>
    public async Task<SampleResult> RunAsync(SampleInfo info)
    {
        var want = Expected[info.Name];
        if (info.NotApplicable is not null) return new(info, Status.NotApplicable, "", want, 0, info.NotApplicable);
        var run = SampleList.All.FirstOrDefault(s => s.Name == info.Name).Run;
        if (run is null) return new(info, Status.Error, "", want, 0, "not ported");
        var (output, error, ms) = await Task.Run(() =>
        {
            Common.Root = Root;
            var watch = Stopwatch.StartNew();
            try
            {
                var text = run();
                return (text, (string?)null, watch.Elapsed.TotalMilliseconds);
            }
            catch (Exception e)
            {
                return ((string?)null, e.ToString(), watch.Elapsed.TotalMilliseconds);
            }
        });
        if (output is null) return new(info, Status.Error, "", want, ms, error);
        var c = Comparer.Compare(want, output);
        Status status;
        string? note = null;
        if (c.Same)
        {
            status = c.Worst is null ? Status.Pass : Status.PassRounding;
            if (c.Worst is double w) note = w == 0 ? c.Where : $"largest difference {w:G3} ({c.Where})";
            if (info.KnownFailure is not null) note = "matches, though the catalogue lists it as failing";
        }
        else if (info.KnownFailure is not null)
        {
            status = Status.KnownMismatch;
            note = $"{info.KnownFailure}\n\nFirst difference: {c.FirstDifference}";
        }
        else
        {
            status = Status.Mismatch;
            note = c.FirstDifference;
        }
        return new(info, status, output, want, ms, note);
    }
}

/// <summary>The device check: what the engine is, and how fast values cross.</summary>
public static class DeviceCheck
{
    static string Ms(TimeSpan t) => $"{t.TotalMilliseconds:F1} ms";

    // Total, then the part spent building and sending the value (Set) and getting it back (Get).
    static string RoundTrip((TimeSpan Total, TimeSpan Set) t) => $"{Ms(t.Total)} (set {Ms(t.Set)}, get {Ms(t.Total - t.Set)})";

    public static async Task<(List<(string Label, string Value)> Lines, bool Ok)> RunAsync()
    {
        var lines = new List<(string, string)>
        {
            ("engine", Session.EngineVersion),
            ("C interface", $"{Session.InterfaceVersion} (library matches: {Session.LibraryMatches})"),
            ("process architecture", RuntimeInformation.ProcessArchitecture.ToString()),
            ("runtime identifier", RuntimeInformation.RuntimeIdentifier),
            ("OS", $"{DeviceInfo.Platform} {DeviceInfo.VersionString} ({DeviceInfo.Manufacturer} {DeviceInfo.Model}, {DeviceInfo.DeviceType})"),
            (".NET", RuntimeInformation.FrameworkDescription),
        };
        var ok = true;

        var (listTime, listOk, tableTime, tableOk) = await Task.Run(() =>
        {
            using var s = new Session();
            var watch = Stopwatch.StartNew();
            var xs = new double[1_000_000];
            for (var i = 0; i < xs.Length; i++) xs[i] = i * 0.5;
            s.Set("xs", Wire.From(xs)).ValueOrThrow();
            var listSet = watch.Elapsed;
            var back = s.Get("xs").ValueOrThrow()!.AsArray();
            var listTime = (watch.Elapsed, listSet);
            var listOk = back.Count == xs.Length && (double)back[^1]! == xs[^1]
                && (double)s.Eval("sum(xs)").ValueOrThrow()! == 249999750000.0;

            watch.Restart();
            var rows = new JsonNode?[100_000][];
            for (var i = 0; i < rows.Length; i++) rows[i] = ["g" + i, i, i * 0.25, i % 2 == 0];
            s.Set("t", Wire.Table(["gene", "n", "score", "even"], rows)).ValueOrThrow();
            var tableSet = watch.Elapsed;
            var t = s.Get("t").ValueOrThrow()!["$table"]!["rows"]!.AsArray();
            var tableTime = (watch.Elapsed, tableSet);
            var tableOk = t.Count == 100_000 && (string)t[^1]![0]! == "g99999"
                && (long)s.Eval("nrow(t)").ValueOrThrow()! == 100_000;
            return (listTime, listOk, tableTime, tableOk);
        });
        lines.Add(("1M-element list round trip", RoundTrip(listTime) + (listOk ? "" : " (WRONG VALUES)")));
        lines.Add(("100k-row table round trip", RoundTrip(tableTime) + (tableOk ? "" : " (WRONG VALUES)")));
        ok &= listOk && tableOk;

        // A run that never ends, stopped by cancelling EvalAsync's token.
        using (var s = new Session())
        using (var cancel = new CancellationTokenSource())
        {
            var running = s.EvalAsync("let n = 0\nwhile true { n = n + 1 }", cancel.Token);
            await Task.Delay(300);
            var watch = Stopwatch.StartNew();
            cancel.Cancel();
            var result = await running;
            var stopped = watch.Elapsed;
            var usable = s.Eval("1 + 1").Value?.GetValue<long>() == 2;
            var verdict = result.Ok
                ? "NOT STOPPED (it returned)"
                : result.ErrorKind == "Interrupted"
                    ? $"stopped in {Ms(stopped)} (Interrupted); session {(usable ? "still usable" : "NOT usable")}"
                    : $"stopped with {result.ErrorKind}: {result.ErrorMessage}";
            ok &= !result.Ok && result.ErrorKind == "Interrupted" && usable;
            lines.Add(("interrupt a running eval (EvalAsync cancel)", verdict));
        }

        // And Session.Interrupt() from another thread, on a plain Eval.
        using (var s = new Session())
        {
            var running = Task.Run(() => s.Eval("let n = 0\nwhile true { n = n + 1 }"));
            await Task.Delay(300);
            var watch = Stopwatch.StartNew();
            s.Interrupt();
            var finished = await Task.WhenAny(running, Task.Delay(5000)) == running;
            var stopped = watch.Elapsed;
            if (!finished)
            {
                // Interrupt only reaches a running call; keep asking until it stops.
                while (!running.IsCompleted) { s.Interrupt(); await Task.Delay(50); }
            }
            var result = await running;
            var verdict = result.ErrorKind == "Interrupted"
                ? $"stopped in {Ms(stopped)} (Interrupted){(finished ? "" : " after retrying")}"
                : $"ended with {(result.Ok ? "a value" : result.ErrorKind)}";
            ok &= result.ErrorKind == "Interrupted";
            lines.Add(("interrupt a running eval (Session.Interrupt)", verdict));
        }
        return (lines, ok);
    }
}

/// <summary>Where the auto-run writes its results: logcat on Android (tag BioLangSamples),
/// a file in the app's cache folder on iOS, the console and a file on Windows.</summary>
public static class ResultLog
{
    public static readonly List<string> Lines = [];

    /// <summary>Where the auto-run's files go: a folder that adb or simctl can read.</summary>
    public static string Folder =>
#if ANDROID
        Android.App.Application.Context.GetExternalFilesDir(null)?.AbsolutePath ?? FileSystem.CacheDirectory;
#else
        FileSystem.CacheDirectory;
#endif

    /// <summary>Writes biolang-results.json: each sample's output and time, and the device check,
    /// for mobile/tools/check_results.py to judge.</summary>
    public static void WriteJson(string path, IEnumerable<SampleResult> results, List<(string Label, string Value)> check, bool checkOk)
    {
        var data = new JsonObject
        {
            ["date"] = DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ", System.Globalization.CultureInfo.InvariantCulture),
            ["engine"] = Session.EngineVersion,
            ["device_check"] = new JsonObject
            {
                ["ok"] = checkOk,
                ["lines"] = new JsonArray(check.Select(l => (JsonNode)new JsonArray(l.Label, l.Value)).ToArray()),
            },
            ["samples"] = new JsonArray(results.Select(r => (JsonNode)new JsonObject
            {
                ["name"] = r.Info.Name,
                ["ms"] = r.Ms,
                ["output"] = r.Output,
                ["error"] = r.Status is Status.Error ? r.Note ?? "" : null,
            }).ToArray()),
        };
        File.WriteAllText(path, data.ToJsonString());
    }

    /// <summary>Says which screen is up, for pictures of an auto-run: logs it and writes it
    /// to screen.txt in <see cref="Folder"/>, which .github/scripts/screens.sh reads, then
    /// waits until screens.sh writes the same name to taken.txt: a picture can take over ten
    /// seconds on the iOS simulator. Should it never come, goes on after 90 seconds.</summary>
    public static async Task Screen(string name)
    {
        Write("RESULT screen " + name);
        File.WriteAllText(Path.Combine(Folder, "screen.txt"), name);
        var taken = Path.Combine(Folder, "taken.txt");
        for (var until = DateTime.UtcNow.AddSeconds(90); DateTime.UtcNow < until;)
        {
            if (File.Exists(taken) && File.ReadAllText(taken).Trim() == name) return;
            await Task.Delay(500);
        }
    }

    public static void Write(string line)
    {
        lock (Lines) Lines.Add(line);
#if ANDROID
        Android.Util.Log.Info("BioLangSamples", line);
#elif IOS
        // Written as each line comes, so a run that stops part way shows where.
        lock (Lines) File.AppendAllText(Path.Combine(FileSystem.CacheDirectory, "biolang-samples.txt"), line + "\n");
        Console.WriteLine(line);
#else
        Console.WriteLine(line);
        Debug.WriteLine(line);
#endif
    }
}

/// <summary>The pictures the drawing samples save (<see cref="SampleList.Pictures"/>).</summary>
public static class Drawings
{
    /// <summary>Whether a sample draws pictures, which the screen shows beside its output.</summary>
    public static bool Of(string sample) => SampleList.Pictures.ContainsKey(sample);

    /// <summary>The SVGs a drawing sample saved in its last run, as (file name, text); none before it ran.</summary>
    public static List<(string Name, string Svg)> Read(string root, string sample) =>
        (SampleList.Pictures.TryGetValue(sample, out var files) ? files : [])
            .Select(file => Path.Combine(root, file))
            .Where(File.Exists)
            .Select(path => (Path.GetFileName(path), File.ReadAllText(path)))
            .ToList();
}
