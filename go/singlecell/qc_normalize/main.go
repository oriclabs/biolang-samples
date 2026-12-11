// Single-cell quality control and normalisation with the Go SDK, on a small
// count matrix: per-cell and per-gene QC metrics, filtering, normalize_total
// + log1p, highly variable genes (Seurat's vst) and a pseudobulk by group and
// sample. The non-zero (cell, gene, count) entries become a sparse matrix,
// cells x genes. A sparse matrix has no wire form (it would come out as a
// biolang.Opaque), so it stays in the session and the steps that take it run
// there with Eval; what they return (lists, QC tables, the pseudobulk table)
// comes out to Go, where the filters and the printing are done.
//
// Filters: cells with total counts >= 100 and percent mitochondrial < 15
// (both from the QC on all cells), then genes detected in >= 3 of the kept
// cells.
package main

import (
	"fmt"
	"log"
	"slices"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	eval := func(code string) any { return sample.Must(s.Eval(code)) }
	set := func(name string, value any) {
		if err := s.Set(name, value); err != nil {
			log.Fatal(err)
		}
	}

	genes := strs(sample.Must(s.ReadLines(sample.Path("data", "sc_genes.txt"))))
	cells := sample.Must(s.ReadTsv(sample.Path("data", "sc_cells.tsv"))).(biolang.Table).Records()
	cellNames := make([]string, len(cells))
	for i, c := range cells {
		cellNames[i] = c["cell"].(string)
	}
	var entries []map[string]any
	for _, e := range sample.Must(s.ReadTsv(sample.Path("data", "sc_counts.tsv"))).(biolang.Table).Records() {
		entries = append(entries, map[string]any{
			"row": slices.Index(cellNames, e["cell"].(string)),
			"col": slices.Index(genes, e["gene"].(string)),
			"val": e["count"],
		})
	}
	nCells, nGenes := len(cellNames), len(genes)
	set("entries", entries)
	set("genes", genes)
	set("n_cells", nCells)
	set("n_genes", nGenes)
	eval("let counts = sparse_matrix(n_cells, n_genes, entries)")

	// The sparse matrix itself.
	nonzero := eval("nnz(counts)").(int64)
	total := sample.Must(s.Sum(eval("sparse_row_sums(counts)"))).(float64)
	fmt.Printf("cells %d genes %d nonzero %d density %s total %d\n", nCells, nGenes, nonzero,
		sample.Fixed(float64(nonzero)/float64(nCells*nGenes), 4), int64(total))
	firstRow := floats(sample.Must(s.Row(eval("to_dense(counts)"), 0)))
	fmt.Printf("dense %s %s\n", cellNames[0], sample.List(ints(firstRow)))

	// Per-cell and per-gene QC on all cells. cell_qc and gene_qc give one row
	// per cell / gene, in matrix order; sparse_col_sums gives each gene's total.
	cqc := eval(`cell_qc(counts, genes, "MT-")`).(biolang.Table).Records()
	fmt.Println("cell qc: cell total genes pct_mt")
	for _, r := range cqc {
		fmt.Printf("%s %d %d %s\n", cellNames[r["cell_idx"].(int64)], int64(r["total_counts"].(float64)), r["n_genes"],
			sample.Fixed(r["pct_mito"].(float64), 4))
	}
	gqc := eval("gene_qc(counts, genes)").(biolang.Table).Records()
	geneTotals := floats(eval("sparse_col_sums(counts)"))
	fmt.Println("gene qc: gene total cells mean pct_dropout")
	for _, r := range gqc {
		j := r["gene_idx"].(int64)
		fmt.Printf("%s %d %d %s %s\n", genes[j], int64(geneTotals[j]), r["n_cells"],
			sample.Fixed(r["mean_expression"].(float64), 4), sample.Fixed(r["pct_dropout"].(float64), 4))
	}

	// Filtering: cells first, then genes counted in the kept cells.
	var keepCells, keepGenes []int64
	for _, r := range cqc {
		if r["total_counts"].(float64) >= 100 && r["pct_mito"].(float64) < 15 {
			keepCells = append(keepCells, r["cell_idx"].(int64))
		}
	}
	set("keep_cells", keepCells)
	for _, r := range eval("let by_cell = select_rows(counts, keep_cells)\ngene_qc(by_cell)").(biolang.Table).Records() {
		if r["n_cells"].(int64) >= 3 {
			keepGenes = append(keepGenes, r["gene_idx"].(int64))
		}
	}
	set("keep_genes", keepGenes)
	eval("let kept = select_cols(by_cell, keep_genes)")
	keptCells := pick(cellNames, keepCells)
	keptGenes := pick(genes, keepGenes)
	fmt.Printf("filter cells kept %d of %d removed %s\n", len(keepCells), nCells, sample.List(without(cellNames, keptCells)))
	fmt.Printf("filter genes kept %d of %d removed %s\n", len(keepGenes), nGenes, sample.List(without(genes, keptGenes)))
	fmt.Printf("filtered nonzero %v\n", eval("nnz(kept)"))

	// normalize_total to 10,000 per cell, then natural log1p.
	sums := eval("let normed = normalize_total(kept, 10000.0)\nsparse_row_sums(normed)")
	fmt.Printf("normalized row sums min %s max %s\n", sample.Fixed(sample.Must(s.Min(sums)).(float64), 4),
		sample.Fixed(sample.Must(s.Max(sums)).(float64), 4))
	logSums := floats(eval("sparse_col_sums(log1p_transform(normed))"))
	fmt.Println("log1p mean per gene")
	for j, gene := range keptGenes {
		fmt.Printf("%s %s\n", gene, sample.Fixed(logSums[j]/float64(len(keptCells)), 4))
	}

	// Highly variable genes, Seurat's vst on the filtered raw counts. The
	// selected set is printed sorted by name.
	var hvg []string
	for _, j := range eval(`highly_variable_genes(kept, 10, "vst")`).([]any) {
		hvg = append(hvg, keptGenes[j.(int64)])
	}
	fmt.Printf("hvg top 10 %s\n", sample.List(strs(sample.Must(s.Sort(hvg)))))

	// Pseudobulk: summed raw counts per group and sample. pseudobulk_aggregate
	// returns genes x groups, columns named group__sample in sorted order.
	var groups, samples []string
	for _, i := range keepCells {
		groups = append(groups, cells[i]["group"].(string))
		samples = append(samples, cells[i]["sample"].(string))
	}
	set("groups", groups)
	set("samples", samples)
	pb := eval("pseudobulk_aggregate(kept, groups, samples)")
	labels := strs(sample.Must(s.Colnames(pb)))
	shown := make([]string, len(labels))
	for i, l := range labels {
		shown[i] = strings.ReplaceAll(l, "__", "/")
	}
	fmt.Println("pseudobulk gene " + strings.Join(shown, " "))
	for j, r := range pb.(biolang.Table).Records() {
		values := make([]string, len(labels))
		for i, l := range labels {
			values[i] = fmt.Sprint(int64(r[l].(float64)))
		}
		fmt.Println(keptGenes[j] + " " + strings.Join(values, " "))
	}
}

func strs(v any) []string {
	var out []string
	for _, x := range v.([]any) {
		out = append(out, x.(string))
	}
	return out
}

func floats(v any) []float64 {
	var out []float64
	for _, x := range v.([]any) {
		out = append(out, x.(float64))
	}
	return out
}

func ints(xs []float64) []int64 {
	out := make([]int64, len(xs))
	for i, x := range xs {
		out[i] = int64(x)
	}
	return out
}

// pick returns names[i] for each index i.
func pick(names []string, indices []int64) []string {
	out := make([]string, len(indices))
	for k, i := range indices {
		out[k] = names[i]
	}
	return out
}

// without returns the names not in kept, in their order.
func without(names, kept []string) []string {
	var out []string
	for _, n := range names {
		if !slices.Contains(kept, n) {
			out = append(out, n)
		}
	}
	return out
}
