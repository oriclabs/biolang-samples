// Streams with the Go SDK: read a FASTQ file record by record instead of
// loading it. fastq() returns a lazy stream, which stays in the session: Go
// gets a handle to it (a biolang.Opaque) and pulls records with StreamTake.
// Each step reads only the records it needs.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
// The single pass at the end can be faster in BioLang code: see "SDK methods
// or BioLang code?" in the README, and core/biolang_code.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

// ids lists the ids of some records.
func ids(records []any) string {
	out := make([]string, len(records))
	for i, r := range records {
		out[i] = r.(map[string]any)["id"].(string)
	}
	return sample.List(out)
}

// meanPhred is the mean Phred score of a read's quality string.
func meanPhred(quality string) float64 {
	sum := 0
	for _, c := range quality {
		sum += int(c) - 33
	}
	return float64(sum) / float64(len(quality))
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	path := sample.Path("data", "many_reads.fastq")

	// Take a few records; the stream remembers where it stopped.
	reads := sample.Must(s.Fastq(path))
	fmt.Printf("first 3 %s\n", ids(sample.Must(s.StreamTake(reads, 3))))
	fmt.Printf("next 2 %s\n", ids(sample.Must(s.StreamTake(reads, 2))))

	// The last two reads: skip past the rest without keeping them.
	rest := sample.Must(s.StreamSkip(sample.Must(s.Fastq(path)), 19998))
	fmt.Printf("last 2 %s\n", ids(sample.Must(s.StreamTake(rest, 2))))

	// One pass over the whole file in batches of 5000 reads, one batch in memory
	// at a time. qc_report() takes a whole batch in one call; the running totals,
	// and the mean Phred score of each read (a character's code less 33), are
	// worked out here.
	stream := sample.Must(s.Fastq(path))
	var number, count, good int
	var bases int64
	var quality, gc float64
	for {
		batch := sample.Must(s.StreamTake(stream, 5000))
		if len(batch) == 0 {
			break
		}
		qc := sample.Must(s.QcReport(batch))
		meanQuality, meanGc := qc["mean_quality"].(float64), qc["gc_mean"].(float64)
		number++
		fmt.Printf("batch %d reads %d mean_quality %s mean_gc %s\n", number, len(batch), sample.Fixed(meanQuality, 4), sample.Fixed(meanGc, 4))
		count += len(batch)
		bases += qc["total_bases"].(int64)
		quality += meanQuality * float64(len(batch))
		gc += meanGc * float64(len(batch))
		for _, r := range batch {
			if meanPhred(r.(map[string]any)["quality"].(string)) >= 32.0 {
				good++
			}
		}
	}
	fmt.Printf("total reads %d bases %d\n", count, bases)
	fmt.Printf("mean_quality %s mean_gc %s\n", sample.Fixed(quality/float64(count), 4), sample.Fixed(gc/float64(count), 4))
	fmt.Printf("reads with mean quality >= 32: %d\n", good)
}
