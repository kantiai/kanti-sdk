const std = @import("std");
const kanti = @import("kanti");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    const text = if (args.len > 1) args[1] else "Your coffee is ready.";
    const out = if (args.len > 2) args[2] else "kanti.wav";

    try kanti.wavToFile(allocator, text, out, null);
    std.debug.print("Wrote {s} (kanti {s}, {d} Hz)\n", .{ out, kanti.version(), kanti.sample_rate });
}
