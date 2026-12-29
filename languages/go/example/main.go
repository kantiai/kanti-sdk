package main

import (
	"fmt"
	"os"

	kanti "github.com/kantiai/kanti-sdk/languages/go"
)

func main() {
	text := "Your coffee is ready."
	out := "kanti.wav"
	if len(os.Args) > 1 {
		text = os.Args[1]
	}
	if len(os.Args) > 2 {
		out = os.Args[2]
	}
	if err := kanti.WavToFile(text, out); err != nil {
		fmt.Fprintf(os.Stderr, "error: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("Wrote %s (backend=%s, %d Hz)\n", out, kanti.Backend(), kanti.SampleRate)
}
