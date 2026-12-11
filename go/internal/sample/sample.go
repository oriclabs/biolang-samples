// Package sample holds what every Go sample shares: opening the BioLang
// library, finding the repository's data folder, and the two number formats
// the expected output uses.
package sample

import (
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strings"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

// Open loads the BioLang C library named by BIOLANG_LIBRARY (biolang.dll,
// libbiolang.so or libbiolang.dylib from the release's biolang-c archive)
// and opens a session. It stops the program if either fails.
func Open() (*biolang.Library, *biolang.Session) {
	path := os.Getenv("BIOLANG_LIBRARY")
	if path == "" {
		log.Fatal("set BIOLANG_LIBRARY to the BioLang C library (see go/README.md)")
	}
	lib, err := biolang.Open(path)
	if err != nil {
		log.Fatal(err)
	}
	s, err := lib.Session()
	if err != nil {
		log.Fatal(err)
	}
	return lib, s
}

// Root is the repository root: the first folder at or above the working
// directory that holds both data/ and expected/.
func Root() string {
	dir, err := os.Getwd()
	if err != nil {
		log.Fatal(err)
	}
	for {
		if isDir(filepath.Join(dir, "data")) && isDir(filepath.Join(dir, "expected")) {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			log.Fatal("run the samples from inside the biolang-samples repository")
		}
		dir = parent
	}
}

// Path joins parts onto the repository root, with forward slashes so the
// text can go into BioLang code on any platform.
func Path(parts ...string) string {
	return filepath.ToSlash(filepath.Join(append([]string{Root()}, parts...)...))
}

func isDir(p string) bool {
	info, err := os.Stat(p)
	return err == nil && info.IsDir()
}

// Fixed formats x with d decimals: Fixed(0.56410, 4) is "0.5641".
func Fixed(x float64, d int) string { return fmt.Sprintf("%.*f", d, x) }

// Sci formats a p-value as the samples print it: Sci(1.2345e-5) is "1.235e-05".
func Sci(x float64) string { return fmt.Sprintf("%.3e", x) }

// Must stops the program on an error, for samples where an error is not the point.
func Must[T any](v T, err error) T {
	if err != nil {
		log.Fatal(err)
	}
	return v
}

// List formats a list as the samples print it: [a, b, c].
func List[T any](items []T) string {
	texts := make([]string, len(items))
	for i, item := range items {
		texts[i] = fmt.Sprint(item)
	}
	return "[" + strings.Join(texts, ", ") + "]"
}
