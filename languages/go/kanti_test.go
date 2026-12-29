package kanti_test

import (
	"bufio"
	"bytes"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"testing"

	kanti "github.com/kantiai/kanti-sdk/languages/go"
)

func fnv1aPcm(pcm []int16, sum uint32) uint32 {
	for _, s := range pcm {
		v := uint16(s)
		sum = (sum ^ uint32(v&0xFF)) * 16777619
		sum = (sum ^ uint32(v>>8)) * 16777619
	}
	return sum
}

func fnv1aBytes(b []byte) uint32 {
	sum := uint32(2166136261)
	for _, v := range b {
		sum = (sum ^ uint32(v)) * 16777619
	}
	return sum
}

func TestErrorsAndAbort(t *testing.T) {
	if kanti.SampleRate != 24000 || kanti.DefaultSeed != 0x5EED1234 {
		t.Fatalf("unexpected constants")
	}
	if _, err := kanti.Say("   \t\n"); !errors.Is(err, kanti.ErrEmptyText) {
		t.Fatalf("expected ErrEmptyText, got %v", err)
	}
	calls := 0
	_, err := kanti.Stream("Hello, welcome to Kanti.", 0, func([]int16) bool {
		calls++
		return false
	})
	if !errors.Is(err, kanti.ErrAborted) || calls != 1 {
		t.Fatalf("expected ErrAborted after 1 call, got err=%v calls=%d", err, calls)
	}
}

func TestFiftySentencesSampleForSample(t *testing.T) {
	sentPath := filepath.Join("..", "test", "sentences.txt")
	expPath := filepath.Join("..", "test", "expected.txt")

	fs, err := os.Open(sentPath)
	if err != nil {
		t.Fatalf("open sentences: %v", err)
	}
	defer fs.Close()
	fe, err := os.Open(expPath)
	if err != nil {
		t.Fatalf("open expected: %v", err)
	}
	defer fe.Close()

	var sentences []string
	sc := bufio.NewScanner(fs)
	for sc.Scan() {
		sentences = append(sentences, sc.Text())
	}
	type expRow struct {
		idx int
		n   int
		h   uint32
	}
	var expected []expRow
	ec := bufio.NewScanner(fe)
	for ec.Scan() {
		var r expRow
		if _, err := fmt.Sscanf(ec.Text(), "%d %d %d", &r.idx, &r.n, &r.h); err != nil {
			t.Fatalf("parse expected: %v", err)
		}
		expected = append(expected, r)
	}
	if len(sentences) != 50 || len(expected) != 50 {
		t.Fatalf("expected 50 rows, got %d / %d", len(sentences), len(expected))
	}

	for i, line := range sentences {
		exp := expected[i]

		pcm, err := kanti.Say(line)
		if err != nil || len(pcm) != exp.n || fnv1aPcm(pcm, 2166136261) != exp.h {
			t.Fatalf("[%s] Say mismatch line %d: err=%v len=%d hash=%d expected=(%d,%d)",
				kanti.Backend(), exp.idx, err, len(pcm), fnv1aPcm(pcm, 2166136261), exp.n, exp.h)
		}

		sh := uint32(2166136261)
		sn, err := kanti.Stream(line, 0, func(chunk []int16) bool {
			sh = fnv1aPcm(chunk, sh)
			return true
		})
		if err != nil || sn != exp.n || sh != exp.h {
			t.Fatalf("[%s] Stream mismatch line %d", kanti.Backend(), exp.idx)
		}

		w, err := kanti.Wav(line)
		if err != nil || len(w) != 44+exp.n*2 || !bytes.Equal(w[0:4], []byte("RIFF")) || fnv1aBytes(w[44:]) != exp.h {
			t.Fatalf("[%s] Wav mismatch line %d", kanti.Backend(), exp.idx)
		}
	}

	// Concurrent goroutine check
	var wg sync.WaitGroup
	var h1, h2 uint32
	wg.Add(2)
	go func() {
		defer wg.Done()
		p, _ := kanti.Say(sentences[0])
		h1 = fnv1aPcm(p, 2166136261)
	}()
	go func() {
		defer wg.Done()
		p, _ := kanti.Say(sentences[1])
		h2 = fnv1aPcm(p, 2166136261)
	}()
	wg.Wait()
	if h1 != expected[0].h || h2 != expected[1].h {
		t.Fatalf("[%s] concurrent mismatch", kanti.Backend())
	}

	t.Logf("kanti-go (%s): 50 of 50 sentences match sample for sample", kanti.Backend())
}
