"""check.py FILE: the saved audio is a good 24 kHz file and holds five sentences with pauses."""
import array
import sys
import wave

with wave.open(sys.argv[1]) as w:
    assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 2, 24000)
    pcm = array.array("h", w.readframes(w.getnframes()))
loud = [max(map(abs, pcm[i:i + 2400])) > 400 for i in range(0, len(pcm) - 2400, 2400)]
runs = sum(1 for a, b in zip([False] + loud, loud) if b and not a)
print(f"{len(pcm) / 24000:.1f} s, {sum(loud) / 10:.1f} s of voice in {runs} parts")
assert sum(loud) > 80 and runs >= 5 and not any(pcm[-2400:])
