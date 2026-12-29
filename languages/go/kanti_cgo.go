//go:build cgo

package kanti

/*
#cgo CFLAGS: -O3 -std=c99 -I${SRCDIR}
#cgo LDFLAGS: -lm -lpthread
#include <stdlib.h>
#include <stdint.h>
#include "kanti.h"

extern int kantiGoStreamTrampoline(int16_t *pcm, size_t count, void *user);

static int kanti_go_cb_adapter(const int16_t *pcm, size_t count, void *user) {
    return kantiGoStreamTrampoline((int16_t *)pcm, count, user);
}

static inline int kanti_go_stream_call(const char *text, uint32_t seed, uintptr_t handle) {
    return kanti_stream(text, seed, kanti_go_cb_adapter, (void *)handle);
}
*/
import "C"
import (
	"runtime/cgo"
	"unsafe"
)

// Backend reports the active synthesis backend ("cgo" or "wazero").
func Backend() string {
	return "cgo"
}

// Version returns the underlying libkanti version string.
func Version() string {
	return C.GoString(C.kanti_version())
}

// Init unpacks voice tables once behind the internal lock.
func Init() {
	C.kanti_init()
}

type streamState struct {
	fn func([]int16) bool
}

//export kantiGoStreamTrampoline
func kantiGoStreamTrampoline(pcm *C.int16_t, count C.size_t, user unsafe.Pointer) C.int {
	h := cgo.Handle(uintptr(user))
	st := h.Value().(*streamState)
	if count == 0 {
		return 0
	}
	slice := unsafe.Slice((*int16)(unsafe.Pointer(pcm)), int(count))
	if st.fn(slice) {
		return 0
	}
	return 1
}

// Stream delivers up to 192 samples (8 ms) per callback. Return false to abort early.
func Stream(text string, seed uint32, onSamples func(pcm []int16) bool) (int, error) {
	if onSamples == nil {
		return 0, ErrInvalidArg
	}
	if err := validateText(text); err != nil {
		return 0, err
	}
	if seed == 0 {
		seed = DefaultSeed
	}
	ctext := C.CString(text)
	defer C.free(unsafe.Pointer(ctext))

	h := cgo.NewHandle(&streamState{fn: onSamples})
	defer h.Delete()

	r := int(C.kanti_go_stream_call(ctext, C.uint32_t(seed), C.uintptr_t(h)))
	if r < 0 {
		switch r {
		case C.KANTI_ERR_INVALID_ARG:
			return 0, ErrInvalidArg
		case C.KANTI_ERR_EMPTY_TEXT:
			return 0, ErrEmptyText
		case C.KANTI_ERR_UNSPEAKABLE:
			return 0, ErrUnspeakable
		case C.KANTI_ERR_ABORTED:
			return 0, ErrAborted
		default:
			return 0, ErrInternal
		}
	}
	return r, nil
}
