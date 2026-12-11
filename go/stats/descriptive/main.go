// Descriptive statistics with the Go SDK, on a []float64 of log2 expression
// values. Variance and sd divide by n - 1; quantiles are R type 7; mad is
// scaled by 1.4826; the trimmed mean drops 10% from each end; skewness and
// excess kurtosis are the bias-adjusted type 2 estimators.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	x := []float64{7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95}

	_, s := sample.Open()
	defer s.Close()
	f := func(v any, err error) string { return sample.Fixed(sample.Must(v, err).(float64), 4) }

	fmt.Printf("n %d\n", len(x))
	fmt.Printf("mean %s\n", f(s.Mean(x)))
	fmt.Printf("median %s\n", f(s.Median(x)))
	fmt.Printf("sd %s\n", f(s.Stdev(x)))
	fmt.Printf("variance %s\n", f(s.Variance(x)))
	fmt.Printf("min %s max %s\n", f(s.Min(x)), f(s.Max(x)))
	for _, q := range []float64{0.1, 0.25, 0.75, 0.9} {
		fmt.Printf("quantile %s %s\n", sample.Fixed(q, 2), f(s.Quantile(x, q)))
	}
	fmt.Printf("iqr %s\n", f(s.Iqr(x)))
	fmt.Printf("mad %s\n", f(s.Mad(x)))
	fmt.Printf("trimmed_mean 0.1 %s\n", f(s.TrimmedMean(x, 0.1)))
	fmt.Printf("skewness %s\n", f(s.Skewness(x)))
	fmt.Printf("kurtosis %s\n", f(s.Kurtosis(x)))

	// summary collects the usual numbers in one record.
	sm := sample.Must(s.Summary(x)).(map[string]any)
	g := func(key string) string { return sample.Fixed(sm[key].(float64), 4) }
	fmt.Printf("summary count %v min %s median %s mean %s max %s sd %s\n", sm["count"], g("min"), g("median"), g("mean"), g("max"), g("sd"))
}
