package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"strings"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

func readCases(path string) []map[string]any {
	f, err := os.Open(path)
	if err != nil {
		fail("cases: %v", err)
	}
	defer f.Close()
	var cases []map[string]any
	r := bufio.NewReaderSize(f, 1<<20)
	for {
		line, err := r.ReadBytes('\n')
		if len(bytes.TrimSpace(line)) > 0 {
			var c map[string]any
			if e := json.Unmarshal(line, &c); e != nil {
				fail("cases: %v", e)
			}
			cases = append(cases, c)
		}
		if err != nil {
			break
		}
	}
	return cases
}

func runBuiltins(casesPath string, start int, resultsPath string, timeout float64) {
	cases := readCases(casesPath)
	out, err := os.OpenFile(resultsPath, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
	if err != nil {
		fail("results: %v", err)
	}
	defer out.Close()
	write := func(v any) {
		out.Write(append(marshal(v, false), '\n'))
		out.Sync()
	}
	if start > len(cases) {
		start = len(cases)
	}
	for _, c := range cases[start:] {
		id, _ := c["id"].(string)
		program, has := c["program"].(string)
		if !has {
			write(map[string]any{"id": id, "status": "skip", "reason": c["skip"]})
			continue
		}
		write(map[string]any{"id": id, "status": "started"})
		// No case line on stderr here: run_stress.py reads a builtins run's stderr only
		// when it ends, so a full pipe would block; the "started" line names the case.
		write(runCase(id, program, timeout))
	}
}

func runCase(id, program string, timeout float64) (rec map[string]any) {
	rec = map[string]any{"id": id}
	s, err := lib.Session()
	if err != nil {
		rec["status"], rec["kind"], rec["message"] = "host_error", fmt.Sprintf("%T", err), err.Error()
		return rec
	}
	var printed bytes.Buffer
	s.Output = &printed
	t0 := time.Now()
	defer func() {
		if p := recover(); p != nil {
			rec["status"], rec["kind"], rec["message"] = "host_error", "panic", truncate(fmt.Sprint(p), 300)
		}
		rec["ms"] = time.Since(t0).Milliseconds()
		s.Close()
	}()
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(timeout*float64(time.Second)))
	_, err = s.EvalContext(ctx, program)
	cancel()
	var be *biolang.Error
	switch {
	case err == nil:
		rec["status"] = "ok"
		rec["output"] = printed.String()
		printed.Reset()
		if v, err := s.Eval("str(__r)"); err == nil {
			rec["str"] = v
		} else {
			rec["str_error"] = errorText(err)
		}
		if back, err := s.Get("__r"); err == nil {
			rec["conv"] = "ok"
			rec["host_type"] = typeName(back)
		} else {
			rec["conv"] = truncate(errorText(err), 200)
		}
	case errors.As(err, &be):
		line := firstLine(be.Message)
		line = strings.TrimPrefix(line, be.Kind+": ")
		status := "error"
		if be.Kind == "Interrupted" {
			status = "timeout"
		}
		rec["status"], rec["kind"], rec["message"], rec["output"] = status, be.Kind, line, printed.String()
	default:
		rec["status"], rec["kind"], rec["message"] = "host_error", fmt.Sprintf("%T", err), truncate(err.Error(), 300)
	}
	return rec
}
