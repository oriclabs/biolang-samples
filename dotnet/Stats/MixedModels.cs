// Repeated measurements: 24 patients seen five times, on a drug or a placebo.
// Each patient has a level and a trend of their own, which a mixed model
// separates from what the drug does.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Stats;

[Sample("stats/mixed_models")]
public static class MixedModels
{
    public static void Run()
    {
        using var bl = new Session();
        var visits = bl.ReadTsv(Repo("data", "clinic_visits.tsv"));

        // A number: the score, with a level and a slope for each patient.
        var score = bl.Lmer("score ~ arm * visit + (visit | patient)", visits);
        Show(score, 3);
        foreach (var v in Rows(score["variance_components"]))
        {
            var effect = (string)v["effect"]!;
            Console.WriteLine($"spread of {(effect == "" ? v["group"] : effect)} {Fixed((double)v["sd"]!, 3)}");
        }
        Console.WriteLine($"REML log-likelihood {Fixed((double)score["log_likelihood"]!, 3)}");

        // Yes or no: whether the patient responded.
        var response = bl.Glmer("responded ~ arm * visit + (1 | patient)", visits, "binomial");
        Show(response, 2);
        Console.WriteLine($"AIC {Fixed((double)response["aic"]!, 2)}");

        // A count: relapses since the visit before.
        var relapses = bl.Glmer("relapses ~ arm + (1 | patient)", visits, "poisson");
        Show(relapses, 2);
        Console.WriteLine($"AIC {Fixed((double)relapses["aic"]!, 2)}");
    }

    // The formula, and each term with its standard error.
    static void Show(JsonObject fit, int digits)
    {
        Console.WriteLine(fit["formula"]);
        var terms = fit["terms"]!.AsArray();
        for (var i = 0; i < terms.Count; i++)
            Console.WriteLine($"{terms[i]} {Fixed((double)fit["coefficients"]![i]!, digits)} se {Fixed((double)fit["standard_errors"]![i]!, digits)}");
    }
}
