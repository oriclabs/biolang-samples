// Ported from dotnet/Formats/Vcf.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// VCF with the .NET SDK: read a small call set, count SNPs, indels and
// multi-allelic sites, filter on QUAL and the INFO field DP, and compute the
// transition / transversion ratio.
// read_vcf() gives Variant values, which have no wire form: they come out of
// the SDK as opaque values that cannot be sent back. So the variants stay in
// the session, the BioLang steps run there with Eval, and only plain values
// (counts, records, a table) come out to .NET.
// SNPs and indels are counted at biallelic sites; for Ti/Tv every ALT allele
// that is a single-base change counts once.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/vcf")]
public static class Vcf
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        bl.Set("path", Repo("data", "sample_calls.vcf")).ValueOrThrow();
        JsonNode? Eval(string code) => bl.Eval(code).ValueOrThrow();

        Eval("let calls = read_vcf(path)");
        printed.WriteLine($"records: {Eval("len(calls)")}");
        printed.WriteLine($"filter values: {Counts(Eval("count_by(calls, \"filter\")"))}");
        // QUAL "." means the caller gave none.
        printed.WriteLine($"missing QUAL: {Eval("calls |> filter(|v| v.qual == nil) |> len()")}");

        Eval("let biallelic = calls |> filter(|v| !is_multiallelic(v))");
        printed.WriteLine($"snps: {Eval("biallelic |> filter(|v| is_snp(v)) |> len()")}");
        printed.WriteLine($"indels: {Eval("biallelic |> filter(|v| is_indel(v)) |> len()")}");
        var multi = Eval("""
            calls |> filter(|v| is_multiallelic(v))
                  |> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})
            """)!.AsArray();
        printed.WriteLine($"multi-allelic: {multi.Count}");
        foreach (var v in multi)
        {
            var af = v!["af"]!.AsArray().Select(x => Fixed((double)x!, 2));
            printed.WriteLine($"{v["chrom"]}:{v["pos"]} {v["ref"]}>{v["alt"]} AF={ListText(af)}");
        }

        Eval("let kept = calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)");
        var kept = Eval("kept |> map(|v| f\"{v.chrom}:{v.pos}\")")!.AsArray();
        printed.WriteLine($"QUAL >= 30 and DP >= 10: {kept.Count}");
        printed.WriteLine($"kept: {string.Join(" ", kept)}");
        printed.WriteLine($"kept per chromosome: {Counts(Eval("count_by(kept, \"chrom\")"))}");

        // to_table() turns the variants into a plain table, which can leave
        // the session and go back in as an argument.
        var stats = bl.VariantStats(Eval("to_table(kept)"))!;
        printed.WriteLine($"kept transitions: {stats["transitions"]}");
        printed.WriteLine($"kept transversions: {stats["transversions"]}");
        printed.WriteLine($"kept ti/tv: {Fixed((double)Eval("tstv_ratio(kept)")!, 4)}");
        printed.WriteLine($"all records ti/tv: {Fixed((double)Eval("tstv_ratio(calls)")!, 4)}");
        return printed.ToString();
    }

    // count_by() gives {key, count} records; print them sorted by key.
    static string Counts(JsonNode? counts) => string.Join(", ", counts!.AsArray()
        .OrderBy(r => (string)r!["key"]!, StringComparer.Ordinal)
        .Select(r => $"{r!["key"]} {r["count"]}"));
}
