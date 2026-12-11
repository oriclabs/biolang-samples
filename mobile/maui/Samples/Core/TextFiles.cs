// Ported from dotnet/Core/TextFiles.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Text and file handling with the .NET SDK on a small tab-separated run log:
// lines, word counts, grep (plain, inverted, ignoring case, with line
// numbers), cutting fields, counting values, pasting lists together, path
// parts, and finally writing a file, appending to it and reading it back.
// The log is read as a .NET string and handed to the Session methods.
//
// cut numbers fields from 0. uniq_count counts every occurrence (not only
// adjacent ones, unlike Unix uniq -c), most first, ties in order of first
// appearance. paste pads the shorter list with empty strings.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/text_files")]
public static class TextFiles
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        // Relative paths, here and in BioLang, are from the repository root.
        Directory.SetCurrentDirectory(Root);
        using var bl = new Session();
        var text = File.ReadAllText("data/run_log.tsv");

        // Lines and counts.
        printed.WriteLine($"lines {bl.Lines(text)!.AsArray().Count}");
        var w = bl.Wc(text)!;
        printed.WriteLine($"wc lines {w["lines"]} words {w["words"]} chars {w["chars"]} bytes {w["bytes"]}");

        // grep: regular expressions over lines; options are a JsonObject.
        var records = Strings(bl.Grep(text, "^#", new JsonObject { ["invert"] = true }));
        printed.WriteLine($"grep -v ^# {records.Count}");
        printed.WriteLine($"grep_count PASS {bl.GrepCount(text, "PASS")}");
        var failed = Strings(bl.Grep(text, "fail", new JsonObject { ["ignore_case"] = true }));
        var failedSamples = Strings(bl.Cut(string.Join("\n", failed), "\t", 1));
        printed.WriteLine($"grep -i fail {failed.Count} {ListText(failedSamples)}");
        var numbered = bl.Grep(text, "TP53", new JsonObject { ["line_numbers"] = true })!.AsArray().Select(p => p![0]);
        printed.WriteLine($"grep -n TP53 {ListText(numbered)}");

        // cut: fields of the data lines, numbered from 0. One field gives a
        // list of strings, several give a list of lists.
        var body = string.Join("\n", records);
        var genes = bl.Cut(body, "\t", 2);
        printed.WriteLine($"cut field 2 {ListText(Strings(genes))}");
        var pairs = bl.Cut(body, "\t", new JsonArray(1, 3))!.AsArray().Select(Strings).ToList();
        printed.WriteLine($"cut fields 1,3 first {pairs[0][0]} {pairs[0][1]} last {pairs[^1][0]} {pairs[^1][1]}");

        // Value counts: a list of {value, count} records.
        printed.WriteLine("uniq_count gene " + CountsText(bl.UniqCount(genes)));
        var samples = pairs.Select(p => p[0]).ToList();
        var statuses = pairs.Select(p => p[1]).ToList();
        printed.WriteLine("uniq_count status " + CountsText(bl.UniqCount(Wire.From(statuses))));

        // paste: element by element.
        var pasted = bl.Paste(Wire.From(samples.Take(3)), Wire.From(statuses.Take(3)), ":");
        printed.WriteLine($"paste {ListText(Strings(pasted))}");
        printed.WriteLine($"paste unequal {ListText(Strings(bl.Paste(new JsonArray("a", "b", "c"), new JsonArray("x"), "-")))}");

        // Paths: path_join uses the platform's separator; printed with "/".
        static string Slash(JsonNode? p) => ((string)p!).Replace('\\', '/');
        var joined = bl.PathJoin("data", "run_log.tsv");
        printed.WriteLine($"path_join {Slash(joined)} exists {Bool(bl.FileExists(joined))}");
        printed.WriteLine($"path_join three {Slash(bl.PathJoin("out", "core", "notes.txt"))}");
        printed.WriteLine($"basename {bl.Basename("data/sc_cells.tsv")} {bl.Basename("a/b/reads.fastq.gz")}");
        string[] paths = ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"];
        printed.WriteLine("extension " + string.Join(" ", paths.Select(p => $"\"{bl.Extension(p)}\"")));
        printed.WriteLine($"file_exists missing {Bool(bl.FileExists("data/no_such_file.txt"))}");

        // Files: write the passing samples, append one line, read them back.
        var outDir = "out/dotnet/core";
        bl.Mkdir(outDir);
        var path = bl.PathJoin(outDir, "pass_samples.txt");
        var passing = pairs.Where(p => p[1] == "PASS").Select(p => p[0]);
        bl.WriteLines(path, Wire.From(passing));
        printed.WriteLine($"file written {bl.Basename(path)} exists {Bool(bl.FileExists(path))}");
        bl.AppendText(path, "S99\n");
        var back = Strings(bl.ReadLines(path));
        printed.WriteLine($"file read back {back.Count} {ListText(back)}");
        printed.WriteLine($"file count_lines {bl.CountLines(path)} bytes {bl.Wc(path)!["bytes"]}");
        return printed.ToString();
    }

    static List<string> Strings(JsonNode? list) => list!.AsArray().Select(v => (string)v!).ToList();

    static string CountsText(JsonNode? counts) =>
        string.Join(" ", counts!.AsArray().Select(c => $"{c!["value"]}={c["count"]}"));
}
