package main

import (
	"context"
	"errors"
	"fmt"
	"os"
	"runtime"
	"sync"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

type lcRecord struct {
	Test    string  `json:"test"`
	OK      bool    `json:"ok"`
	Detail  string  `json:"detail"`
	Seconds float64 `json:"seconds"`
}

func kindOf(err error) string {
	var be *biolang.Error
	if errors.As(err, &be) {
		return be.Kind
	}
	if err == nil {
		return "finished"
	}
	return fmt.Sprintf("%T: %v", err, err)
}

// interruptAfter runs source on another goroutine, calls stop after delay,
// and waits up to wait for the call to return.
func interruptAfter(s *biolang.Session, source string, delay, wait time.Duration, stop func()) (result string, latency time.Duration, returned bool) {
	done := make(chan error, 1)
	go func() {
		_, err := s.Eval(source)
		done <- err
	}()
	time.Sleep(delay)
	t0 := time.Now()
	stop()
	select {
	case err := <-done:
		return kindOf(err), time.Since(t0), true
	case <-time.After(wait):
		return "still running", time.Since(t0), false
	}
}

const loopSource = "let i = 0\nwhile true { i = i + 1 }"
const builtinSource = "len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))"

func runLifecycle(out string) {
	var results []lcRecord
	check := func(name string, fn func() (bool, string)) {
		fmt.Fprintf(os.Stderr, "case %s\n", name)
		t0 := time.Now()
		ok, detail := func() (ok bool, detail string) {
			defer func() {
				if p := recover(); p != nil {
					ok, detail = false, fmt.Sprintf("panic: %v", p)
				}
			}()
			return fn()
		}()
		results = append(results, lcRecord{name, ok, detail, round3(time.Since(t0).Seconds())})
	}

	check("two_sessions", func() (bool, string) {
		a, b := newSession(), newSession()
		a.Eval("let v = 1")
		b.Eval("let v = 2")
		va, _ := a.Eval("v")
		vb, _ := b.Eval("v")
		a.Close()
		b.Close()
		return va == int64(1) && vb == int64(2), fmt.Sprintf("a=%v b=%v", va, vb)
	})

	check("one_session_two_threads", func() (bool, string) {
		s := newSession()
		var mu sync.Mutex
		var errs []string
		sums := map[string]any{}
		var wg sync.WaitGroup
		for _, tag := range []string{"a", "b"} {
			wg.Add(1)
			go func(tag string) {
				defer wg.Done()
				record := func(err error) {
					mu.Lock()
					errs = append(errs, err.Error())
					mu.Unlock()
				}
				if _, err := s.Eval("let n_" + tag + " = 0"); err != nil {
					record(err)
					return
				}
				for i := 0; i < 300; i++ {
					if _, err := s.Eval("n_" + tag + " = n_" + tag + " + 1"); err != nil {
						record(err)
						return
					}
				}
				v, err := s.Eval("n_" + tag)
				if err != nil {
					record(err)
					return
				}
				mu.Lock()
				sums[tag] = v
				mu.Unlock()
			}(tag)
		}
		wg.Wait()
		s.Close()
		if len(errs) > 2 {
			errs = errs[:2]
		}
		return len(errs) == 0 && sums["a"] == int64(300) && sums["b"] == int64(300),
			fmt.Sprintf("sums=%v errors=%q", sums, errs)
	})

	check("close_twice", func() (bool, string) {
		s := newSession()
		e1 := s.Close()
		e2 := s.Close()
		return e1 == nil && e2 == nil, fmt.Sprintf("first close=%v second close=%v", e1, e2)
	})

	check("use_after_close", func() (bool, string) {
		s := newSession()
		s.Close()
		_, err := s.Eval("1 + 1")
		if err == nil {
			return false, "eval after close succeeded"
		}
		_, err2 := s.Get("x")
		err3 := s.Set("x", 1)
		s.Interrupt() // must do nothing
		return true, fmt.Sprintf("eval: %s; get: %s; set: %s; interrupt: no panic", errorText(err), errorText(err2), errorText(err3))
	})

	check("interrupt_loop", func() (bool, string) {
		s := newSession()
		result, latency, returned := interruptAfter(s, loopSource, 500*time.Millisecond, 10*time.Second, s.Interrupt)
		var after any
		if returned {
			after, _ = s.Eval("1 + 1")
			s.Close()
		}
		return returned && result == "Interrupted" && after == int64(2),
			fmt.Sprintf("result=%s stop_latency=%.3fs usable_after=%v", result, latency.Seconds(), after)
	})

	check("interrupt_builtin", func() (bool, string) {
		s := newSession()
		result, latency, returned := interruptAfter(s, builtinSource, 500*time.Millisecond, 60*time.Second, s.Interrupt)
		if returned {
			s.Close()
		}
		return result == "Interrupted", fmt.Sprintf("result=%s stop_latency=%.3fs", result, latency.Seconds())
	})

	check("interrupt_idle", func() (bool, string) {
		s := newSession()
		s.Interrupt()
		v, err := s.Eval("1 + 1")
		s.Close()
		return err == nil && v == int64(2), fmt.Sprintf("eval after an idle interrupt: value=%v err=%v", v, err)
	})

	check("deep_recursion", func() (bool, string) {
		s := newSession()
		_, err := s.Eval("fn f(n) { f(n + 1) }\nf(0)")
		s.Close()
		if err == nil {
			return false, "no error"
		}
		return true, truncate(errorText(err), 160)
	})

	check("many_sessions", func() (bool, string) {
		before := rssMB()
		for i := 0; i < 500; i++ {
			s := newSession()
			s.Eval("let x = [1, 2, 3]")
			s.Close()
		}
		return true, fmt.Sprintf("rss before=%v MB after 500 open/close=%v MB", before, rssMB())
	})

	check("sessions_not_closed", func() (bool, string) {
		before := rssMB()
		for i := 0; i < 200; i++ {
			s := newSession()
			s.Eval(`let x = str_repeat("A", 1000000)`)
		}
		runtime.GC()
		runtime.GC()
		time.Sleep(200 * time.Millisecond)
		return true, fmt.Sprintf("rss before=%v MB after 200 unclosed sessions=%v MB (the Go SDK has no finalizer: an unclosed session is never closed)", before, rssMB())
	})

	check("evalcontext_timeout", func() (bool, string) {
		s := newSession()
		ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
		defer cancel()
		t0 := time.Now()
		done := make(chan error, 1)
		go func() {
			_, err := s.EvalContext(ctx, loopSource)
			done <- err
		}()
		select {
		case err := <-done:
			elapsed := time.Since(t0)
			after, _ := s.Eval("1 + 1")
			s.Close()
			return kindOf(err) == "Interrupted" && after == int64(2),
				fmt.Sprintf("result=%s returned after %.3fs (timeout 0.5s) usable_after=%v", kindOf(err), elapsed.Seconds(), after)
		case <-time.After(10500 * time.Millisecond):
			return false, "EvalContext did not return 10 s after its context ended"
		}
	})

	check("evalcontext_cancelled_before", func() (bool, string) {
		s := newSession()
		ctx, cancel := context.WithCancel(context.Background())
		cancel()
		v, err := s.EvalContext(ctx, "let ran = 1\n1 + 1")
		ran, rerr := s.Eval("ran")
		s.Close()
		return kindOf(err) == "Interrupted" && rerr != nil,
			fmt.Sprintf("value=%v result=%s; the program ran: %v", v, kindOf(err), rerr == nil && ran == int64(1))
	})

	check("evalcontext_while_other_call_runs", func() (bool, string) {
		// A second goroutine's EvalContext waits behind a long Eval; its
		// context ends while it waits. It must not interrupt the other call.
		s := newSession()
		first := make(chan error, 1)
		go func() {
			_, err := s.Eval("let i = 0\nwhile i < 3000000 { i = i + 1 }\ni")
			first <- err
		}()
		time.Sleep(100 * time.Millisecond)
		ctx, cancel := context.WithTimeout(context.Background(), 200*time.Millisecond)
		defer cancel()
		_, err2 := s.EvalContext(ctx, "1 + 1")
		var err1 error
		select {
		case err1 = <-first:
		case <-time.After(60 * time.Second):
			return false, "the first call did not finish"
		}
		s.Close()
		return err1 == nil && kindOf(err2) == "Interrupted",
			fmt.Sprintf("long call: %s; waiting EvalContext: %s", kindOf(err1), kindOf(err2))
	})

	check("close_during_eval", func() (bool, string) {
		s := newSession()
		done := make(chan error, 1)
		go func() {
			_, err := s.Eval(loopSource)
			done <- err
		}()
		time.Sleep(500 * time.Millisecond)
		closed := make(chan struct{})
		t0 := time.Now()
		go func() {
			s.Close()
			close(closed)
		}()
		select {
		case <-closed:
		case <-time.After(10 * time.Second):
			return false, "Close did not return within 10 s while another goroutine was in Eval"
		}
		closeTook := time.Since(t0)
		select {
		case err := <-done:
			return true, fmt.Sprintf("Close returned after %.3fs; the running Eval then returned %s after %.3fs",
				closeTook.Seconds(), truncate(errorText(orFinished(err)), 120), time.Since(t0).Seconds())
		case <-time.After(10 * time.Second):
			return false, fmt.Sprintf("Close returned after %.3fs but the running Eval was still running 10 s later", closeTook.Seconds())
		}
	})

	writeReport(out, "lifecycle", results)
}

func orFinished(err error) error {
	if err == nil {
		return errors.New("finished without error")
	}
	return err
}
