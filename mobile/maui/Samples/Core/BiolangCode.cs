// Ported from dotnet/Core/BiolangCode.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Running BioLang code from C#. The other samples call BioLang's builtins as
// methods and need none of this; code is for what those cannot do, or do more
// slowly (see "SDK methods or BioLang code?" in the README).
// Data always goes in as a variable or an argument, never pasted into the code
// with string interpolation: it then arrives as it is, whatever quotes it
// holds, and text from a file or a user can never run as code.
// Errors and sessions have a sample of their own: core/errors_sessions.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/biolang_code")]
public static class BiolangCode
{
    record Gene(string Name, string Tissue, long Count, double LengthKb);

    record TissueSummary(string Tissue, long Genes, double MeanPerKb);

    static readonly Gene[] Genes =
    [
        new("TP53", "tumor", 120, 2.5),
        new("MYC", "normal", 45, 1.5),
        new("EGFR", "tumor", 300, 4.0),
        new("KRAS", "normal", 80, 1.25),
        new("BRCA1", "tumor", 15, 7.1),
    ];

    const string Functions = """
        fn reads_per_kb(count, length_kb) {
            if length_kb <= 0.0 { error("length_kb must be above 0") }
            count / length_kb
        }

        fn per_kb_by_tissue(genes) {
            genes
                |> filter(|g| g.count > 20)
                |> mutate("per_kb", |g| g.count / g.length_kb)
                |> group_by("tissue")
                |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
                |> arrange("tissue")
        }
        """;

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        // Runs code and gives its value, or throws.
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();

