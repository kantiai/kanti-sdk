package kanti

import (
	"bytes"
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"testing"
)

func TestVersionAndInit(t *testing.T) {
	Init()
	if Version() == "" {
		t.Fatal("empty version")
	}
}

func TestWavToFile(t *testing.T) {
	path := filepath.Join(t.TempDir(), "hello.wav")
	if err := WavToFile("Hello.", path); err != nil {
		t.Fatal(err)
	}
	got, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	want, err := Wav("Hello.")
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(got, want) {
		t.Fatal("the file is not the same as Wav")
	}
	if err := WavToFile(" ", path); !errors.Is(err, ErrEmptyText) {
		t.Fatalf("blank text: %v", err)
	}
	if err := WavToFile("Hello.", filepath.Join(path, "no", "folder.wav")); err == nil {
		t.Fatal("no error for a folder that does not exist")
	}
	if err := WavToFile("Hello.", t.TempDir()); err == nil {
		t.Fatal("no error when the path is a folder")
	}
}

// Speak hands a finished WAV file to the player of the system. Here the player is a script that keeps a copy.
func TestSpeak(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("needs a shell script as the player")
	}
	if _, err := Speak(""); !errors.Is(err, ErrEmptyText) {
		t.Fatalf("blank text: %v", err)
	}
	dir := t.TempDir()
	heard := filepath.Join(dir, "heard.wav")
	script := "#!/bin/sh\n/bin/cp \"$1\" '" + heard + "'\n"
	if err := os.WriteFile(filepath.Join(dir, "afplay"), []byte(script), 0o755); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir)
	done, err := Speak("Hello.")
	if err != nil {
		t.Fatal(err)
	}
	if err := <-done; err != nil {
		t.Fatal(err)
	}
	got, err := os.ReadFile(heard)
	if err != nil {
		t.Fatal(err)
	}
	want, _ := Wav("Hello.")
	if !bytes.Equal(got, want) {
		t.Fatal("the player did not get the sentence")
	}
	t.Setenv("PATH", t.TempDir())
	done, err = Speak("Hello.")
	if err != nil {
		t.Fatal(err)
	}
	if err := <-done; err == nil {
		t.Fatal("no error without a player")
	}
}
