// Ported from dotnet/Workflows/Structures.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Protein structures with the .NET SDK: the backbone angles, disulfide bonds,
// contacts and surface of crambin, and how closely two crystal structures of it
// agree. 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13
// residues of an mmCIF file. Where 3NIR has two positions for an atom, the one
// labelled A is used. A helix is counted as residues with phi and psi within 30
// degrees of -60 and -45. The surface is what a 1.4 Angstrom probe can touch
// (Shrake and Rupley, 960 points an atom).
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/structures")]
public static class Structures
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var atoms = bl.ReadStructure(Repo("data", "crambin_1crn.pdb"));
        var alphas = Named(atoms, "CA");
        printed.WriteLine($"1CRN {alphas.RowCount} residues {atoms.RowCount} atoms");

        var angles = Rows(bl.TorsionAngles(atoms));
        printed.WriteLine("residue phi psi");
        foreach (var r in angles.Take(8))
            printed.WriteLine($"{r["resname"]}{r["resseq"]} {Show(Angle(r["phi"]))} {Show(Angle(r["psi"]))}");
        var helix = angles.Count(r => Math.Abs(Angle(r["phi"]) + 60) <= 30 && Math.Abs(Angle(r["psi"]) + 45) <= 30);
        printed.WriteLine($"residues with helix angles {helix}");

        // ContactMap gives each pair as two positions in the table, from 0.
        var sulfurs = Named(atoms, "SG");
        var residue = sulfurs.Column("resseq");
        foreach (var bond in Rows(bl.ContactMap(sulfurs, 2.5)))
            printed.WriteLine($"disulfide {residue[(int)bond["i"]!]}-{residue[(int)bond["j"]!]} {Fixed((double)bond["distance"]!, 2)}");
        var contacts = Rows(bl.ContactMap(alphas, 8.0)).Count(c => (int)c["j"]! - (int)c["i"]! >= 4);
        printed.WriteLine($"CA pairs within 8 Angstrom, 4 or more residues apart {contacts}");

        var surface = Rows(bl.SolventAccessibility(atoms));
        foreach (var r in surface.OrderByDescending(r => (double)r["sasa"]!).Take(3))
            printed.WriteLine($"exposed {r["resname"]}{r["resseq"]} {Fixed((double)r["sasa"]!, 1)}");
        printed.WriteLine($"residues with no surface {surface.Count(r => (double)r["sasa"]! == 0)}");

        var finer = Named(bl.ReadStructure(Repo("data", "crambin_3nir_part.cif")), "CA");
        var fit = bl.Superpose(alphas, finer, new JsonObject { ["pair"] = "residue" });
        printed.WriteLine($"1CRN on 3NIR {fit["pairs"]} CA atoms RMSD {Fixed((double)fit["rmsd"]!, 3)}");
        return printed.ToString();
    }

    // The atoms of one name, such as CA, as a table to give back to BioLang.
    static Table Named(Table atoms, string name)
    {
        var names = atoms.Column("atom");
        return new Table(atoms.Columns, atoms.Rows.Where((_, i) => (string)names[i]! == name).Select(row => row.ToArray()));
    }

    // The first residue has no phi: that is NaN, which comes as {"$float": "NaN"}.
    static double Angle(JsonNode? x) => x is JsonValue v ? (double)v : double.NaN;

    static string Show(double angle) => double.IsNaN(angle) ? "NA" : Fixed(angle, 1);
}
