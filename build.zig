const std = @import("std");

const Year = struct { year: u16, days: u8 };

// Bump `days` when you add src/YYYY/day_NN.zig.
const years = [_]Year{
    .{ .year = 2025, .days = 1 },
    .{ .year = 2026, .days = 3 },
};

// This file does not build anything by itself. It describes a graph of steps.
// `zig build <name>` starts at the named step, follows its `dependOn` arrows,
// and does only the steps it reaches. Check with `--summary all`.
//
// Named steps (what you can type):
//   zig build                  install every day into zig-out/bin
//   zig build YYYY_NN          compile and run one day
//   zig build test_YYYY_NN     test one day
//   zig build test_YYYY        test one year
//   zig build test_aoc         test the shared module (src/root.zig)
//   zig build test             test everything (src/root.zig + every day)
//
// Inputs and examples live next to the day, in src/YYYY/day_NN/, and are
// embedded by the day itself: @embedFile("day_NN/input.txt"). Nothing here
// needs to know about them.

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const test_all = b.step("test", "Test everything");

    // The shared module that every day of every year imports as @import("aoc").
    const aoc = b.addModule("aoc", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Compile the test blocks in src/root.zig, then run them from
    // `test_aoc` (just the shared module) and `test` (everything).
    const aoc_tests = b.addTest(.{ .root_module = aoc });
    const run_aoc_tests = b.addRunArtifact(aoc_tests);
    const test_aoc = b.step("test_aoc", "Test the shared module (src/root.zig)");
    test_aoc.dependOn(&run_aoc_tests.step);
    test_all.dependOn(&run_aoc_tests.step);

    for (years) |y| {
        const test_year = b.step(b.fmt("test_{d}", .{y.year}), b.fmt("Test all of {d}", .{y.year}));

        for (1..y.days + 1) |day| {
            const id = b.fmt("{d}_{d:0>2}", .{ y.year, day }); // "2026_01"

            // The day's source, with the shared module.
            const mod = b.createModule(.{
                .root_source_file = b.path(b.fmt("src/{d}/day_{d:0>2}.zig", .{ y.year, day })),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "aoc", .module = aoc },
                },
            });

            // Compile the day into an executable. Nothing happens unless a step
            // below depends on it. The year is in the name so zig-out/bin has
            // no clashes (day_2025_01, day_2026_01, ...).
            const exe = b.addExecutable(.{
                .name = b.fmt("day_{s}", .{id}),
                .root_module = mod,
            });

            // `zig build` -> copy this executable into zig-out/bin.
            b.installArtifact(exe);

            // `zig build YYYY_NN -- args` -> run this executable (it compiles it
            // first). Don't depend on the install step: that would compile every day.
            const run_exe = b.addRunArtifact(exe);
            run_exe.addPassthruArgs();
            const run_step = b.step(id, b.fmt("Run {d} day {d:0>2}", .{ y.year, day }));
            run_step.dependOn(&run_exe.step);

            // Compile the test blocks in the day's file, then run them from
            // `test_YYYY_NN` (this day), `test_YYYY` (this year) and `test` (everything).
            const exe_tests = b.addTest(.{ .root_module = mod });
            const run_exe_tests = b.addRunArtifact(exe_tests);
            const test_step = b.step(b.fmt("test_{s}", .{id}), b.fmt("Test {d} day {d:0>2}", .{ y.year, day }));
            test_step.dependOn(&run_exe_tests.step);
            test_year.dependOn(&run_exe_tests.step);
            test_all.dependOn(&run_exe_tests.step);
        }
    }
}