        // 1. Eval() runs code; the result is the value of its last expression.
        printed.WriteLine("1. run BioLang code");
        printed.WriteLine($"gc content of GGCCATTA {Fixed((double)Eval("gc_content(dna\"GGCCATTA\")")!, 1)}");

        // 2. Set() makes a BioLang variable. Strings and numbers convert on
        //    their own, Wire.From takes lists and dictionaries, Wire.Table
        //    columns and rows, and null is nil.
        printed.WriteLine("2. send data in");
        bl.Set("count", 42).ValueOrThrow();
        bl.Set("ratio", 0.5).ValueOrThrow();
        bl.Set("name", "O'Brien said \"hi\" {1 + 1}").ValueOrThrow();
        bl.Set("scores", Wire.From(new[] { 5.1, 4.8, 6.2 })).ValueOrThrow();
        bl.Set("gene", new JsonObject { ["name"] = "TP53", ["start"] = 7668402 }).ValueOrThrow();
        bl.Set("missing", null).ValueOrThrow();
        bl.Set("genes", ToTable(Genes)).ValueOrThrow();
        printed.WriteLine($"count {Eval("typeof(count)")}");
        printed.WriteLine($"ratio {Eval("typeof(ratio)")}");
        printed.WriteLine($"name {Eval("typeof(name)")}, {Eval("len(name)")} characters");
        printed.WriteLine($"scores {Eval("typeof(scores)")}");
        printed.WriteLine($"gene {Eval("typeof(gene)")}");
        printed.WriteLine($"missing {Eval("typeof(missing)")}");
        printed.WriteLine($"genes {Eval("typeof(genes)")}");

        // 3. Results come back as JsonNode, which casts to .NET's own types;
        //    nil is null.
        printed.WriteLine("3. get data out");
        var number = (double)Eval("mean(scores)")!;
        var text = (string)Eval("gene.name")!;
        var list = Eval("sort(scores)")!.AsArray().GetValues<double>().ToList();
        var longer = Eval("{name: gene.name, end: gene.start + 19149}")!;
        var genes = Rows(Eval("genes")).Select(r => new Gene((string)r["gene"]!, (string)r["tissue"]!, (long)r["count"]!, (double)r["length_kb"]!)).ToList();
        printed.WriteLine($"number {Fixed(number, 4)}");
        printed.WriteLine($"text {text}");
        printed.WriteLine($"list {ListText(list.Select(x => Fixed(x, 1)))}");
        printed.WriteLine($"record {longer["name"]} {(long)longer["end"]!}");
        printed.WriteLine($"missing {Bool(Eval("missing") is null)}");
        printed.WriteLine($"table {genes.Count} rows, first {genes[0].Name} {genes[0].Count}");

        // 4. Functions defined once stay in the session; Call() runs one by
        //    name with .NET values.
        Eval(Functions);
        printed.WriteLine("4. define a BioLang function once");
        printed.WriteLine($"reads_per_kb(120, 2.5) {Fixed((double)bl.Call("reads_per_kb", 120, 2.5).ValueOrThrow()!, 4)}");

        // 5. ReadsPerKb, below, is an ordinary method around it: its callers
        //    see no BioLang code.
        printed.WriteLine("5. wrap it in a function");
        foreach (var g in Genes)
            printed.WriteLine($"{g.Name} {Fixed(ReadsPerKb(bl, g.Count, g.LengthKb), 4)}");

        // 6. A Variant has no .NET type. It stays in the engine; .NET gets a
        //    handle, a JsonNode with the value's fields, which goes back to
        //    code or to a builtin as it is. Release lets the engine forget it
        //    before the session ends. An interval tree is a table, so it comes
        //    out as one and goes back in as one.
        printed.WriteLine("6. values that stay in the engine");
        var v = Eval("variant(\"chr1\", 150, \"A\", \"G\")");
        bl.Set("v", v).ValueOrThrow();
        var (chrom, pos) = ((string)v!["fields"]!["chrom"]!, (long)v["fields"]!["pos"]!);
        var snp = (bool)Eval("is_snp(v)")!;
        var transition = (bool)bl.Call("is_transition", v).ValueOrThrow()!;
        printed.WriteLine($"variant {chrom} {pos} snp {Bool(snp)} transition {Bool(transition)}");
        var tree = bl.Call("interval_tree", Wire.Table(["chrom", "start", "end", "name"],
            ["chr1", 100, 200, "GENE_A"], ["chr1", 400, 900, "GENE_B"])).ValueOrThrow();
        var hits = Rows(bl.Call("query_overlaps", tree, chrom, pos - 1, pos).ValueOrThrow());
        printed.WriteLine($"interval tree {hits[0]["name"]}");
        bl.Release(v).ValueOrThrow();

        // 7. ValueOrThrow() turns an error in the code into a
        //    BioLangException, with the kind and the message.
        printed.WriteLine("7. an error in the code");
        try
        {
            ReadsPerKb(bl, 120, 0);
        }
        catch (BioLangException e)
        {
            printed.WriteLine($"caught: {Bool(e.Message.Contains("length_kb must be above 0"))}");
        }

        // 8. One job twice: reads per kb of the genes with count > 20,
        //    averaged for each tissue.
        printed.WriteLine("8. one job, two ways");
        Print("methods", ByMethods(bl, Genes));
        Print("pipeline", ByPipeline(bl, Genes));
        return printed.ToString();
    }

    /// <summary>Reads per kilobase of a gene.</summary>
    static double ReadsPerKb(Session bl, long count, double lengthKb) =>
        (double)bl.Call("reads_per_kb", count, lengthKb).ValueOrThrow()!;

    // With methods, the steps that take a function are LINQ, and every step
    // sends the table over again.
    static List<TissueSummary> ByMethods(Session bl, IEnumerable<Gene> genes)
    {
        var kept = Wire.Table(["gene", "tissue", "per_kb"], genes
            .Where(g => g.Count > 20)
            .Select(g => new JsonNode?[] { g.Name, g.Tissue, g.Count / g.LengthKb })
            .ToArray());
        return bl.GroupBy(kept, "tissue")!["$map"]!.AsObject()
            .OrderBy(g => g.Key, StringComparer.Ordinal)
            .Select(g => new TissueSummary(g.Key, bl.Nrow(g.Value), (double)bl.Mean(bl.Col(g.Value, "per_kb"))!))
            .ToList();
    }

    // The pipeline gets the table once, and does all the steps.
    static List<TissueSummary> ByPipeline(Session bl, IEnumerable<Gene> genes) =>
        Rows(bl.Call("per_kb_by_tissue", ToTable(genes)).ValueOrThrow())
            .Select(r => new TissueSummary((string)r["tissue"]!, (long)r["genes"]!, (double)r["mean_per_kb"]!))
            .ToList();

    static JsonNode ToTable(IEnumerable<Gene> genes) => Wire.Table(
        ["gene", "tissue", "count", "length_kb"],
        genes.Select(g => new JsonNode?[] { g.Name, g.Tissue, g.Count, g.LengthKb }).ToArray());

    static void Print(string way, List<TissueSummary> summary)
    {
        printed.WriteLine(way);
        foreach (var s in summary)
            printed.WriteLine($"{s.Tissue} {s.Genes} {Fixed(s.MeanPerKb, 4)}");
    }
}
