// The small builtins with the Go SDK, one or two lines each: strings,
// regular expressions, hashes, base64, dates, JSON, records, type checks,
// maths, lists, sets, genomic coordinate systems and ICD-10 codes.
// Each is a method of *Session; the few that take a lambda (map, filter,
// reduce, sort_by) run as BioLang code with Eval. Dates are fixed.
package main

import (
	"fmt"
	"log"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type record = map[string]any

// show prints a value as the samples do: lists as [a, b, c], strings bare.
func show(v any) string {
	switch x := v.(type) {
	case []any:
		texts := make([]string, len(x))
		for i, item := range x {
			texts[i] = show(item)
		}
		return sample.List(texts)
	case nil:
		return "nil"
	default:
		return fmt.Sprint(x)
	}
}

func kind(s *biolang.Session, v any) string {
	checks := []struct {
		name  string
		check func(any) (any, error)
	}{
		{"bool", s.IsBool}, {"int", s.IsInt}, {"float", s.IsFloat}, {"str", s.IsStr},
		{"nil", s.IsNil}, {"list", s.IsList}, {"record", s.IsRecord},
	}
	for _, c := range checks {
		if sample.Must(c.check(v)).(bool) {
			return c.name
		}
	}
	return "other"
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	m := func(v any, err error) any { return sample.Must(v, err) }
	f := func(v any, err error) string { return sample.Fixed(sample.Must(v, err).(float64), 4) }
	eval := func(code string) any { return sample.Must(s.Eval(code)) }

	// Strings
	fmt.Printf("upper %v\n", m(s.Upper(m(s.Trim("  brca1 exon 11  ")))))
	fmt.Printf("pad %v %v\n", m(s.PadLeft("42", 6, "0")), m(s.PadRight("ab", 5, ".")))
	fmt.Printf("replace %v\n", m(s.StrReplace("chr1:100:200", ":", "_")))
	fmt.Printf("split %s\n", show(m(s.Split("chr1:100-200", ":"))))
	fmt.Printf("substr %v\n", m(s.Substr("ATGCGTAC", 2, 3)))

	// Regular expressions
	region := "^chr[0-9XY]+:[0-9]+-[0-9]+$"
	fmt.Printf("regex match %v %v\n", m(s.RegexMatch("chr12:1500-2600", region)), m(s.RegexMatch("chr12:1500", region)))
	fmt.Printf("regex find_all %s\n", show(m(s.RegexFindAll("rs123 and rs4567, rs89", "rs[0-9]+"))))
	fmt.Printf("regex replace %v\n", m(s.RegexReplace("a1b22c333", "[0-9]+", "#")))
	parts := m(s.RegexCaptures("chr12:1500-2600", "^(chr[0-9XY]+):([0-9]+)-([0-9]+)$")).([]any)
	fmt.Printf("regex captures %v %v %v\n", parts[1], parts[2], parts[3])

	// Hashes and base64 of the UTF-8 bytes of a string
	fmt.Printf("md5 %v\n", m(s.Md5("ACGTACGT")))
	fmt.Printf("sha256 %v\n", m(s.Sha256("ACGTACGT")))
	fmt.Printf("base64 %v %v\n", m(s.Base64Encode("BioLang")), m(s.Base64Decode("QmlvTGFuZw==")))

	// Dates
	day := m(s.DateParse("11/03/2026", "%d/%m/%Y"))
	later := m(s.DateAdd(day, 30, "days"))
	fmt.Printf("date %v plus 30 days %v\n", m(s.DateFormat(day, "%Y-%m-%d")), m(s.DateFormat(later, "%Y-%m-%d")))
	fmt.Printf("date days to 2026-12-25 %v\n", m(s.DateDiff("2026-12-25", day, "days")))
	fmt.Printf("date weekday %v format %v\n", m(s.Weekday(day)), m(s.DateFormat(day, "%d %B %Y")))

	// JSON
	text := `{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}`
	parsed := m(s.JsonParse(text)).(record)
	fmt.Printf("json keys %s\n", show(m(s.Sort(m(s.Keys(parsed))))))
	fmt.Printf("json gene %v exons %s score %s ok %v\n", parsed["gene"], show(parsed["exons"]), sample.Fixed(parsed["score"].(float64), 4), parsed["ok"])
	// A Go map has no order; the SDK sends its keys sorted, as encoding/json does.
	fmt.Println(m(s.JsonStringify(record{"chrom": "chr17", "gene": "TP53", "start": 7668402})))

	// Records
	gene := record{"gene": "TP53", "chrom": "chr17"}
	placed := m(s.Merge(gene, record{"chrom": "17", "start": 7668402})).(record)
	fmt.Printf("record merge %s chrom %v start %v\n", show(m(s.Sort(m(s.Keys(placed))))), placed["chrom"], placed["start"])
	fmt.Printf("record has_key gene %v start %v\n", m(s.HasKey(gene, "gene")), m(s.HasKey(gene, "start")))

	// Type checks
	var kinds []string
	for _, v := range []any{42, 4.2, "x", true, nil, []int{1}, record{"a": 1}} {
		kinds = append(kinds, kind(s, v))
	}
	fmt.Printf("types %s\n", sample.List(kinds))

	// Maths
	fmt.Printf("math floor %v ceil %v floor %v ceil %v\n", m(s.Floor(2.7)), m(s.Ceil(2.1)), m(s.Floor(-2.5)), m(s.Ceil(-2.5)))
	fmt.Printf("math log %s log10 %s log2 %s exp %s sqrt %s\n", f(s.Log(10.0)), f(s.Log10(1000.0)), f(s.Log2(8.0)), f(s.Exp(1.0)), f(s.Sqrt(2.0)))
	fmt.Printf("math round %s %s %s\n", sample.Fixed(m(s.Round(3.14159, 2)).(float64), 2),
		sample.Fixed(m(s.Round(-2.71828, 1)).(float64), 1), sample.Fixed(m(s.Round(1234.5678, 2)).(float64), 2))

	// Lists and higher-order functions
	if err := s.Set("xs", []int{5, 3, 8, 1, 9, 2}); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("list map %s filter %s reduce %v\n", show(eval("xs |> map(|x| x * 2)")), show(eval("xs |> filter(|x| x % 2 == 1)")), eval("xs |> reduce(0, |a, b| a + b)"))
	letters := []string{"a", "b", "c"}
	fmt.Printf("list zip %s enumerate %s\n", show(m(s.Zip(letters, []int{1, 2, 3}))), show(m(s.Enumerate(letters))))
	fmt.Printf("list flatten %s unique %s\n", show(m(s.Flatten([][]int{{1, 2}, {3}, {}, {4, 5}}))), show(m(s.Unique([]int{3, 1, 3, 2, 1}))))
	if err := s.Set("fruit", []string{"kiwi", "fig", "banana"}); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("list sort %s sort_by length %s\n", show(m(s.Sort(eval("xs")))), show(eval("fruit |> sort_by(|s| len(s))")))

	// Sets, printed sorted: a set has no order. collect() makes a set a list.
	a := m(s.SetBuiltin([]string{"TP53", "BRCA1", "EGFR"}))
	b := m(s.SetBuiltin([]string{"EGFR", "MYC", "TP53"}))
	sorted := func(set any, err error) string { return show(m(s.Sort(m(s.Collect(sample.Must(set, err)))))) }
	fmt.Printf("set union %s intersection %s difference %s\n", sorted(s.Union(a, b)), sorted(s.Intersection(a, b)), sorted(s.Difference(a, b)))

	// Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
	bed := m(s.CoordConvert(m(s.CoordGff(record{"chrom": "chr1", "start": 1001, "end": 2000})), "bed")).(record)
	gff := m(s.CoordConvert(m(s.CoordBed(record{"chrom": "chr1", "start": 1000, "end": 2000})), "gff")).(record)
	site := m(s.CoordConvert(m(s.CoordVcf(record{"chrom": "chr1", "pos": 1001})), "bed")).(record)
	fmt.Printf("coord gff 1001-2000 to bed %v-%v\n", bed["start"], bed["end"])
	fmt.Printf("coord bed 1000-2000 to gff %v-%v\n", gff["start"], gff["end"])
	fmt.Printf("coord vcf pos 1001 to bed %v-%v\n", site["start"], site["end"])

	// ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
	for _, code := range []string{"E11.9", "I21.0", "J45.9", "Z00.0"} {
		chapter := m(s.IcdChapter(code)).(record)
		fmt.Printf("icd %s chapter %v %v\n", code, chapter["chapter"], chapter["roman"])
	}
	fmt.Printf("icd normalize e119 %v\n", m(s.IcdNormalize("e119")))
}
