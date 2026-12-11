//go:build !windows

package main

import (
	"os"
	"strconv"
	"strings"
)

// rssMB is the process's resident set in MB (Linux), or -1 when it cannot be read.
func rssMB() float64 {
	data, err := os.ReadFile("/proc/self/statm")
	if err != nil {
		return -1
	}
	fields := strings.Fields(string(data))
	if len(fields) < 2 {
		return -1
	}
	pages, err := strconv.ParseFloat(fields[1], 64)
	if err != nil {
		return -1
	}
	return round1(pages * float64(os.Getpagesize()) / (1 << 20))
}
