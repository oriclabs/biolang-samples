// The benchmark with the .NET SDK: dotnet run -c Release --project benchmark/dotnet -- <data folder> <repeats>
using System.Diagnostics;
using System.Text.Json.Nodes;
using BioLang;

const int Warmup = 2;
string Data(string name) => Path.Combine(args[0], name);
var repeats = int.Parse(args[1]);
using var bl = new Session();

JsonNode? Genome() => bl.ReadFasta(Data("genome.fa"))!.Column("seq")[0];
string Letters(JsonNode? seq) => seq!.AsObject().First().Value!.GetValue<string>();
JsonArray Whole(params int[] numbers) => new(numbers.Select(n => (JsonNode)n).ToArray());
string First(string text) => text[..12];

var words = File.ReadAllLines(Data("words.txt"));
var numbers = File.ReadAllLines(Data("numbers.txt")).Select(double.Parse).ToArray();
var model = new JsonObject
{
    ["states"] = new JsonArray("A", "B"),
    ["symbols"] = new JsonArray("x", "y", "z"),
    ["transition"] = new JsonObject
    {
        ["A"] = new JsonObject { ["A"] = 0.641, ["B"] = 0.359 },
        ["B"] = new JsonObject { ["A"] = 0.729, ["B"] = 0.271 },
    },
    ["emission"] = new JsonObject
    {
        ["A"] = new JsonObject { ["x"] = 0.117, ["y"] = 0.691, ["z"] = 0.192 },
        ["B"] = new JsonObject { ["x"] = 0.097, ["y"] = 0.42, ["z"] = 0.483 },
    },
};
(JsonArray, JsonArray)[] pairs =
[
    (Whole(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), Whole(3, 1, 5, 2, 7, 4, 9, 6, 10, 8)),
    (Whole(3, 10, 8, 2, 5, 4, 7, 1, 6, 9), Whole(5, 2, 3, 1, 7, 4, 10, 8, 6, 9)),
    (Whole(8, 6, 7, 9, 4, 1, 3, 10, 2, 5), Whole(8, 2, 7, 6, 9, 1, 5, 3, 10, 4)),
];

Run("reverse_complement", () => First(Letters(bl.ReverseComplement(Genome()))));
Run("gc_content", () => $"{bl.GcContent(Genome()):F6}");
Run("translate", () =>
{
    var protein = Letters(bl.Translate(Genome(), new JsonObject { ["to_stop"] = false })); // or it ends at the first stop codon
    return $"{protein.Length} {First(protein)}";
});
Run("edit_distance", () =>
{
    var g = Letters(Genome());
    return $"{bl.EditDistance(g[..2000], g[5000..7000])}";
});
Run("fasta", () =>
{
    var reads = bl.ReadFasta(Data("reads.fa"))!.Column("seq");
    return $"{reads.Count} {reads.Sum(seq => Letters(seq).Length)}";
});
Run("fastq", () =>
{
    var lengths = bl.ReadFastq(Data("reads.fastq"))!.Column("length");
    return $"{lengths.Count} {lengths.Sum(n => (long)n!)}";
});
Run("kmers", () => $"{bl.KmerCount(Genome(), 8)!["$table"]!["rows"]!.AsArray().Count}");
Run("intervals", () =>
{
    var merged = bl.BedMerge(bl.ReadBed(Data("intervals.bed")))!;
    var ends = merged.Column("end");
    return $"{ends.Count} {ends.Sum(n => (long)n!) - merged.Column("start").Sum(n => (long)n!)}";
});
Run("viterbi", () => string.Concat(bl.Viterbi(File.ReadAllText(Data("observed.txt")).Trim(), model)!.AsArray().Take(12)));
Run("suffix_array", () => string.Join(",", bl.SuffixArray(Letters(Genome())[..200_000])!.AsArray().Take(4)));
Run("reversal_distance", () => string.Join(" ", pairs.Select(p => bl.ReversalDistance(p.Item1, p.Item2))));
// 10,000 calls, each with little to do: what is measured is the way into BioLang and back.
Run("small_calls", () => $"{words.Zip(words.Skip(1), (a, b) => (long)bl.HammingDistance(a, b)!).Sum()}");
// A million numbers of .NET's own, handed to BioLang.
Run("numbers", () => $"{bl.Mean(new JsonArray(numbers.Select(n => (JsonNode)n).ToArray())):F6}");

void Run(string name, Func<string> job)
{
    var times = new List<double>();
    var answer = "";
    for (var i = 0; i < Warmup + repeats; i++)
    {
        var watch = Stopwatch.StartNew();
        answer = job();
        times.Add(watch.Elapsed.TotalMilliseconds);
    }
    Console.WriteLine($"{name}\t{answer}\t{string.Join(" ", times.Skip(Warmup).Select(t => t.ToString("F4")))}");
}
