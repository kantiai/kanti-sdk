// A Raspberry Pi Pico 2 that says one sentence every five seconds.
//
//	GP9  -> DIN   of a MAX98357A amplifier
//	GP10 -> BCLK
//	GP11 -> LRC
package main

import (
	"machine"
	"time"

	kantitts "github.com/kantiai/kanti-tts-tinygo"
	pio "github.com/tinygo-org/pio/rp2-pio"
	"github.com/tinygo-org/pio/rp2-pio/piolib"
)

var pcm [96000]int16 // four seconds

func main() {
	sm, err := pio.PIO0.ClaimStateMachine()
	if err != nil {
		panic(err)
	}
	i2s, err := piolib.NewI2S(sm, machine.GP9, machine.GP10)
	if err != nil {
		panic(err)
	}
	i2s.SetSampleFrequency(kantitts.SampleRate)

	n, err := kantitts.Say("Hello. I am the voice inside this board.", pcm[:])
	if err != nil {
		panic(err)
	}
	block := make([]uint32, 192)
	for {
		for from := 0; from < n; from += len(block) {
			for i := range block {
				block[i] = 0
				if from+i < n {
					s := uint32(uint16(pcm[from+i]))
					block[i] = s<<16 | s // the same sound left and right
				}
			}
			i2s.WriteStereo(block)
		}
		time.Sleep(5 * time.Second)
	}
}
