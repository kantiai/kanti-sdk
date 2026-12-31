package main

import kantitts "github.com/kantiai/kanti-tts-tinygo"

func main() {
	n, err := kantitts.Stream("Hello.", kantitts.DefaultSeed, func([]int16) error { return nil })
	println(n, err == nil)
}
