// Package kanti is offline English text to speech (TTS) in 254 KB, voice included.
//
// It turns text into 24 kHz mono speech on your machine, with no server, no API
// key and no download while it runs. With cgo it compiles the C99 engine. With
// CGO_ENABLED=0 it runs the same engine as WebAssembly through wazero.
//
//	err := kanti.WavToFile("Your coffee is ready.", "kanti.wav")
//
// Hear the voice at https://kantiai.com/?utm_source=pkg.go.dev&utm_medium=listing
package kanti

import (
	"encoding/binary"
	"errors"
	"os"
	"os/exec"
	"strings"
)

const (
	SampleRate  = 24000
	DefaultSeed = uint32(0x5EED1234)
	Hop         = 192
)

var (
	ErrInvalidArg  = errors.New("kanti: invalid argument")
	ErrEmptyText   = errors.New("kanti: text must not be empty")
	ErrUnspeakable = errors.New("kanti: text produced no speakable phonemes")
	ErrAborted     = errors.New("kanti: stream aborted by callback")
	ErrInternal    = errors.New("kanti: internal error")
)

func validateText(text string) error {
	if strings.TrimSpace(text) == "" {
		return ErrEmptyText
	}
	return nil
}

// Say synthesizes 24 kHz mono signed 16-bit PCM samples using DefaultSeed.
func Say(text string) ([]int16, error) {
	return SayWithSeed(text, DefaultSeed)
}

// SayWithSeed synthesizes 24 kHz mono signed 16-bit PCM samples with an explicit seed.
func SayWithSeed(text string, seed uint32) ([]int16, error) {
	if err := validateText(text); err != nil {
		return nil, err
	}
	pcm := make([]int16, 0, 48000)
	_, err := Stream(text, seed, func(chunk []int16) bool {
		pcm = append(pcm, chunk...)
		return true
	})
	if err != nil {
		return nil, err
	}
	return pcm, nil
}

// Wav synthesizes a complete 24 kHz mono 16-bit little-endian WAV buffer using DefaultSeed.
func Wav(text string) ([]byte, error) {
	return WavWithSeed(text, DefaultSeed)
}

// WavWithSeed synthesizes a complete WAV buffer with an explicit seed.
func WavWithSeed(text string, seed uint32) ([]byte, error) {
	pcm, err := SayWithSeed(text, seed)
	if err != nil {
		return nil, err
	}
	return EncodeWav(pcm), nil
}

// WavToFile synthesizes speech and writes a WAV file atomically via a .part file.
func WavToFile(text, path string) error {
	wav, err := Wav(text)
	if err != nil {
		return err
	}
	part := path + ".part"
	if err := os.WriteFile(part, wav, 0644); err != nil {
		return err
	}
	if err := os.Rename(part, path); err != nil {
		_ = os.Remove(part)
		return err
	}
	return nil
}

// Speak synthesizes speech and plays it asynchronously on a goroutine using the OS audio player.
// Returns a channel that receives nil on success or an error when playback finishes.
func Speak(text string) (<-chan error, error) {
	wav, err := Wav(text)
	if err != nil {
		return nil, err
	}
	done := make(chan error, 1)
	go func() {
		defer close(done)
		f, err := os.CreateTemp("", "kanti-*.wav")
		if err != nil {
			done <- err
			return
		}
		tmp := f.Name()
		defer os.Remove(tmp)
		if _, err := f.Write(wav); err != nil {
			f.Close()
			done <- err
			return
		}
		f.Close()
		for _, candidate := range [][]string{{"afplay", tmp}, {"paplay", tmp}, {"aplay", "-q", tmp}} {
			if _, lookErr := exec.LookPath(candidate[0]); lookErr == nil {
				done <- exec.Command(candidate[0], candidate[1:]...).Run()
				return
			}
		}
		done <- errors.New("kanti: no platform audio player found (afplay, paplay, aplay)")
	}()
	return done, nil
}

// EncodeWav wraps 24 kHz mono signed 16-bit PCM samples in a standard RIFF WAV container.
func EncodeWav(pcm []int16) []byte {
	dataBytes := uint32(len(pcm) * 2)
	buf := make([]byte, 44+dataBytes)
	copy(buf[0:4], "RIFF")
	binary.LittleEndian.PutUint32(buf[4:8], 36+dataBytes)
	copy(buf[8:16], "WAVEfmt ")
	binary.LittleEndian.PutUint32(buf[16:20], 16)
	binary.LittleEndian.PutUint16(buf[20:22], 1)
	binary.LittleEndian.PutUint16(buf[22:24], 1)
	binary.LittleEndian.PutUint32(buf[24:28], SampleRate)
	binary.LittleEndian.PutUint32(buf[28:32], SampleRate*2)
	binary.LittleEndian.PutUint16(buf[32:34], 2)
	binary.LittleEndian.PutUint16(buf[34:36], 16)
	copy(buf[36:40], "data")
	binary.LittleEndian.PutUint32(buf[40:44], dataBytes)
	for i, s := range pcm {
		binary.LittleEndian.PutUint16(buf[44+i*2:46+i*2], uint16(s))
	}
	return buf
}
