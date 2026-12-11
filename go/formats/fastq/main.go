// FASTQ quality with the Go SDK: decode one read's Phred+33 scores, mean
// quality per read, 3' quality trimming, a mean-quality filter and a file
// summary. Trimming keeps a read up to the end of the rightmost 5-base window
// whose mean quality is at least 20; trim_quality() takes the quality string
// and returns the part kept.
package main

import (
	"fmt"
	"os"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type read struct {
	id, quality string
	seq         biolang.DNA
	length      int64
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	path := sample.Path("data", "reads.fastq")
	var reads []read
	for _, r := range sample.Must(s.ReadFastq(path)).(biolang.Table).Records() {
		reads = append(reads, read{r["id"].(string), r["quality"].(string), r["seq"].(biolang.DNA), r["length"].(int64)})
	}
	fmt.Printf("reads: %d\n", len(reads))

	first := reads[0]
	scores := sample.Must(s.ParseQual(first.quality)).([]any)
	fmt.Printf("%s length: %d\n", first.id, first.length)
	fmt.Printf("%s first 10 phred: %s\n", first.id, sample.List(scores[:10]))
	mean := sample.Must(s.MeanPhred(first.quality)).(float64)
	fmt.Printf("%s mean=%s min=%v max=%v\n", first.id, sample.Fixed(mean, 4),
		sample.Must(s.MinPhred(first.quality)), sample.Must(s.MaxPhred(first.quality)))

	means := make([]float64, len(reads))
	for i, r := range reads {
		means[i] = sample.Must(s.MeanPhred(r.quality)).(float64)
	}
	fmt.Println("mean phred, first 5 reads:")
	for i := 0; i < 5; i++ {
		fmt.Printf("%s %s\n", reads[i].id, sample.Fixed(means[i], 4))
	}

	keptLengths := make([]int64, len(reads))
	var trimmed, empty, removed int64
	for i, r := range reads {
		keptLengths[i] = int64(len(sample.Must(s.TrimQuality(r.quality, 20)).(string)))
		if r.length > keptLengths[i] {
			trimmed++
		}
		if keptLengths[i] == 0 {
			empty++
		}
		removed += r.length - keptLengths[i]
	}
	fmt.Println("trim: 5-base window mean >= 20, from the 3' end")
	fmt.Printf("read005 length %d -> %d\n", reads[4].length, keptLengths[4])
	fmt.Printf("reads trimmed: %d\n", trimmed)
	fmt.Printf("reads trimmed to nothing: %d\n", empty)
	fmt.Printf("bases removed: %d\n", removed)

	var passing, passingBases int64
	for i, r := range reads {
		if means[i] >= 25 {
			passing++
			passingBases += r.length
		}
	}
	fmt.Printf("filter mean phred >= 25: %d of %d\n", passing, len(reads))
	fmt.Printf("passing bases: %d\n", passingBases)

	// fastq_stats() takes the FASTQ text, not a path.
	text := sample.Must(os.ReadFile(path))
	stats := sample.Must(s.FastqStats(string(text))).(map[string]any)
	fmt.Printf("total_bases: %v\n", stats["total_bases"])
	fmt.Printf("mean_length: %s\n", sample.Fixed(stats["mean_length"].(float64), 4))
	fmt.Printf("mean phred over all bases: %s\n", sample.Fixed(stats["mean_quality"].(float64), 4))
	fmt.Printf("mean of per-read means: %s\n", sample.Fixed(sample.Must(s.Mean(means)).(float64), 4))
}
