// Matrices and multivariate methods with the Go SDK: transpose, product,
// determinant, inverse and a linear solve; PCA; k-means; a sparse matrix.
// Matrices are biolang.Matrix both ways (row-major data).
// PCA centres each column and does not scale it; a component's sign is
// arbitrary, so each is flipped to make its largest absolute loading
// positive. k-means clusters are numbered by their centroid.
package main

import (
	"fmt"
	"log"
	"math"
	"slices"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// matrix builds a biolang.Matrix from rows.
func matrix(rows [][]float64) biolang.Matrix {
	m := biolang.Matrix{NRow: len(rows), NCol: len(rows[0])}
	for _, r := range rows {
		m.Data = append(m.Data, r...)
	}
	return m
}

func row(xs []float64) string {
	texts := make([]string, len(xs))
	for i, x := range xs {
		texts[i] = sample.Fixed(x, 4)
	}
	return strings.Join(texts, " ")
}

func floats(list any) []float64 {
	var out []float64
	for _, v := range list.([]any) {
		out = append(out, v.(float64))
	}
	return out
}

func printMatrix(label string, value any) {
	m := value.(biolang.Matrix)
	fmt.Printf("%s %dx%d\n", label, m.NRow, m.NCol)
	for i := 0; i < m.NRow; i++ {
		fmt.Println(row(m.Data[i*m.NCol : (i+1)*m.NCol]))
	}
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	a := matrix([][]float64{{2.0, 1.0, 0.5}, {1.0, 3.0, 1.0}, {0.5, 1.0, 4.0}})
	b := matrix([][]float64{{1.0, 2.0}, {0.0, 1.0}, {3.0, -1.0}})
	printMatrix("transpose(b)", sample.Must(s.Transpose(b)))
	printMatrix("product(a, b)", sample.Must(s.MatMul(a, b)))
	fmt.Printf("det(a) %s\n", sample.Fixed(sample.Must(s.Determinant(a)).(float64), 4))
	fmt.Printf("trace(a) %s\n", sample.Fixed(sample.Must(s.Trace(a)).(float64), 4))
	printMatrix("inverse(a)", sample.Must(s.Inverse(a)))
	fmt.Printf("solve(a, [1, 2, 3]) %s\n", row(floats(sample.Must(s.Solve(a, []float64{1.0, 2.0, 3.0})))))

	// Six samples (rows) by three genes (columns).
	expr := matrix([][]float64{
		{2.5, 2.4, 1.0},
		{0.5, 0.7, 2.1},
		{2.2, 2.9, 0.8},
		{1.9, 2.2, 1.5},
		{3.1, 3.0, 0.4},
		{2.3, 2.7, 1.1},
	})
	pc := sample.Must(s.Pca(expr, 2)).(map[string]any)
	fmt.Printf("pca explained_variance_ratio %s\n", row(floats(pc["explained_variance_ratio"])))
	// components: one row of loadings per component; transformed: sample scores.
	components := pc["components"].(biolang.Matrix)
	signs := make([]float64, 2)
	for k := range signs {
		loadings := components.Data[k*components.NCol : (k+1)*components.NCol]
		largest := 0 // the index of the largest absolute loading
		for j, v := range loadings {
			if math.Abs(v) > math.Abs(loadings[largest]) {
				largest = j
			}
		}
		signs[k] = 1.0
		if loadings[largest] < 0 {
			signs[k] = -1.0
		}
	}
	for k := range signs {
		var flipped []float64
		for j := 0; j < components.NCol; j++ {
			flipped = append(flipped, components.At(k, j)*signs[k])
		}
		fmt.Printf("PC%d loadings %s\n", k+1, row(flipped))
	}
	scores := pc["transformed"].(biolang.Matrix)
	for i := 0; i < scores.NRow; i++ {
		fmt.Printf("sample %d scores %s\n", i+1, row([]float64{scores.At(i, 0) * signs[0], scores.At(i, 1) * signs[1]}))
	}

	points := [][]float64{{1.0, 1.2}, {0.8, 1.5}, {1.3, 0.9}, {1.1, 1.1}, {5.0, 5.2}, {5.4, 4.8}, {4.7, 5.1}, {5.2, 5.5}}
	km := sample.Must(s.Kmeans(points, 2)).(map[string]any)
	centroids := km["centroids"].(biolang.Table).Records()
	var clusters []int
	for _, c := range km["clusters"].([]any) {
		clusters = append(clusters, int(c.(int64)))
	}
	// Number the clusters 1, 2 in order of the centroid's first coordinate.
	order := []int{0, 1}
	sort.Slice(order, func(i, j int) bool {
		return centroids[order[i]]["dim_1"].(float64) < centroids[order[j]]["dim_1"].(float64)
	})
	for rank, c := range order {
		size := 0
		for _, x := range clusters {
			if x == c {
				size++
			}
		}
		fmt.Printf("kmeans cluster %d size %d centroid %s\n", rank+1, size, row([]float64{centroids[c]["dim_1"].(float64), centroids[c]["dim_2"].(float64)}))
	}
	var assignments []string
	for _, c := range clusters {
		assignments = append(assignments, fmt.Sprint(slices.Index(order, c)+1))
	}
	fmt.Printf("kmeans assignments %s\n", strings.Join(assignments, " "))
	fmt.Printf("kmeans within_ss %s\n", sample.Fixed(km["inertia"].(float64), 4))

	// A 3x4 sparse matrix from (row, col, value) entries, counted from 0.
	// The sparse matrix itself has no wire form, so it stays in the session.
	entries := []map[string]any{
		{"row": 0, "col": 1, "val": 5.0},
		{"row": 1, "col": 0, "val": 1.5},
		{"row": 2, "col": 0, "val": 4.0},
		{"row": 2, "col": 3, "val": 2.0},
	}
	if err := s.Set("entries", entries); err != nil {
		log.Fatal(err)
	}
	sparse := sample.Must(s.Eval(`
		let s = sparse_matrix(3, 4, entries)
		{nnz: nnz(s), row_sums: sparse_row_sums(s), col_sums: sparse_col_sums(s), dense: to_dense(s)}`)).(map[string]any)
	fmt.Printf("sparse nnz %v row_sums %s col_sums %s\n", sparse["nnz"], row(floats(sparse["row_sums"])), row(floats(sparse["col_sums"])))
	printMatrix("sparse as dense", sparse["dense"])
}
