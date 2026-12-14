// Which cells belong together? 200 cells of four kinds, described by ten
// numbers each, put into groups by the Leiden method and drawn in two
// dimensions by UMAP.
package main

import (
	"fmt"
	"math"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	cells := sample.Must(s.ReadTsv(sample.Path("data", "cell_embedding.tsv"))).Records()
	points := make([][]any, len(cells))
	for i, c := range cells {
		for pc := 1; pc <= 10; pc++ {
			points[i] = append(points[i], c[fmt.Sprint("PC", pc)])
		}
	}

	// The kinds of the cells in each group; the groups are numbered from 0.
	kinds := map[int64][]any{}
	for i, group := range sample.Must(s.LeidenCluster(points, 15)) {
		kinds[group.(int64)] = append(kinds[group.(int64)], cells[i]["kind"])
	}
	fmt.Printf("%d groups\n", len(kinds))
	for group := range int64(len(kinds)) {
		found := kinds[group]
		alike := true
		for _, kind := range found {
			alike = alike && kind == found[0]
		}
		fmt.Printf("group of %d cells, all of kind %v: %t\n", len(found), found[0], alike)
	}

	// UMAP starts at random, so no two programs draw the same picture. What
	// has to be the same: the nearest cell in the picture is one of the same
	// kind.
	picture := sample.Must(s.Umap(points, 2)).(biolang.Matrix)
	right := 0
	for i := range cells {
		nearest, least := -1, math.Inf(1)
		for j := range cells {
			apart := math.Hypot(picture.At(i, 0)-picture.At(j, 0), picture.At(i, 1)-picture.At(j, 1))
			if j != i && apart < least {
				nearest, least = j, apart
			}
		}
		if cells[nearest]["kind"] == cells[i]["kind"] {
			right++
		}
	}
	fmt.Printf("nearest in the picture is of the same kind: %d of %d\n", right, len(cells))
}
