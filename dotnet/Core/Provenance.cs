// Provenance and checkpoints with the .NET SDK, which only BioLang has:
// with_provenance wraps a value with a record of where it came from,
// provenance reads that record back, provenance_chain follows the parent
// links, and checkpoint / resume_checkpoint save a value under a name and
// fetch it again. A wrapped value is a plain record ({"__value",
// "__provenance"}) in the wire format, so it can be passed back as another
// step's parent.
//
// Only deterministic things are printed: with_provenance stamps each record
// with the current time, so the sample checks the timestamp's form, not its
// value. checkpoint writes ~/.biolang/checkpoints/<name>.json.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Core;

[Sample("core/provenance")]
public static class Provenance
{
    public static void Run()
    {
        using var bl = new Session();
        int[] counts = [12, 7, 30, 5, 18];

        // Three steps, each wrapping its result and pointing at the step before.
        var loaded = bl.WithProvenance(Wire.From(counts), new JsonObject { ["operation"] = "load", ["source"] = "inline list" })!;
        var keptValues = Ints(loaded["__value"]).Where(x => x >= 10).ToList();
        var kept = bl.WithProvenance(Wire.From(keptValues),
            new JsonObject { ["operation"] = "filter", ["rule"] = "x >= 10", ["parent"] = loaded })!;
        var total = bl.WithProvenance(bl.Sum(kept["__value"]), new JsonObject { ["operation"] = "sum", ["parent"] = kept })!;

        Console.WriteLine($"wrapped keys {ListText(SortedKeys(total))}");
        Console.WriteLine($"values load {ListText(Ints(loaded["__value"]))} filter {ListText(Ints(kept["__value"]))} sum {total["__value"]}");

        var meta = bl.Provenance(total)!;
        var metaKeys = SortedKeys(meta).Where(k => k != "parent");
        Console.WriteLine($"provenance keys {ListText(metaKeys)} operation {meta["operation"]}");
        var rfc3339 = @"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$";
        Console.WriteLine($"provenance timestamp is RFC 3339 {Bool(bl.RegexMatch(meta["timestamp"], rfc3339))}");
        Console.WriteLine($"provenance filter rule {bl.Provenance(kept)!["rule"]} source {bl.Provenance(loaded)!["source"]}");

        // The chain runs from the last step back to the first.
        var chain = bl.ProvenanceChain(total)!.AsArray();
        Console.WriteLine($"chain length {chain.Count} operations {ListText(Operations(chain))}");
        Console.WriteLine($"chain from filter {ListText(Operations(bl.ProvenanceChain(kept)!.AsArray()))}");

        // A string as the metadata is taken as the operation's name.
        var scaled = bl.Provenance(bl.WithProvenance(2.5, "scale"))!;
        Console.WriteLine($"string meta keys {ListText(SortedKeys(scaled))} operation {scaled["operation"]}");

        // Values without provenance: nil comes back as null.
        Console.WriteLine($"provenance of a plain list {Nil(bl.Provenance(Wire.From(counts)))} of a string {Nil(bl.Provenance("text"))}");
        Console.WriteLine($"chain of a plain list {ListText(bl.ProvenanceChain(Wire.From(counts))!.AsArray())}");

        // Checkpoints: checkpoint returns its value unchanged; resume_checkpoint
        // gives back what was saved under the name (its printed text), and nil
        // for a name never saved.
        var summary = new JsonObject
        {
            ["genes"] = new JsonArray("TP53", "BRCA1"),
            ["kept"] = keptValues.Count,
            ["total"] = (long)total["__value"]!,
        };
        var saved = bl.Checkpoint("biolang_samples_core_provenance", summary);
        Console.WriteLine($"checkpoint returns its value {JsonNode.DeepEquals(saved, summary).ToString().ToLowerInvariant()}");
        var resumed = bl.ResumeCheckpoint("biolang_samples_core_provenance");
        Console.WriteLine($"resume_checkpoint text {bl.Str(resumed)}");
        var same = (string)bl.Str(resumed)! == (string)bl.Str(summary)!;
        Console.WriteLine($"resume_checkpoint same text as saved {same.ToString().ToLowerInvariant()}");
        Console.WriteLine($"resume_checkpoint never saved {Nil(bl.ResumeCheckpoint("biolang_samples_core_provenance_never_saved"))}");
    }

    static List<long> Ints(JsonNode? list) => list!.AsArray().Select(v => (long)v!).ToList();

    static IEnumerable<string> SortedKeys(JsonNode record) =>
        record.AsObject().Select(p => p.Key).Order(StringComparer.Ordinal);

    static IEnumerable<string> Operations(JsonArray chain) => chain.Select(p => (string)p!["operation"]!);

    static string Nil(JsonNode? v) => v is null ? "nil" : v.ToJsonString();
}
