// What a mass spectrometer measured, from an mzML file: which spectra there
// are, what was broken into fragments, and the strongest peaks.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Formats;

[Sample("formats/mass_spectra")]
public static class MassSpectra
{
    public static void Run()
    {
        using var bl = new Session();
        var spectra = Rows(bl.ReadMzml(Repo("data", "small_spectra.mzML")));
        Console.WriteLine($"{spectra.Count} spectra, {spectra.Count(s => (int)s["ms_level"]! == 2)} of fragments");
        foreach (var s in spectra)
        {
            var mz = Numbers(s["mz"]);
            var intensity = Numbers(s["intensity"]);
            var strongest = intensity.Max();
            var at = mz[intensity.IndexOf(strongest)];
            Console.WriteLine($"{s["id"]} level {s["ms_level"]} at {Fixed((double)s["rt"]!, 1)} s, {mz.Count} peaks, "
                + $"strongest {Fixed(at, 4)} with {Fixed(strongest, 1)}");
            if ((int)s["ms_level"]! == 2)
                Console.WriteLine($"  fragments of {Fixed((double)s["precursor_mz"]!, 4)}, charge {s["precursor_charge"]}");
        }

        var tic = Rows(bl.MzmlChromatograms(Repo("data", "small_spectra.mzML")))[0];
        var points = Numbers(tic["time"]).Zip(Numbers(tic["intensity"]), (time, ions) => $"{Fixed(time, 1)}:{Fixed(ions, 0)}");
        Console.WriteLine("total ion current " + string.Join(" ", points));
    }

    static List<double> Numbers(JsonNode? list) => list!.AsArray().Select(v => (double)v!).ToList();
}
