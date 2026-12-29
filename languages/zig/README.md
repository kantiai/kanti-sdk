# kanti-tts for Zig

This Zig package (`kanti`) compiles the Kanti Tiny engine and voice (254 KB) and the thread-safe `libkanti` wrapper through `build.zig`. It is written for Zig 0.14.

## Install

Clone the repository next to your project:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
```

Add the package to `build.zig.zon`:

```zig
.dependencies = .{
    .kanti_tts = .{ .path = "../kanti-sdk/languages/zig" },
},
```

Then import the module in `build.zig`:

```zig
const kanti = b.dependency("kanti_tts", .{ .target = target, .optimize = optimize });
exe.root_module.addImport("kanti", kanti.module("kanti"));
```

## Example

```zig
const std = @import("std");
const kanti = @import("kanti");

pub fn main() !void {
    try kanti.wavToFile(std.heap.page_allocator, "Your coffee is ready.", "kanti.wav", null);
}
```

## Build from source and test

```sh
cd languages/zig && zig build test
```

## API

- `kanti.sample_rate` is `24000`; `kanti.default_seed` is `0x5EED1234`.
- `kanti.say(allocator, text, seed)` returns `[]i16` (24 kHz mono PCM).
- `kanti.stream(allocator, text, seed, ctx, callback)` delivers chunks of up to 192 samples; return `false` to abort early.
- `kanti.wav(allocator, text, seed)` returns WAV `[]u8`.
- `kanti.wavToFile(allocator, text, path, seed)` writes a WAV file atomically.
- Empty or whitespace-only text returns `error.EmptyText`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
