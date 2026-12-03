package main

import (
	"testing"
)

func BenchmarkCgoNop(b *testing.B) {
	for b.Loop() {
		CgoNop()
	}
}

func BenchmarkCgoGetenv(b *testing.B) {
	for b.Loop() {
		CgoGetenv()
	}
}
