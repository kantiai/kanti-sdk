// Speaks the 50 reference sentences on an emulated Cortex-M4 and compares every sample.
package main

import (
	"device/arm"
	_ "embed"
	"strconv"
	"strings"
	"unsafe"

	kantitts "github.com/kantiai/kanti-tts-tinygo"
)

//go:embed sentences.txt
var sentences string

//go:embed expected.txt
var expected string

// "0" speaks every sentence. "1" and "2" speak one half each, so that two emulators can share the work.
var part = "0"

func print(s string) {
	b := append([]byte(s), '\n', 0)
	arm.SemihostingCall(arm.SemihostingWrite0, uintptr(unsafe.Pointer(&b[0])))
}

func main() {
	want := strings.Split(strings.TrimSpace(expected), "\n")
	match, spoken := 0, 0
	for i, line := range strings.Split(strings.TrimSpace(sentences), "\n") {
		if part != "0" && i%2 != int(part[0]-'1') {
			continue
		}
		spoken++
		h := uint32(2166136261)
		n, err := kantitts.Stream(line, kantitts.DefaultSeed, func(pcm []int16) error {
			for _, s := range pcm {
				h = (h ^ uint32(uint16(s)&255)) * 16777619
				h = (h ^ uint32(uint16(s)>>8)) * 16777619
			}
			return nil
		})
		got := strconv.Itoa(i+1) + " " + strconv.Itoa(n) + " " + strconv.FormatUint(uint64(h), 10)
		if err == nil && got == strings.TrimSpace(want[i]) {
			match++
		} else {
			print("differs: " + got)
		}
		if spoken%5 == 0 {
			print(strconv.Itoa(spoken) + " spoken")
		}
	}
	if _, err := kantitts.Say(" ", nil); err != kantitts.ErrEmpty {
		print("empty text gave no error")
	}
	if _, err := kantitts.Say("Hello.", make([]int16, 200)); err != kantitts.ErrNoSpace {
		print("a small buffer gave no error")
	}
	print(strconv.Itoa(match) + " of " + strconv.Itoa(spoken) + " sentences match, sample for sample")
}
