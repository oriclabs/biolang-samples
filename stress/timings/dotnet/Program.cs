// The jobs of ../timings.py, in C#:
//     dotnet run -c Release --project stress/timings/dotnet [rows ...]
// from the repository root, with the released package.
using System.Diagnostics;
using System.Text.Json.Nodes;
using BioLang;

var reads = Path.GetFullPath(Path.Combine("data", "many_reads.fastq")).Replace('\\', '/');
using var bl = new Session();
bl.Eval(File.ReadAllText(Path.Combine("stress", "timings", "functions.bl"))).ValueOrThrow();

static Gene[] Table(int n)
{
    string[] tissues = ["brain", "kidney", "liver", "lung"];
    return Enumerable.Range(0, n)
        .Select(i => new Gene($"G{i}", tissues[i % 4], (long)i * 7919 % 301, 0.5 + i % 97 / 8.0))
        .ToArray();
}

List<object[]> ByMethods(Gene[] genes)
{
    var expressed = genes.Where(g => g.Count > 20).ToList();
    var kept = Wire.Columns(
        ("gene", expressed.Select(g => g.Name).ToArray()),
        ("tissue", expressed.Select(g => g.Tissue).ToArray()),
        ("per_kb", expressed.Select(g => g.Count / g.LengthKb).ToArray()));
    return bl.GroupBy(kept, "tissue")!["$map"]!.AsObject()
        .OrderBy(g => g.Key, StringComparer.Ordinal)
        .Select(g => new object[] { g.Key, (long)bl.Nrow(g.Value), (double)bl.Mean(bl.Col(g.Value, "per_kb"))! })
        .ToList();
}

List<object[]> ByCode(Gene[] genes)
{
    var table = Wire.Columns(
        ("gene", genes.Select(g => g.Name).ToArray()),
        ("tissue", genes.Select(g => g.Tissue).ToArray()),
        ("count", genes.Select(g => g.Count).ToArray()),
        ("length_kb", genes.Select(g => g.LengthKb).ToArray()));
    return bl.Call("per_kb_by_tissue", table).ValueOrThrow()!["$table"]!["rows"]!.AsArray()
        .Select(r => new object[] { (string)r![0]!, (long)r[1]!, (double)r[2]! })
        .ToList();
}

IEnumerable<JsonArray> Batches()
{
    var stream = bl.Fastq(reads);
    for (var batch = bl.StreamTake(stream, 5000); batch.Count > 0; batch = bl.StreamTake(stream, 5000)) yield return batch;
}

// One call for each figure of each read: 40,000 calls.
List<object[]> StreamPerRead(Gene[] _) => Batches().Select(batch =>
{
    var quality = batch.Select(r => bl.MeanPhred(r!["quality"])).ToList();
    var gc = batch.Select(r => bl.GcContent(r!["seq"])).ToList();
    return new object[] { (long)batch.Count, batch.Sum(r => (long)r!["length"]!), quality.Average(), gc.Average(), (long)quality.Count(q => q >= 32.0) };
}).ToList();

// What core/streams does: QcReport for a batch, the rest in C#.
List<object[]> StreamPerBatch(Gene[] _) => Batches().Select(batch =>
{
    var qc = bl.QcReport(batch);
    return new object[] { (long)batch.Count, (long)qc["total_bases"]!, (double)qc["mean_quality"]!, (double)qc["gc_mean"]!,
        (long)batch.Count(r => ((string)r!["quality"]!).Average(c => c - 33) >= 32.0) };
}).ToList();

List<object[]> StreamCode(Gene[] _) => bl.Call("batch_figures", reads).ValueOrThrow()!.AsArray()
    .Select(b => new object[] { (long)b!["reads"]!, (long)b["bases"]!, (double)b["quality"]!, (double)b["gc"]!, (long)b["good"]! })
    .ToList();

static bool Same(List<object[]> a, List<object[]> b) => a.Count == b.Count && a.Zip(b).All(p => p.First.Zip(p.Second).All(
    x => x.First is double d ? Math.Abs(d - (double)x.Second) <= 1e-9 * Math.Abs(d) : x.First.Equals(x.Second)));

static (double Ms, List<object[]> Answer) Timed(Func<Gene[], List<object[]>> job, Gene[] data, int runs)
{
    var answer = job(data);
    var times = new List<double>();
    for (var i = 0; i < runs; i++)
    {
        var watch = Stopwatch.StartNew();
        job(data);
        times.Add(watch.Elapsed.TotalMilliseconds);
    }
    times.Sort();
    return (times[runs / 2], answer);
}

Console.WriteLine($".NET {Environment.Version}, biolang {Session.EngineVersion}");
foreach (var n in args.Length > 0 ? args.Select(int.Parse).ToArray() : [1_000, 100_000, 1_000_000])
{
    var genes = Table(n);
    var runs = n < 1_000_000 ? 5 : 3;
    var (m, a) = Timed(ByMethods, genes, runs);
    var (c, b) = Timed(ByCode, genes, runs);
    Console.WriteLine($"table {n} methods {m:F1} ms code {c:F1} ms {(Same(a, b) ? "same answer" : "DIFFERENT ANSWERS")}");
}
var (p, x) = Timed(StreamPerRead, [], 5);
var (q, y) = Timed(StreamPerBatch, [], 5);
var (r, z) = Timed(StreamCode, [], 5);
Console.WriteLine($"streams per read {p:F1} ms per batch {q:F1} ms code {r:F1} ms {(Same(x, y) && Same(x, z) ? "same answer" : "DIFFERENT ANSWERS")}");

record Gene(string Name, string Tissue, long Count, double LengthKb);
