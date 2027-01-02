# Changelog

## 1.1.0 (3 January 2027)

Every package that runs on a computer, a phone or in a browser carries the newest engine, [Kanti Tiny 1.1.2](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md): the same voice, made several times faster. The packages themselves now all have one number, 1.1.0.

- **Same sound.** The 50 reference sentences give the same samples as in 1.0.4, on every path.
- **Faster on computers and phones.** On one thread of an Apple M4 the 50 reference sentences, 128.5 seconds of speech, take 0.3 seconds instead of 1.9. The engine picks AVX2 or the ARM dot product when the processor has it, and SSE2 or plain NEON when not. There is nothing to switch on.
- **Faster in the browser too.** The npm package keeps its three WebAssembly builds, and the worker picks the fastest one the browser can run. In Node on an Apple M4 the 50 reference sentences take 0.33 seconds (1.0.4: 0.41).
- **Add-ons and games too.** They still had the 1.0.1 to 1.0.4 voice. Now they also read dates, times, fractions, prices, units and accented letters as the other packages do.
- **Two new engine files.** If you copy the engine into your own project, add `kt_fast.inc` and `kt_simd.inc`. `kt_wasm.inc` is gone.
- **Memory.** The fast paths use about 0.9 MB more RAM. `-DKT_NO_FAST` keeps the portable C. 32-bit ARM, 32-bit x86 and the Microsoft compiler always use the portable C.

Apps with React Native, Capacitor or Flutter must be built again after the update, because their native part has changed.

The `boards` folders carry the same source files. What they compile to is the same as in 1.0.4.

## 1.0.4 (1 January 2027)

The npm and Python packages, the containers, and every phone, language and board folder that builds from source carry the [Kanti Tiny 1.0.4](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md) engine. The React Native and Capacitor packages with it are 1.0.5. Add-ons and games that ship a ready-made voice file still carry 1.0.1.

**Better reading.** 1.0.2 read some short lines worse than 1.0.1. They are right again:

- `10-20kg` is "ten to twenty kilograms".
- A timer of `45:30` is "forty five thirty", and `45:00` is "forty five", without "o'clock".
- `the CPU's fan`, `Schedule IV`, "the sensor read 20 degrees", "I am content to wait" and "live album" sound right.

New in 1.0.4:

- `Page 1/10` is "one of ten" and `Room 1/8` is "one eight". `5/8 inch`, `1/32`, `3/4in` and `6/8 time` are read as people say them.
- "The answer is no. 3 tries left." keeps its "no". `max.`, `fig.`, `est.` and `ref.` are short forms only where a short form fits.

The voice, the options and the 50 reference sentences give the same samples as before. Apps with React Native or Capacitor must be built again after the update, because their native part has changed.

The `boards` folders carry the same source files. What they compile to is the same as in 1.0.3.

## 1.0.3 (1 January 2027)

Only the folders in [`boards`](boards) change. They carry the [Kanti Tiny 1.0.3](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md) engine, which reads short lines on a microcontroller right again:

- `1/2 cup`, `No. 5`, `ext. 204` and `=` are "one half cup", "number five", "extension two hundred four" and "equals". In 1.0.2 a chip said "one two" and "no. five", and left out the `=`.
- `10-20kg` is a range again, `45:30` is a time and not a ratio, and `the CPU's`, `Schedule IV`, "the sensor read 20 degrees" and "live album" sound right.

The voice and the memory it uses are the same. It takes 257,409 bytes on an ESP32-S3 with the fast options, 66 fewer than before, and still 251 KB.

The npm and Python packages, the containers and the phone, desktop and language packages stay at 1.0.2. Their copy of the engine source is updated too, but it compiles to the same code. They always read these lines with the full set of rules.

## 1.0.2 (1 January 2027)

The npm and Python packages, the C library, and every phone, language and board folder that builds from source carry the [Kanti Tiny 1.0.2](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md) engine. The React Native and Capacitor packages with it are 1.0.4. Add-ons and games that ship a ready-made voice file still carry 1.0.1.

- **Speaking speed.** An optional `speed` from 0.5 to 2 in npm, Python, Android, Swift, React Native and Capacitor. The pitch stays the same. Without it, or at 1, every sample is the same as before. The speed control in the engine was contributed by [gtxaspec](https://github.com/gtxaspec).
- **Faster in the browser.** The npm package now holds three WebAssembly builds, and the worker picks the fastest one the browser can run. All three give the same samples. The package grows for it, from 258 KB to 430 KB. Draws on [warp-tts](https://github.com/chuanqisun/warp-tts) by [Chuanqi Sun](https://github.com/chuanqisun).
- **Better reading.** Dates, times with seconds, ratios, fractions, math signs, prices, web and network addresses, units and more accented letters. Prices and negative readings were contributed by [langrenlibai](https://github.com/langrenlibai). Accented letters were reported by [rxolve](https://github.com/rxolve), and network addresses, seconds and device initials by [gtxaspec](https://github.com/gtxaspec).
- **Overlong lines.** The engine refuses a line over 1,023 phoneme IDs before the first sample. It used to drop the last words without a sign. The npm and Python packages split long texts for you, as before. Android, Swift, React Native, Capacitor, the C library and the speech server now do it too.
- **Boards.** Faster code for Teensy 4.1, STM32H7, Pico 2 and ESP32-S3. The ESP-IDF component now uses the vector units and both cores of ESP32-S3 and ESP32-P4, and then calls your sink function from a task on the second core. Turn that off with `KANTI_TWO_CORES`. The vector code of the ESP32-P4 was corrected by [iboguslavsky](https://github.com/iboguslavsky), and [justinmclean](https://github.com/justinmclean) measured the ESP32-S3 with PSRAM.
- **Size.** 251 KB on a chip: 257,475 bytes on an ESP32-S3 with the fast options.

The 50 reference sentences give the same samples as 1.0.1. Sentences with the dates, signs and addresses above are read better, so they sound different. React Native and Capacitor apps must be built again after the update, because their native part has changed.

## 1.0.1 (30 December 2026)

Every package, board and add-on carries the [Kanti Tiny 1.0.1](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md) engine.

- **Lines end cleanly.** The last 56 ms after a mark such as `.`, `?` or `,` are silent. A line without a mark at its end is read as if it had a full stop.
- **Version numbers.** `1.2.3` is read as "one point two point three". Contributed by [rsiqueira](https://github.com/rsiqueira).
- **Accented letters.** Words such as café and naïve keep every letter. Contributed by [rsiqueira](https://github.com/rsiqueira).
- **Python.** A failed `write_wav` leaves the file that was there as it was.

The calls and options are the same as before. The samples of every line are new, because every line has a new ending.

## 1.0.0 (29 December 2026)

- First public version.
