// Provenance and checkpoints with the Go SDK, which only BioLang has:
// with_provenance wraps a value with a record of where it came from,
// provenance reads that record back, provenance_chain follows the parent
// links, and checkpoint / resume_checkpoint save a value under a name and
// fetch it again. A wrapped value is a plain map ("__value",
// "__provenance") in Go, so it can be passed back as another step's parent.
//
// Only deterministic things are printed: with_provenance stamps each record
// with the current time, so the sample checks the timestamp's form, not its
// value. checkpoint writes ~/.biolang/checkpoints/<name>.json.
package main

import (
	"fmt"
	"reflect"
	"slices"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

type record = map[string]any

// show prints a value as the samples do: lists as [a, b, c], nil as nil.
func show(v any) string {
	switch x := v.(type) {
	case []any:
		return sample.List(x)
	case nil:
		return "nil"
	default:
		return fmt.Sprint(x)
	}
}

func sortedKeys(r record) []string {
	var keys []string
	for k := range r {
		keys = append(keys, k)
	}
	slices.Sort(keys)
	return keys
}

func operations(chain any) []string {
	var ops []string
	for _, p := range chain.([]any) {
		ops = append(ops, p.(record)["operation"].(string))
	}
	return ops
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	m := func(v any, err error) any { return sample.Must(v, err) }

	counts := []int{12, 7, 30, 5, 18}

	// Three steps, each wrapping its result and pointing at the step before.
	loaded := m(s.WithProvenance(counts, record{"operation": "load", "source": "inline list"})).(record)
	var keptValues []int64
	for _, x := range loaded["__value"].([]any) {
		if x.(int64) >= 10 {
			keptValues = append(keptValues, x.(int64))
		}
	}
	kept := m(s.WithProvenance(keptValues, record{"operation": "filter", "rule": "x >= 10", "parent": loaded})).(record)
	total := m(s.WithProvenance(m(s.Sum(kept["__value"])), record{"operation": "sum", "parent": kept})).(record)

	fmt.Printf("wrapped keys %s\n", sample.List(sortedKeys(total)))
	fmt.Printf("values load %s filter %s sum %v\n", show(loaded["__value"]), show(kept["__value"]), total["__value"])

	meta := m(s.Provenance(total)).(record)
	metaKeys := slices.DeleteFunc(sortedKeys(meta), func(k string) bool { return k == "parent" })
	fmt.Printf("provenance keys %s operation %v\n", sample.List(metaKeys), meta["operation"])
	rfc3339 := `^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$`
	fmt.Printf("provenance timestamp is RFC 3339 %v\n", m(s.RegexMatch(meta["timestamp"], rfc3339)))
	fmt.Printf("provenance filter rule %v source %v\n", m(s.Provenance(kept)).(record)["rule"], m(s.Provenance(loaded)).(record)["source"])

	// The chain runs from the last step back to the first.
	chain := m(s.ProvenanceChain(total))
	fmt.Printf("chain length %d operations %s\n", len(chain.([]any)), sample.List(operations(chain)))
	fmt.Printf("chain from filter %s\n", sample.List(operations(m(s.ProvenanceChain(kept)))))

	// A string as the metadata is taken as the operation's name.
	scaled := m(s.Provenance(m(s.WithProvenance(2.5, "scale")))).(record)
	fmt.Printf("string meta keys %s operation %v\n", sample.List(sortedKeys(scaled)), scaled["operation"])

	// Values without provenance: nil comes back as nil.
	fmt.Printf("provenance of a plain list %s of a string %s\n", show(m(s.Provenance(counts))), show(m(s.Provenance("text"))))
	fmt.Printf("chain of a plain list %s\n", show(m(s.ProvenanceChain(counts))))

	// Checkpoints: checkpoint returns its value unchanged; resume_checkpoint
	// gives back what was saved under the name (its printed text), and nil
	// for a name never saved.
	summary := record{"genes": []any{"TP53", "BRCA1"}, "kept": int64(len(keptValues)), "total": total["__value"]}
	saved := m(s.Checkpoint("biolang_samples_core_provenance", summary))
	fmt.Printf("checkpoint returns its value %v\n", reflect.DeepEqual(saved, summary))
	resumed := m(s.ResumeCheckpoint("biolang_samples_core_provenance"))
	fmt.Printf("resume_checkpoint text %v\n", m(s.Str(resumed)))
	fmt.Printf("resume_checkpoint same text as saved %v\n", m(s.Str(resumed)) == m(s.Str(summary)))
	fmt.Printf("resume_checkpoint never saved %s\n", show(m(s.ResumeCheckpoint("biolang_samples_core_provenance_never_saved"))))
}
