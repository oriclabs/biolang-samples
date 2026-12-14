// Patterns that are not written out in a sequence: a binding site, the states
// behind a series, and which letters of related proteins belong together.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Sequences;

[Sample("sequences/hidden_patterns")]
public static class HiddenPatterns
{
    public static void Run()
    {
        using var bl = new Session();

        // A site is known from six examples; where else does it look like that?
        string[] sites = ["TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT"];
        var profile = bl.Pwm(Wire.From(sites));
        foreach (var hit in bl.PwmScan("GCTATAATGCGTACGATAATCCTACTATAGTT", profile, 2.0)!.AsArray())
            Console.WriteLine($"site at {(int)hit!["pos"]! + 1} score {Fixed((double)hit["score"]!, 4)}");

        // A casino changes between a fair die and a loaded one (Durbin et al. 1998).
        JsonObject Die(double other, double six) =>
            new() { ["1"] = other, ["2"] = other, ["3"] = other, ["4"] = other, ["5"] = other, ["6"] = six };
        var casino = new JsonObject
        {
            ["states"] = new JsonArray("fair", "loaded"),
            ["symbols"] = new JsonArray("1", "2", "3", "4", "5", "6"),
            ["initial"] = new JsonObject { ["fair"] = 0.5, ["loaded"] = 0.5 },
            ["transition"] = new JsonObject
            {
                ["fair"] = new JsonObject { ["fair"] = 0.95, ["loaded"] = 0.05 },
                ["loaded"] = new JsonObject { ["fair"] = 0.1, ["loaded"] = 0.9 },
            },
            ["emission"] = new JsonObject { ["fair"] = Die(1.0 / 6, 1.0 / 6), ["loaded"] = Die(0.1, 0.5) },
        };
        var rolls = "315116246446644245311321631164152133625144543631656626566666651166453132651245636664631636663162326455236266666625151631";
        Console.WriteLine("rolls " + rolls);
        var states = bl.Viterbi(rolls, casino).Select(state => (string)state! == "fair" ? "F" : "L");
        Console.WriteLine("state " + string.Concat(states));

        // The same dice learnt from the rolls, in five rounds.
        var learnt = bl.HmmBaumWelch(rolls, casino, 5);
        string Learnt(string part, string state, string key) => Fixed((double)learnt[part]![state]![key]!, 4);
        Console.WriteLine($"a six from the loaded die {Learnt("emission", "loaded", "6")}, from the fair one {Learnt("emission", "fair", "6")}");
        Console.WriteLine($"stays loaded {Learnt("transition", "loaded", "loaded")}, stays fair {Learnt("transition", "fair", "fair")}");

        // The first 30 letters of haemoglobin alpha in four versions, two of them a letter short.
        string[] family = ["MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL", "MVLSAADKTNVKAAWSKVGGHAGEYGEAL", "MVLSANDKSNVKAAWGKVGNHAGEYGEAL"];
        foreach (var row in bl.Msa(Wire.From(family))["sequences"]!.AsArray()) Console.WriteLine(row);
    }
}
