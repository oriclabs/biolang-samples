package main

import (
	"fmt"
	"math"
	"os"
	"strings"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

type rtCase struct {
	id      string
	value   any
	literal string // BioLang source for the same value; "" for none
}

type rtRecord struct {
	ID      string `json:"id"`
	Route   string `json:"route"`
	Input   string `json:"input"`
	OK      bool   `json:"ok"`
	BackTyp string `json:"back_type,omitempty"`
	Back    string `json:"back,omitempty"`
	Verdict string `json:"verdict"`
	BLType  string `json:"bl_type,omitempty"`
	BLStr   string `json:"bl_str,omitempty"`
	Error   string `json:"error,omitempty"`
}

type point struct{ X, Y int }

func roundtripCases() []rtCase {
	big := strings.Repeat("ACGT", 250_000)
	tbl := func(cols []string, rows ...[]any) biolang.Table {
		if rows == nil {
			rows = [][]any{}
		}
		return biolang.Table{Columns: cols, Rows: rows}
	}
	selfRef := make([]any, 1)
	selfRef[0] = selfRef
	n := int64(5)
	pn := &n
	var nilPtr *int64
	cases := []rtCase{
		{"int_0", int64(0), "0"}, {"int_neg1", int64(-1), "-1"}, {"int_2p31", int64(1 << 31), "2147483648"},
		{"int_2p53p1", int64(1<<53 + 1), "9007199254740993"},
		{"int_max64", int64(math.MaxInt64), "9223372036854775807"},
		{"int_min64", int64(math.MinInt64), ""},
		{"float_0.1", 0.1, "0.1"}, {"float_neg0", math.Copysign(0, -1), "-0.0"}, {"float_1e308", 1e308, "1e308"},
		{"float_5e-324", 5e-324, "5e-324"}, {"float_nan", math.NaN(), ""},
		{"float_inf", math.Inf(1), ""}, {"float_neginf", math.Inf(-1), ""},
		{"float_whole", 2.0, "2.0"},
		{"str_empty", "", `""`}, {"str_unicode", "héllo wörld ñ", `"héllo wörld ñ"`},
		{"str_emoji", "DNA 🧬 test", `"DNA 🧬 test"`}, {"str_combining", "é ä", ""},
		{"str_nul", "a\x00b", ""}, {"str_long", strings.Repeat("x", 1_000_000), ""},
		{"bool_true", true, "true"}, {"bool_false", false, "false"}, {"null", nil, "nil"},
		{"list_empty", []any{}, "[]"},
		{"list_nested", []any{[]any{int64(1), int64(2)}, []any{int64(3), []any{int64(4), int64(5)}}}, "[[1, 2], [3, [4, 5]]]"},
		{"list_mixed", []any{int64(1), 2.5, "x", nil, true}, `[1, 2.5, "x", nil, true]`},
		{"map_nested", map[string]any{"a": map[string]any{"b": map[string]any{"c": int64(1)}}}, "{a: {b: {c: 1}}}"},
		{"map_unicode_keys", map[string]any{"ключ": int64(1), "名前": int64(2)}, ""},
		{"map_nonident_keys", map[string]any{"a b": int64(1), "1x": int64(2), "": int64(3), "a-b": int64(4)}, ""},
		{"map_empty", map[string]any{}, "{}"},
		{"set", biolang.Set{Items: []any{int64(1), int64(2), int64(3)}}, "set([1, 2, 3])"},
		{"tuple", biolang.Tuple{int64(1), "a"}, ""},
		{"dna", biolang.DNA("ATGC"), `dna"ATGC"`}, {"rna", biolang.RNA("AUGC"), `rna"AUGC"`},
		{"protein", biolang.Protein("MKV"), `protein"MKV"`}, {"dna_lower", biolang.DNA("atgc"), ""},
		{"dna_invalid", biolang.DNA("ATGX"), ""}, {"dna_1M", biolang.DNA(big), ""},
		{"table_mixed", tbl([]string{"i", "f", "s", "b"}, []any{int64(1), 1.5, "x", true}, []any{int64(2), 2.5, "y", false}), ""},
		{"table_nulls", tbl([]string{"i", "f", "s", "b"}, []any{nil, nil, nil, nil}, []any{int64(1), 1.5, "x", true}), ""},
		{"table_0rows", tbl([]string{"a", "b"}), ""},
		{"table_1col", tbl([]string{"only"}, []any{int64(1)}, []any{int64(2)}), ""},
		{"table_unicode_cols", tbl([]string{"名前", "a b"}, []any{int64(1), int64(2)}), ""},
		// Go-specific
		{"go_int", 7, ""}, {"go_int8", int8(-8), ""}, {"go_int16", int16(300), ""},
		{"go_int32_max", int32(math.MaxInt32), ""}, {"go_uint8", uint8(255), ""},
		{"go_uint32_max", uint32(math.MaxUint32), ""},
		{"go_uint64_2p63m1", uint64(math.MaxInt64), ""},
		{"go_uint64_2p63", uint64(1 << 63), ""}, {"go_uint64_max", uint64(math.MaxUint64), ""},
		{"go_float32", float32(0.1), ""}, {"go_float32_whole", float32(2), ""},
		{"go_float32_nan", float32(math.NaN()), ""},
		{"go_bytes", []byte("abc"), ""},
		{"go_nil_slice", []any(nil), ""}, {"go_nil_int_slice", []int(nil), ""},
		{"go_int_slice", []int{1, 2}, ""}, {"go_float_slice", []float64{1, 2.5}, ""},
		{"go_string_slice", []string{"a", "b"}, ""}, {"go_array", [3]int64{1, 2, 3}, ""},
		{"go_nil_map", map[string]any(nil), ""}, {"go_map_int", map[string]int{"a": 1}, ""},
		{"go_map_intkey", map[int]string{1: "a"}, ""},
		{"go_map_dollar_key", map[string]any{"$dna": "x"}, ""},
		{"go_struct", point{1, 2}, ""}, {"go_struct_ptr", &point{1, 2}, ""},
		{"go_ptr_int", pn, ""}, {"go_ptr_ptr", &pn, ""}, {"go_nil_ptr", nilPtr, ""},
		{"go_time", time.Date(2024, 1, 2, 0, 0, 0, 0, time.UTC), ""},
		{"go_complex", complex(1, 2), ""}, {"go_chan", make(chan int), ""}, {"go_func", func() {}, ""},
		{"go_self_ref", selfRef, ""},
		{"go_invalid_utf8", "a\xffb", ""},
		{"go_matrix", biolang.Matrix{NRow: 2, NCol: 2, Data: []float64{1, 2, 3, 4}}, ""},
		{"go_matrix_names", biolang.Matrix{NRow: 1, NCol: 2, Data: []float64{1, math.NaN()},
			RowNames: []string{"r"}, ColNames: []string{"a", "b"}}, ""},
		{"go_table_ragged", biolang.Table{Columns: []string{"a", "b"}, Rows: [][]any{{int64(1)}}}, ""},
		{"go_dna_type_set", biolang.Set{Items: []any{biolang.DNA("AC"), biolang.DNA("AC")}}, ""},
	}
	return cases
}

func runRoundtrip(out string) {
	s := newSession()
	if _, err := s.Eval("fn id(x) { x }"); err != nil {
		fail("define id: %v", err)
	}
	var results []rtRecord
	for _, c := range roundtripCases() {
		input := "[]any{<itself>}" // fmt would recurse forever on go_self_ref
		if c.id != "go_self_ref" {
			input = describe(c.value, 160)
		}
		routes := []struct {
			name string
			fn   func(any) (any, error)
		}{
			{"set_get", func(v any) (any, error) {
				if err := s.Set("v", v); err != nil {
					return nil, err
				}
				return s.Get("v")
			}},
			{"call_id", func(v any) (any, error) { return s.Call("id", v) }},
		}
		for _, r := range routes {
			fmt.Fprintf(os.Stderr, "case %s %s\n", c.id, r.name)
			rec := rtRecord{ID: c.id, Route: r.name, Input: input}
			back, err := protect(func() (any, error) { return r.fn(c.value) })
			if err != nil {
				rec.Verdict, rec.Error = "error", errorText(err)
			} else {
				rec.OK, rec.BackTyp, rec.Back = true, typeName(back), describe(back, 160)
				rec.Verdict = verdict(c.value, back)
				if r.name == "set_get" {
					if t, err := s.Eval("type(v)"); err == nil {
						rec.BLType = fmt.Sprint(t)
					} else {
						rec.BLType = "error " + errorText(err)
					}
					if t, err := s.Eval("str(v)"); err == nil {
						rec.BLStr = truncate(fmt.Sprint(t), 120)
					}
				}
			}
			results = append(results, rec)
		}
		if c.literal != "" {
			fmt.Fprintf(os.Stderr, "case %s eval_literal\n", c.id)
			rec := rtRecord{ID: c.id, Route: "eval_literal", Input: c.literal}
			back, err := protect(func() (any, error) { return s.Eval(c.literal) })
			if err != nil {
				rec.Verdict, rec.Error = "error", errorText(err)
			} else {
				rec.OK, rec.BackTyp, rec.Back = true, typeName(back), describe(back, 160)
				rec.Verdict = verdict(c.value, back)
			}
			results = append(results, rec)
		}
	}
	s.Close()
	writeReport(out, "roundtrip", results)
}

func verdict(in, back any) string {
	if same(in, back) {
		return "exact"
	}
	return "changed"
}

// protect turns a panic inside the SDK into an error, so one case cannot end the run.
func protect(fn func() (any, error)) (v any, err error) {
	defer func() {
		if p := recover(); p != nil {
			err = fmt.Errorf("panic: %v", p)
		}
	}()
	return fn()
}
