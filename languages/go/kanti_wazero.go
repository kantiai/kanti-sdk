//go:build !cgo

package kanti

import (
	"context"
	_ "embed"
	"encoding/binary"
	"sync"

	"github.com/tetratelabs/wazero"
	"github.com/tetratelabs/wazero/api"
	"github.com/tetratelabs/wazero/imports/wasi_snapshot_preview1"
)

//go:embed kanti.wasm
var kantiWasmBytes []byte

var (
	wasmMu       sync.Mutex
	wasmMod      api.Module
	wasmFnInit   api.Function
	wasmFnAlloc  api.Function
	wasmFnFree   api.Function
	wasmFnStream api.Function
	wasmCurCb    func([]int16) bool
)

// Backend reports the active synthesis backend ("cgo" or "wazero").
func Backend() string {
	return "wazero"
}

// Version returns the Kanti Tiny Go/WASM module version string.
func Version() string {
	return "1.0.4"
}

func ensureWasmLocked(ctx context.Context) error {
	if wasmMod != nil {
		return nil
	}
	rt := wazero.NewRuntime(ctx)
	if _, err := wasi_snapshot_preview1.Instantiate(ctx, rt); err != nil {
		return err
	}
	_, err := rt.NewHostModuleBuilder("env").
		NewFunctionBuilder().
		WithFunc(func(ctx context.Context, m api.Module, ptr uint32, n int32) int32 {
			if wasmCurCb == nil || n <= 0 {
				return 0
			}
			raw, ok := m.Memory().Read(ptr, uint32(n*2))
			if !ok {
				return 1
			}
			pcm := make([]int16, n)
			for i := int32(0); i < n; i++ {
				pcm[i] = int16(binary.LittleEndian.Uint16(raw[i*2 : i*2+2]))
			}
			if wasmCurCb(pcm) {
				return 0
			}
			return 1
		}).
		Export("kanti_host_chunk").
		Instantiate(ctx)
	if err != nil {
		return err
	}

	mod, err := rt.InstantiateWithConfig(ctx, kantiWasmBytes, wazero.NewModuleConfig().WithStartFunctions("_initialize"))
	if err != nil {
		return err
	}
	wasmMod = mod
	wasmFnInit = mod.ExportedFunction("kanti_wasm_init")
	wasmFnAlloc = mod.ExportedFunction("kanti_wasm_alloc")
	wasmFnFree = mod.ExportedFunction("kanti_wasm_free")
	wasmFnStream = mod.ExportedFunction("kanti_wasm_stream")
	if _, err := wasmFnInit.Call(ctx); err != nil {
		return err
	}
	return nil
}

// Init initializes the embedded WebAssembly engine once.
func Init() {
	wasmMu.Lock()
	defer wasmMu.Unlock()
	_ = ensureWasmLocked(context.Background())
}

// Stream delivers up to 192 samples (8 ms) per callback using wazero (pure Go, no cgo).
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

	wasmMu.Lock()
	defer wasmMu.Unlock()

	ctx := context.Background()
	if err := ensureWasmLocked(ctx); err != nil {
		return 0, err
	}

	tbytes := append([]byte(text), 0)
	res, err := wasmFnAlloc.Call(ctx, uint64(len(tbytes)))
	if err != nil {
		return 0, err
	}
	ptr := uint32(res[0])
	defer func() { _, _ = wasmFnFree.Call(ctx, uint64(ptr)) }()

	if !wasmMod.Memory().Write(ptr, tbytes) {
		return 0, ErrInternal
	}

	wasmCurCb = onSamples
	defer func() { wasmCurCb = nil }()

	out, err := wasmFnStream.Call(ctx, uint64(ptr), uint64(seed))
	if err != nil {
		return 0, err
	}
	r := int32(out[0])
	if r < 0 {
		switch r {
		case -5:
			return 0, ErrAborted
		case -3:
			return 0, ErrUnspeakable
		default:
			return 0, ErrInternal
		}
	}
	return int(r), nil
}
