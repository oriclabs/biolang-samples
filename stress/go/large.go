package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

const blTable = `let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), ` +
	`name: range(0, N) |> map(|i| "g" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), ` +
	`maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})`

func hostTable(n int) biolang.Table {
	rows := make([][]any, n)
	for i := 0; i < n; i++ {
		var maybe any
		if i%10 != 0 {
			maybe = float64(i) * 0.25
		}
		rows[i] = []any{int64(i), float64(i) * 0.5, "g" + strconv.Itoa(i), i%2 == 0, maybe}
	}
	return biolang.Table{Columns: []string{"id", "score", "name", "flag", "maybe"}, Rows: rows}
}

func runLarge(test string, n int) {
	s := newSession()
	rec := map[string]any{"sdk": sdkName, "test": test, "size": n, "ok": true}
	t0 := time.Now()
	err := func() (err error) {
		defer func() {
			if p := recover(); p != nil {
				err = fmt.Errorf("panic: %v", p)
			}
		}()
		switch test {
		case "table_in":
			data := hostTable(n)
			t0 = time.Now()
			if err := s.Set("t", data); err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			rec["check"], err = s.Eval("nrow(t)")
			return err
		case "table_out":
			if _, err := s.Eval(strings.ReplaceAll(blTable, "N", strconv.Itoa(n))); err != nil {
				return err
			}
			t0 = time.Now()
			back, err := s.Get("t")
			if err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			t, ok := back.(biolang.Table)
			if !ok {
				return fmt.Errorf("got %T, not a biolang.Table", back)
			}
			rec["check"] = len(t.Rows)
		case "list_in":
			data := make([]float64, n)
			for i := range data {
				data[i] = float64(i) * 0.5
			}
			t0 = time.Now()
			if err := s.Set("l", data); err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			if rec["check"], err = s.Eval("len(l)"); err != nil {
				return err
			}
			if n > 2 {
				rec["check_type"], err = s.Eval("type(l[2])")
			}
			return err
		case "list_out":
			if _, err := s.Eval(fmt.Sprintf("let l = range(0, %d) |> map(|i| i * 0.5)", n)); err != nil {
				return err
			}
			t0 = time.Now()
			back, err := s.Get("l")
			if err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			l, _ := back.([]any)
			rec["check"] = len(l)
		case "dna_in":
			data := biolang.DNA(strings.Repeat("ACGT", n/4))
			t0 = time.Now()
			if err := s.Set("d", data); err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			rec["check"], err = s.Eval("len(d)")
			return err
		case "dna_out":
			if _, err := s.Eval(fmt.Sprintf(`let d = dna(str_repeat("ACGT", %d))`, n/4)); err != nil {
				return err
			}
			t0 = time.Now()
			back, err := s.Get("d")
			if err != nil {
				return err
			}
			rec["seconds"] = time.Since(t0).Seconds()
			d, _ := back.(biolang.DNA)
			rec["check"] = len(d)
		case "calls":
			t0 = time.Now()
			for i := 0; i < n; i++ {
				if _, err := s.Call("abs", -1); err != nil {
					return err
				}
			}
			secs := time.Since(t0).Seconds()
			rec["seconds"] = secs
			rec["us_per_call"] = secs / float64(n) * 1e6
			rec["check"] = n
		case "leak":
			data := hostTable(n)
			var rss []float64
			t0 = time.Now()
			for i := 0; i < 50; i++ {
				if err := s.Set("t", data); err != nil {
					return err
				}
				if _, err := s.Get("t"); err != nil {
					return err
				}
				rss = append(rss, rssMB())
			}
			rec["seconds"] = time.Since(t0).Seconds()
			rec["rss_mb_by_iteration"] = rss
			rec["check"] = 50
		default:
			return fmt.Errorf("unknown test %s", test)
		}
		return nil
	}()
	if err != nil {
		rec["ok"] = false
		rec["error"] = truncate(errorText(err), 300)
		rec["seconds"] = time.Since(t0).Seconds()
	}
	rec["rss_mb"] = rssMB()
	s.Close()
	os.Stdout.Write(append(marshal(rec, false), '\n'))
}
