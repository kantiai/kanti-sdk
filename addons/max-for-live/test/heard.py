"""heard.py WAV SENTENCES: is there a voice in the recording, in that many parts?"""
import array
import sys
import wave

with wave.open(sys.argv[1]) as w:
    rate, ch, size = w.getframerate(), w.getnchannels(), w.getsampwidth()
    raw = w.readframes(w.getnframes())
assert size in (2, 3), size
pcm = array.array("h", raw if size == 2 else b"".join(raw[i + 1:i + 3] for i in range(0, len(raw), 3)))[::ch]
step = rate // 20
loud = [max(map(abs, pcm[i:i + step])) > 500 for i in range(0, len(pcm) - step, step)]
gaps = "".join("#" if x else "." for x in loud)
parts = [p for p in gaps.replace("...", " ").split() if "#" in p]
print(f"{len(pcm) / rate:.1f} s at {rate} Hz\n{gaps}\n{sum(loud) / 20:.1f} s of voice in {len(parts)} parts")
span = gaps.strip(".")
print(f"{len(span) / 20:.1f} s from the first to the last sound")
assert len(span) >= 20 * float(sys.argv[3]) and len(parts) >= int(sys.argv[2])
