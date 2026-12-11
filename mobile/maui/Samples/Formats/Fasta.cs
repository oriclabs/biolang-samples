// Ported from dotnet/Formats/Fasta.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// FASTA with the .NET SDK: read a multi-record file into records, report
// length, GC and N bases per record, file totals and N50, keep the long
// GC-rich records, write them out and read the written file back.
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked bases.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/fasta")]
public static class Fasta
{
    record Contig(string Id, string Description, string Seq, long Length);

    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var path = Repo("data", "assembly_contigs.fa");
        var contigs = Rows(bl.ReadFasta(path))
            .Select(r => new Contig((string)r["id"]!, (string)r["description"]!, Letters(r["seq"]), (long)r["length"]!))
            .ToList();
        printed.WriteLine($"records: {contigs.Count}");

        var gc = new Dictionary<string, double>();
        foreach (var c in contigs)
        {
            var seq = Wire.Dna(c.Seq);
            gc[c.Id] = (double)bl.GcContent(seq)!;
            printed.WriteLine($"{c.Id} length={c.Length} gc={Fixed(gc[c.Id], 4)} n={bl.BaseCounts(seq)!["N"]}");
        }

        var stats = bl.FastaStats(path)!;
        printed.WriteLine($"total_bp: {stats["total_bp"]}");
        printed.WriteLine($"min_length: {stats["min_length"]}");
        printed.WriteLine($"max_length: {stats["max_length"]}");
        printed.WriteLine($"mean_length: {Fixed((double)stats["mean_length"]!, 4)}");
        printed.WriteLine($"median_length: {Fixed((double)stats["median_length"]!, 4)}");
        printed.WriteLine($"n50: {bl.N50(Wire.From(contigs.Select(c => c.Length).ToList()))}");
        printed.WriteLine($"mean_gc: {Fixed((double)stats["mean_gc"]!, 4)}");

        var kept = contigs.Where(c => c.Length >= 300 && gc[c.Id] >= 0.45).ToList();
        printed.WriteLine("filter: length >= 300 and gc >= 0.45");
        printed.WriteLine($"kept: {kept.Count} [{string.Join(", ", kept.Select(c => c.Id))}]");

        // write_fasta() takes a table with id, description and seq columns.
        Directory.CreateDirectory(Repo("out", "dotnet", "formats"));
        var output = Repo("out", "dotnet", "formats", "filtered.fa");
        bl.WriteFasta(ToTable(kept), output);
        printed.WriteLine($"read back: {Rows(bl.ReadFasta(output)).Count}");
        return printed.ToString();
    }

    static JsonNode ToTable(IEnumerable<Contig> contigs) => Wire.Table(
        ["id", "description", "seq", "length"],
        contigs.Select(c => new JsonNode?[] { c.Id, c.Description, Wire.Dna(c.Seq), c.Length }).ToArray());
}
