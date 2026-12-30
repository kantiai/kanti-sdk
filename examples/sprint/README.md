# Can your oldest computer beat 9.808 seconds?

Kanti Tiny makes three lines of English speech. The clock stops when the last samples arrive. Can your computer make the voice faster than it can talk?

## Run it in C

The race stays on the voice it started with, Kanti Tiny 1.0.0, so that every run can be compared. Check out its tag, then run this command from the root of the SDK with Make and a C99 compiler.

```sh
git checkout sprint-v1
make -C examples/sprint run
```

Here is one run on an Apple M4 with Apple clang 17 and the flags in the [Makefile](Makefile). The three columns give the line number, sample count and checksum.

```text
sprint-v1 native | Kanti Tiny 24 kHz | SDK b3b1a1b4af8a7033f7c579476844b91dcd60866c
1 74112 1297264276
2 69504 306031322
3 91776 737569563
Made 9.808 seconds of speech in 0.134569000 seconds
```

The [first three sentences](../../test/sentences.txt) give [235,392 samples](../../test/expected.txt) in all. At 24,000 samples per second, they play for 9.808 seconds. A slower run counts too. The program prints a time only when all three counts and checksums match and the clock advances.

## Try another computer

To build the offline file, check out the `sprint-v1` tag as above and run `python3 examples/sprint/pack.py`. Open `examples/sprint/build/sprint.html` in a desktop browser. You can disconnect before you open it. Press **Race** to make the speech and hear it. **Replay** plays those same samples again.

**Copy challenge** gives you the edition, browser lane, time and official download link. Send that text to a friend. They can open their own copy of the file, paste the challenge and choose **Set target**. If the clipboard is blocked, copy the selected text by hand. A pasted time sets a target. It cannot verify a run.

The browser clock includes sample delivery and handling. On browsers that run the voice on the page, you see a replay of the three finish times after the run. Compare browser times separately from native times. Neither measures startup, playback quality or whether a device can keep up continuously.

## Port the timer

Copy [run.c](run.c) and take the SDK [engine](https://github.com/kantiai/kanti-sdk/tree/sprint-v1/engine) at the revision above. Build with the weight include and floating point settings in the Makefile. Replace `now_ns` with a monotonic clock that returns elapsed nanoseconds from a fixed origin, or a negative value on failure. For example, multiply a 64-bit microsecond counter by 1,000. Replace `main` with your board's output code. The call you need is small.

```c
Row rows[3];
int64_t elapsed = measure(now_ns, rows);
if (elapsed < 0) return 1;
```

The timer initializes the engine and warms it once with “Hello, I am Kanti.” before it starts. Each line gets its own call to `kt_say` with seed `0x5EED1234`. Leave the `sink(const int16_t *pcm, int count, void *user)` callback inside the timed work. It counts signed 16-bit samples and updates a 32-bit FNV-1a checksum, low byte first. Send the three rows and elapsed time to your display or serial port after `measure` returns.

To share a port, give the board and CPU family, build command, public source revision, three rows and elapsed time. If a friend sent you their run, link to their original comment and include your own output. Share source and instructions so others can build it.

## Build inputs

The file embeds the SDK's [worker](../../npm/src/worker.js), [voice](../../npm/voice.js) and [sample handling code](../../npm/core.js). Keep the [Apache licence](../../LICENSE), [notice](../../NOTICE) and [dictionary licence](../../CMUDICT-LICENSE) with the voice. The [fonts](fonts/) are the Bricolage Grotesque and IBM Plex files from [Kanti AI](https://kantiai.com/). Their Open Font Licences travel with the file too.
