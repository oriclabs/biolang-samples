// Runs one sample by name: dotnet run -- sequences/basics
// Each sample is a static class with a Run() method, listed in Samples below.
using System.Reflection;

namespace BioLangSamples;

public static class Program
{
    public static int Main(string[] args)
    {
        var samples = Assembly.GetExecutingAssembly().GetTypes()
            .Select(t => (Type: t, Attr: t.GetCustomAttribute<SampleAttribute>()))
            .Where(x => x.Attr is not null)
            .ToDictionary(x => x.Attr!.Name, x => x.Type);
        if (args.Length != 1 || !samples.TryGetValue(args[0], out var type))
        {
            Console.Error.WriteLine("usage: dotnet run -- <area>/<sample> (got: " + string.Join(" | ", args) + ")");
            foreach (var name in samples.Keys.Order()) Console.Error.WriteLine("  " + name);
            return 2;
        }
        Console.Out.NewLine = "\n";
        type.GetMethod("Run", BindingFlags.Public | BindingFlags.Static)!.Invoke(null, null);
        return 0;
    }
}

/// <summary>Marks a class as the sample with this name (area/sample).</summary>
[AttributeUsage(AttributeTargets.Class)]
public sealed class SampleAttribute(string name) : Attribute
{
    public string Name { get; } = name;
}
