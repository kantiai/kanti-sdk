// Package kantitts is a small English voice that speaks on the chip itself, with TinyGo.
//
// The engine and the voice are inside the package, about 260 KB of flash. It makes
// 24 kHz mono 16-bit sound and needs no network, no card and no second board.
package kantitts

/*
#cgo CFLAGS: -Isrc -fno-strict-aliasing -Wno-unused-parameter -Wno-error
#include <stdlib.h>
#include "src/kanti.h"
int kantiGoSink(int16_t *pcm, size_t n, void *user);
static inline int kanti_go_stream(const char *text, uint32_t seed, uint32_t *count) {
    kanti_result r = kanti_stream(text, seed, (kanti_sink)kantiGoSink, 0);
    *count = r.count;
    return r.status;
}
*/
import "C"

import (
	"errors"
	"unsafe"
)

const (
	// SampleRate is the number of samples in one second of speech.
	SampleRate = 24000
	// DefaultSeed gives the reference voice.
	DefaultSeed = 0x5EED1234
)

var (
	ErrEmpty    = errors.New("kantitts: the text is empty")
	ErrBusy     = errors.New("kantitts: already speaking")
	ErrNoSpace  = errors.New("kantitts: the buffer is too small")
	ErrNoSpeech = errors.New("kantitts: nothing to say in this text")
)

// The engine has one workspace, so one sink at a time is enough.
var (
	speaking bool
	sink     func(pcm []int16) error
	sinkErr  error
)

//export kantiGoSink
func kantiGoSink(pcm *C.int16_t, n C.size_t, user unsafe.Pointer) C.int {
	sinkErr = sink(unsafe.Slice((*int16)(unsafe.Pointer(pcm)), int(n)))
	if sinkErr != nil {
		return 1
	}
	return 0
}

// Stream speaks text and hands over up to 192 samples (8 ms) at a time, as soon as they are made.
// Copy the samples if you keep them. An error from out stops the voice and is returned.
func Stream(text string, seed uint32, out func(pcm []int16) error) (samples int, err error) {
	if speaking {
		return 0, ErrBusy
	}
	speaking = true
	defer func() { speaking, sink = false, nil }()
	sink, sinkErr = out, nil
	line := append([]byte(text), 0)
	var count C.uint32_t
	status := C.kanti_go_stream((*C.char)(unsafe.Pointer(&line[0])), C.uint32_t(seed), &count)
	samples = int(count)
	switch status {
	case C.KANTI_OK:
		return samples, nil
	case C.KANTI_EMPTY:
		return samples, ErrEmpty
	case C.KANTI_BUSY:
		return samples, ErrBusy
	case C.KANTI_SINK_ERROR:
		return samples, sinkErr
	}
	return samples, ErrNoSpeech
}

// Say speaks text into pcm and returns the number of samples. One second is 24000 samples.
func Say(text string, pcm []int16) (samples int, err error) {
	return Stream(text, DefaultSeed, func(part []int16) error {
		if len(part) > len(pcm) {
			return ErrNoSpace
		}
		copy(pcm, part)
		pcm = pcm[len(part):]
		return nil
	})
}
