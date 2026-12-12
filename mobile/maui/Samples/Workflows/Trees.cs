// Ported from dotnet/Workflows/Trees.cs by mobile/tools/port_samples.py:
// Console.WriteLine writes to `printed`, which Run() returns.

// Trees with the .NET SDK: root a primate tree on its outgroup, remove a
// species, measure distances between species, then build a neighbour-joining
// tree from the cytochrome b genes and compare its groups with those of the
// first tree. The branch lengths of data/primates.nwk are ages in millions of
// years. The new root goes half way along the macaque's branch. Distances
// between the genes are Kimura's (1980), and the Robinson-Foulds distance is the
// number of groups that only one of the two trees has. The tree calls take
// Newick text, or the table of nodes that NwParse and the other tree calls
// return.
using System.Text.Json.Nodes;
using BioLang;
using static BioLangSamples.Common;

namespace BioLangSamples.Workflows;

[Sample("workflows/trees")]
public static class Trees
{
    static StringWriter printed = new();

    public static string Run()
    {
        printed = new StringWriter { NewLine = "\n" };
        using var bl = new Session();
        var primates = bl.NwParse(File.ReadAllText(Repo("data", "primates.nwk")).Trim());
        printed.WriteLine($"tips {string.Join(", ", bl.TreeLeaves(primates))}");
        printed.WriteLine($"human to gibbon {Fixed(bl.PatristicDistance(primates, "human", "gibbon"), 1)}");
        // TreeLadderize puts the smaller branch first at each node.
        var rooted = bl.TreeLadderize(bl.TreeReroot(primates, "macaque"));
        printed.WriteLine($"rooted on the macaque {bl.ToNewick(rooted)}");
        printed.WriteLine($"without the gibbon {bl.ToNewick(bl.TreePrune(rooted, "gibbon"))}");

        var genes = bl.ReadAlignment(Repo("data", "primate_cytb.fa"));
        printed.WriteLine($"genes {genes["n_seqs"]} of {genes["length"]} bases");
        // A matrix comes as {"$matrix": {nrow, ncol, data}}, row by row: the
        // first row holds the distances from the human.
        var distances = bl.DistanceMatrix(genes, new JsonObject { ["model"] = "k80" })!;
        var names = genes["names"]!.AsArray();
        for (var i = 1; i < names.Count; i++)
            printed.WriteLine($"human to {names[i]} {Fixed((double)distances["$matrix"]!["data"]![i]!, 4)}");
        var joined = bl.NeighborJoining(distances);
        rooted = bl.TreeLadderize(bl.TreeReroot(joined, "macaque"));
        printed.WriteLine($"neighbour joining {bl.ToNewick(rooted)}");

        var trees = new[]
        {
            (Name: "the primate tree", Tree: (JsonNode)primates),
            (Name: "human beside gorilla", Tree: "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));"),
        };
        foreach (var (name, tree) in trees)
        {
            var rf = bl.RobinsonFoulds(joined, tree);
            printed.WriteLine($"groups shared with {name} {rf["shared"]} Robinson-Foulds {rf["distance"]}");
        }
        return printed.ToString();
    }
}
