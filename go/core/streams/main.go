// Streams with the Go SDK: read a FASTQ file record by record instead of
// loading it. fastq() returns a lazy stream, which has no wire form (it would
// come out as a biolang.Opaque): it stays in the session, and each step that
// pulls records runs there with Eval. Only the results (ids, batch
// summaries, totals) come out to Go.
// Per read: mean quality = mean Phred score, GC = gc_content (a fraction).
package main

import (
	"fmt"
	"log"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	eval := func(code string) any { return sample.Must(s.Eval(code)) }
	if err := s.Set("path", sample.Path("data", "many_reads.fastq")); err != nil {
		log.Fatal(err)
	}

	// Take a few records; the stream remembers where it stopped.
	eval("let reads = fastq(path)")
	fmt.Printf("first 3 %s\n", sample.List(eval("stream_take(reads, 3) |> map(|r| r.id)").([]any)))
	fmt.Printf("next 2 %s\n", sample.List(eval("stream_take(reads, 2) |> map(|r| r.id)").([]any)))

	// The last two reads: skip past the rest without keeping them.
	fmt.Printf("last 2 %s\n", sample.List(eval("fastq(path) |> stream_skip(19998) |> stream_take(2) |> map(|r| r.id)").([]any)))

	// Batches of 5000 reads, one batch in memory at a time.
	batches := eval(`
		stream_batch(fastq(path), 5000, |batch| {
		    reads: len(batch),
		    quality: batch |> map(|r| mean_phred(r.quality)) |> mean(),
		    gc: batch |> map(|r| gc_content(r.seq)) |> mean()
		})`).([]any)
	for i, item := range batches {
		b := item.(map[string]any)
		fmt.Printf("batch %d reads %v mean_quality %s mean_gc %s\n", i+1, b["reads"], sample.Fixed(b["quality"].(float64), 4), sample.Fixed(b["gc"].(float64), 4))
	}

	// One pass over the whole file, keeping running totals only.
	totals := eval(`
		fastq(path) |> reduce({reads: 0, bases: 0, quality: 0.0, gc: 0.0, good: 0}, |t, r| {
		    let q = mean_phred(r.quality)
		    {
		        reads: t.reads + 1,
		        bases: t.bases + r.length,
		        quality: t.quality + q,
		        gc: t.gc + gc_content(r.seq),
		        good: t.good + if q >= 32.0 { 1 } else { 0 }
		    }
		})`).(map[string]any)
	reads := float64(totals["reads"].(int64))
	fmt.Printf("total reads %v bases %v\n", totals["reads"], totals["bases"])
	fmt.Printf("mean_quality %s mean_gc %s\n", sample.Fixed(totals["quality"].(float64)/reads, 4), sample.Fixed(totals["gc"].(float64)/reads, 4))
	fmt.Printf("reads with mean quality >= 32: %v\n", totals["good"])
}
