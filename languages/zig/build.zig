const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .ReleaseFast });

    const c_flags = &[_][]const u8{
        "-O3",
        "-std=c99",
        "-ffp-contract=off",
        "-DKT_WEIGHTS=\"kt_weights.h\"",
    };

    const libkanti = b.addStaticLibrary(.{
        .name = "kanti",
        .target = target,
        .optimize = optimize,
    });
    libkanti.linkLibC();
    libkanti.addIncludePath(b.path("../c/include"));
    libkanti.addIncludePath(b.path("../engine"));
    libkanti.addCSourceFiles(.{
        .files = &[_][]const u8{
            "../c/src/kanti_lib.c",
            "../engine/kt.c",
            "../engine/g2p.c",
        },
        .flags = c_flags,
    });

    const kanti_mod = b.addModule("kanti", .{
        .root_source_file = b.path("src/kanti.zig"),
        .target = target,
        .optimize = optimize,
    });
    kanti_mod.addIncludePath(b.path("../c/include"));
    kanti_mod.linkLibrary(libkanti);

    const example_exe = b.addExecutable(.{
        .name = "kanti_example",
        .root_source_file = b.path("example/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    example_exe.root_module.addImport("kanti", kanti_mod);
    b.installArtifact(example_exe);

    const run_example = b.addRunArtifact(example_exe);
    if (b.args) |args| run_example.addArgs(args);
    b.step("example", "Run the Kanti Tiny Zig example").dependOn(&run_example.step);

    const test_exe = b.addTest(.{
        .root_source_file = b.path("test/test_kanti.zig"),
        .target = target,
        .optimize = optimize,
    });
    test_exe.root_module.addImport("kanti", kanti_mod);
    const run_tests = b.addRunArtifact(test_exe);
    b.step("test", "Run 50-sentence sample-for-sample tests").dependOn(&run_tests.step);
}
