# Changelog

## 1.0.1 (30 December 2026)

Every package, board and add-on carries the [Kanti Tiny 1.0.1](https://github.com/kantiai/kanti-tts/blob/main/CHANGELOG.md) engine.

- **Lines end cleanly.** The last 56 ms after a mark such as `.`, `?` or `,` are silent. A line without a mark at its end is read as if it had a full stop.
- **Version numbers.** `1.2.3` is read as "one point two point three". Contributed by [rsiqueira](https://github.com/rsiqueira).
- **Accented letters.** Words such as café and naïve keep every letter. Contributed by [rsiqueira](https://github.com/rsiqueira).
- **Python.** A failed `write_wav` leaves the file that was there as it was.

The calls and options are the same as before. The samples of every line are new, because every line has a new ending.

## 1.0.0 (29 December 2026)

- First public version.
