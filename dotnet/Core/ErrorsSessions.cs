// Errors and sessions with the .NET SDK: a failed call throws a
// BioLangException; each Session has its own names, so what session a
// defines is not seen by session b; and functions from a .bl file, run in a
// session, are called by name with .NET values. core/biolang_code shows how to
// send data to BioLang code and get it back.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/errors_sessions")]
public static class ErrorsSessions
{
    static string Outcome(Action action)
    {
        try
        {
            action();
            return "not caught";
        }
        catch (BioLangException)
        {
            return "caught";
        }
    }

    public static void Run()
    {
        using var a = new Session();
        using var b = new Session();

        // 1. Errors: an undefined name, a wrong argument type, an index out of range.
        Console.WriteLine($"error undefined name: {Outcome(() => a.Eval("undefined_name + 1").ValueOrThrow())}");
        Console.WriteLine($"error wrong type: {Outcome(() => a.GcContent(42))}");
        Console.WriteLine($"error index out of range: {Outcome(() => a.Eval("[1, 2, 3][10]").ValueOrThrow())}");

        // 2. Session a keeps threshold and a function that reads it.
        a.Set("threshold", 30).ValueOrThrow();
        a.Eval("fn above(xs) { xs |> filter(|x| x > threshold) }").ValueOrThrow();
        var xs = Wire.From(new[] { 10, 35, 50 });
        Console.WriteLine($"session a above: {ListText(a.Call("above", xs).ValueOrThrow()!.AsArray())}");
        a.Set("threshold", 40).ValueOrThrow();
        Console.WriteLine($"session a above after change: {ListText(a.Call("above", xs).ValueOrThrow()!.AsArray())}");

        // Session b has names of its own: Get fails there.
        Console.WriteLine($"session b sees threshold: {(b.Get("threshold").Ok ? "yes" : "no")}");

        // 3. Functions from data/gc_tools.bl, run in session a and called by name.
        a.Eval(File.ReadAllText(Repo("data", "gc_tools.bl"))).ValueOrThrow();
        foreach (var s in new[] { "GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC" })
        {
            var percent = (double)a.Call("gc_percent", Wire.Dna(s)).ValueOrThrow()!;
            var label = a.Call("classify", Wire.Dna(s)).ValueOrThrow();
            Console.WriteLine($"classify {s} {Fixed(percent, 1)} {label}");
        }
    }
}
