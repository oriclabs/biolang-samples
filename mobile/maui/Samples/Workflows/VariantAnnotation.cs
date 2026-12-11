// Ported from dotnet/Workflows/VariantAnnotation.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Variant annotation with the .NET SDK: the gene each variant falls in, its
// type, and for SNPs whether it is a transition or a transversion; then
// counts per gene. Variant positions are 1-based (VCF); gene intervals are
// 0-based, half-open (BED), so the variant at POS covers [POS - 1, POS).
// variant() makes a Variant value, which has no wire form, so the type and
// change are worked out by a small BioLang function defined in the session
// and called by name for each row; the gene lookup and the counting are
// .NET code.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/variant_annotation")]
public static class VariantAnnotation
{
    record Annotated(string Chrom, long Pos, string Ref, string Alt, string Gene, string Kind, string Change);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var tree = bl.IntervalTree(bl.ReadBed(Repo("data", "va_genes.bed")));
        bl.Eval("""
            fn classify(chrom, pos, ref, alt) {
                let v = variant(chrom, pos, ref, alt)
                let kind = lower(variant_type(v))
                let change = if kind != "snp" { "-" } else if is_transition(v) { "transition" } else { "transversion" }
                {kind: kind, change: change}
            }
            """).ValueOrThrow();

        var annotated = new List<Annotated>();
        foreach (var r in Rows(bl.ReadTsv(Repo("data", "va_variants.tsv"))))
        {
            var (chrom, pos) = ((string)r["chrom"]!, (long)r["pos"]!);
            var hits = Rows(bl.QueryOverlaps(tree, chrom, pos - 1, pos));
            var gene = hits.Count > 0 ? (string)hits[0]["name"]! : "intergenic";
            var c = bl.Call("classify", chrom, pos, r["ref"], r["alt"]).ValueOrThrow()!;
            annotated.Add(new Annotated(chrom, pos, (string)r["ref"]!, (string)r["alt"]!, gene, (string)c["kind"]!, (string)c["change"]!));
        }

        printed.WriteLine("chrom pos ref alt gene type change");
        foreach (var a in annotated)
            printed.WriteLine($"{a.Chrom} {a.Pos} {a.Ref} {a.Alt} {a.Gene} {a.Kind} {a.Change}");

        // Genes in byte order, so intergenic (lower case) comes last.
        printed.WriteLine("gene variants snp indel");
        foreach (var g in annotated.GroupBy(a => a.Gene).OrderBy(g => g.Key, StringComparer.Ordinal))
            printed.WriteLine($"{g.Key} {g.Count()} {g.Count(a => a.Kind == "snp")} {g.Count(a => a.Kind == "indel")}");

        var ti = annotated.Count(a => a.Change == "transition");
        var tv = annotated.Count(a => a.Change == "transversion");
        printed.WriteLine($"transitions {ti} transversions {tv} ti/tv {Fixed((double)ti / tv, 4)}");
        return printed.ToString();
    }
}
