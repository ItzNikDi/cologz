const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const cologz_mod = b.addModule(
        "cologz",
        .{
            .root_source_file = b.path("src/cologz.zig"),
            .target = target,
            .optimize = optimize,
        },
    );

    const cologz_tests = b.addTest(.{
        .root_module = cologz_mod,
    });

    const run_tests = b.addRunArtifact(cologz_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_tests.step);
}
