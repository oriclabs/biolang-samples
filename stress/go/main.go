// The stress harness's Go driver. stress/run_stress.py builds and runs it; it
// has the same command line, and writes the same JSON, as stress/python/stress.py.
//
//	stress roundtrip --out report.json
//	stress large <test> <size>            (prints one JSON line)
//	stress builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
//	stress lifecycle --out report.json
//
// The library is the one BIOLANG_LIBRARY names.
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"os"
	"reflect"
	"strconv"
	"strings"
	"unicode/utf8"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

const sdkName = "go"

type args struct {
	area    string
	rest    []string
	out     string
	cases   string
	start   int
	results string
	timeout float64
}

func parseArgs() args {
	a := args{timeout: 20}
	list := os.Args[1:]
	for i := 0; i < len(list); i++ {
		arg := list[i]
		value := func() string {
			if i+1 >= len(list) {
				fail("%s needs a value", arg)
			}
			i++
			return list[i]
		}
		switch arg {
		case "--out":
			a.out = value()
		case "--cases":
			a.cases = value()
		case "--start":
			n, err := strconv.Atoi(value())
			if err != nil {
				fail("--start: %v", err)
			}
			a.start = n
		case "--results":
			a.results = value()
		case "--timeout":
			t, err := strconv.ParseFloat(value(), 64)
			if err != nil {
				fail("--timeout: %v", err)
			}
			a.timeout = t
		default:
			if a.area == "" {
				a.area = arg
			} else {
				a.rest = append(a.rest, arg)
			}
		}
	}
	return a
}

func fail(format string, v ...any) {
	fmt.Fprintf(os.Stderr, "stress: "+format+"\n", v...)
	os.Exit(2)
}

var lib *biolang.Library

func openLibrary() *biolang.Library {
	path := os.Getenv("BIOLANG_LIBRARY")
	if path == "" {
		path = "biolang.dll"
		if os.PathSeparator == '/' {
			path = "libbiolang.so"
		}
	}
	l, err := biolang.Open(path)
	if err != nil {
		fail("cannot open the BioLang library %s: %v", path, err)
	}
	return l
}

// newSession opens a session whose printing is discarded.
func newSession() *biolang.Session {
	s, err := lib.Session()
	if err != nil {
		fail("cannot open a session: %v", err)
	}
	s.Output = nil
	return s
}

func main() {
	a := parseArgs()
	lib = openLibrary()
	switch a.area {
	case "roundtrip":
		runRoundtrip(a.out)
	case "large":
		if len(a.rest) < 2 {
			fail("large <test> <size>")
		}
		n, err := strconv.Atoi(a.rest[1])
		if err != nil {
			fail("size: %v", err)
		}
		runLarge(a.rest[0], n)
	case "builtins":
		runBuiltins(a.cases, a.start, a.results, a.timeout)
	case "lifecycle":
		runLifecycle(a.out)
	default:
		fail("unknown area %q", a.area)
	}
}

// ---------------------------------------------------------------- helpers

// marshal writes JSON without escaping <, > and & (as Python's json does).
func marshal(v any, indent bool) []byte {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	if indent {
		enc.SetIndent("", " ")
	}
	if err := enc.Encode(v); err != nil {
		fail("json: %v", err)
	}
	return bytes.TrimRight(buf.Bytes(), "\n")
}

func writeReport(out, area string, results any) {
	body := struct {
		SDK     string `json:"sdk"`
		Area    string `json:"area"`
		Version string `json:"version"`
		Results any    `json:"results"`
	}{sdkName, area, lib.Version(), results}
	if err := os.WriteFile(out, marshal(body, true), 0o644); err != nil {
		fail("write %s: %v", out, err)
	}
}

func truncate(text string, limit int) string {
	if utf8.RuneCountInString(text) <= limit {
		return text
	}
	runes := []rune(text)
	return string(runes[:limit-3]) + "..."
}

// describe is a short, exact-enough text for a value: Go syntax for it.
func describe(v any, limit int) string {
	var text string
	switch t := v.(type) {
	case biolang.Table:
		first := t.Rows
		if len(first) > 2 {
			first = first[:2]
		}
		text = fmt.Sprintf("Table(columns=%q, rows=%d, first=%#v)", t.Columns, len(t.Rows), first)
	case string:
		if len(t) > 4*limit {
			t = t[:4*limit]
		}
		text = strconv.Quote(t)
	case biolang.DNA:
		text = fmt.Sprintf("biolang.DNA(%q)", truncate(string(t), limit))
	default:
		text = fmt.Sprintf("%#v", v)
	}
	return truncate(text, limit)
}

func typeName(v any) string {
	if v == nil {
		return "nil"
	}
	return fmt.Sprintf("%T", v)
}

func firstLine(text string) string {
	line, _, _ := strings.Cut(text, "\n")
	return strings.TrimRight(line, "\r")
}

// errorText is "Kind: first line" for a BioLang error, "Type: text" otherwise.
func errorText(err error) string {
	var be *biolang.Error
	if errors.As(err, &be) {
		line := firstLine(be.Error())
		if strings.HasPrefix(line, be.Kind+":") {
			return line
		}
		return be.Kind + ": " + line
	}
	return fmt.Sprintf("%T: %s", err, truncate(err.Error(), 300))
}

// same: equal and of the same type, NaN equal to NaN, -0.0 not equal to 0.0,
// a nil slice or map not equal to an empty one.
func same(a, b any) bool {
	if reflect.TypeOf(a) != reflect.TypeOf(b) {
		return false
	}
	switch x := a.(type) {
	case float64:
		y := b.(float64)
		if math.IsNaN(x) && math.IsNaN(y) {
			return true
		}
		return x == y && math.Signbit(x) == math.Signbit(y)
	case float32:
		return same(float64(x), float64(b.(float32)))
	case []any:
		y := b.([]any)
		if (x == nil) != (y == nil) || len(x) != len(y) {
			return false
		}
		for i := range x {
			if !same(x[i], y[i]) {
				return false
			}
		}
		return true
	case map[string]any:
		y := b.(map[string]any)
		if (x == nil) != (y == nil) || len(x) != len(y) {
			return false
		}
		for k, v := range x {
			w, ok := y[k]
			if !ok || !same(v, w) {
				return false
			}
		}
		return true
	case biolang.Set:
		return same(x.Items, b.(biolang.Set).Items)
	case biolang.Tuple:
		return same([]any(x), []any(b.(biolang.Tuple)))
	case biolang.Matrix:
		y := b.(biolang.Matrix)
		if x.NRow != y.NRow || x.NCol != y.NCol || len(x.Data) != len(y.Data) ||
			!reflect.DeepEqual(x.RowNames, y.RowNames) || !reflect.DeepEqual(x.ColNames, y.ColNames) {
			return false
		}
		for i := range x.Data {
			if !same(x.Data[i], y.Data[i]) {
				return false
			}
		}
		return true
	case biolang.Table:
		y := b.(biolang.Table)
		if !reflect.DeepEqual(x.Columns, y.Columns) || len(x.Rows) != len(y.Rows) {
			return false
		}
		for i := range x.Rows {
			if !same(x.Rows[i], y.Rows[i]) {
				return false
			}
		}
		return true
	}
	return reflect.DeepEqual(a, b)
}

func round1(x float64) float64 { return math.Round(x*10) / 10 }
func round3(x float64) float64 { return math.Round(x*1000) / 1000 }
