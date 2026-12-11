using System.Globalization;
using System.Text.RegularExpressions;

namespace BioLangSamples;

/// <summary>
/// The comparison tools/run_samples.py makes, in C#: outputs are compared line
/// by line; the text must be the same, and numbers may differ within rounding
/// (3, 3.0 and 3.000 are equal; 0.1235 and 0.123457 are equal; so are values
/// within one part in a million). Whole numbers must be equal.
/// </summary>
public static partial class Comparer
{
    /// <summary>Same is false on any difference beyond rounding; Worst is the largest numeric
    /// difference allowed (null when the texts are identical), and Where shows it.</summary>
    public sealed record Comparison(bool Same, double? Worst = null, string? Where = null, string? FirstDifference = null);

    // A number standing on its own: not part of a name such as chr1, rs12 or read001.
    [GeneratedRegex(@"(?<![A-Za-z_\d.])[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?(?![A-Za-z_\d])")]
    private static partial Regex Number();

    /// <summary>Half a unit in the last printed place: 0.1235 -> 0.00005, 3 -> 0.5.</summary>
    public static double HalfUnit(string token)
    {
        var lower = token.ToLowerInvariant();
        var at = lower.IndexOf('e');
        var mantissa = at < 0 ? lower : lower[..at];
        var exp = at < 0 ? 0 : int.Parse(lower[(at + 1)..], CultureInfo.InvariantCulture);
        var dot = mantissa.IndexOf('.');
        var decimals = dot < 0 ? 0 : mantissa.Length - dot - 1;
        return 0.5 * Math.Pow(10.0, exp - decimals);
    }

    static string[] Lines(string text) =>
        text.Replace("\r\n", "\n").TrimEnd('\n').Split('\n').Select(l => l.TrimEnd()).ToArray();

    public static Comparison Compare(string want, string got)
    {
        var a = Lines(want);
        var b = Lines(got);
        string DiffAt(int i) => $"line {i + 1}: {(i < a.Length ? a[i] : "(none)")} | {(i < b.Length ? b[i] : "(none)")}";
        if (a.Length != b.Length)
        {
            var i = 0;
            while (i < a.Length && i < b.Length && a[i] == b[i]) i++;
            return new(false, FirstDifference: $"{a.Length} lines expected, {b.Length} printed; {DiffAt(i)}");
        }
        var identical = true;
        var worst = 0.0;
        var where = "";
        for (var i = 0; i < a.Length; i++)
        {
            string x = a[i], y = b[i];
            if (x == y) continue;
            identical = false;
            if (Number().Replace(x, "#") != Number().Replace(y, "#")) return new(false, FirstDifference: DiffAt(i));
            var ps = Number().Matches(x).Select(m => m.Value).ToList();
            var qs = Number().Matches(y).Select(m => m.Value).ToList();
            for (var k = 0; k < ps.Count && k < qs.Count; k++)
            {
                string p = ps[k], q = qs[k];
                double fp = double.Parse(p, CultureInfo.InvariantCulture), fq = double.Parse(q, CultureInfo.InvariantCulture);
                if (fp == fq) continue;
                var places = new[] { p, q }.Where(t => t.IndexOfAny(['.', 'e', 'E']) >= 0).Select(HalfUnit).ToList();
                if (places.Count == 0) return new(false, FirstDifference: DiffAt(i));
                var allowed = places.Append(1e-6 * Math.Max(Math.Abs(fp), Math.Abs(fq))).Append(1e-12).Max() * (1 + 1e-9);
                var d = Math.Abs(fp - fq);
                if (d > allowed) return new(false, FirstDifference: DiffAt(i));
                if (d >= worst) { worst = d; where = $"{p} vs {q}"; }
            }
        }
        if (identical) return new(true);
        return new(true, worst, where == "" ? "same numbers, written differently" : where);
    }
}
