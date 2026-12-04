const std = @import("std");

const Year = struct { year: u16, days: u8 };

// Bump `days` when you add src/YYYY/day_NN.zig.
const years = [_]Year{
    .{ .year = 2025, .days = 1 },
    .{ .year = 2026, .days = 4 },
};

// This file does not build anything by itself. It describes a graph of steps.
// `zig build <name>` starts at the named step, follows its `dependOn` arrows,
// and does only the steps it reaches. Check with `--summary all`.
//
// Named steps (what you can type):
//   zig build                  install every day into zig-out/bin
//   zig build YYYY_NN          compile and run one day (args after --)
//   zig build test_YYYY_NN     test one day
//   zig build test_YYYY        test one year
//   zig build test_aoc         test the shared module (src/root.zig)
//   zig build test             test everything (src/root.zig + every day)
//   zig build time_YYYY_NN     benchmark one day (ReleaseFast by default)
//
// Each day's executable has src/runner.zig as its `main`, with the day's file
// imported as "day". The runner calls the day's `part1` and `part2`; see the
// top of src/runner.zig for the command line, e.g.
//   zig build 2026_03 -- 2 --bench
//   ./zig-out/bin/day_2026_03 1 example.txt
//
// The day's src/YYYY/day_NN/input.txt is embedded into its executable by the
// runner, so the installed binaries run from anywhere. Other files (examples
// for tests) the day embeds itself: @embedFile("day_NN/example_1.txt").
//
// The time_* steps build each day again with -Dtime-optimize (default
// ReleaseFast), whatever -Doptimize says, so `zig build 2026_03` stays a quick
// Debug build and `zig build time_2026_03` measures the fast one, by running
// the runner with --bench. Timing is per day (and per part) only: a total for
// a year or for everything would mean nothing.

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const time_optimize = b.option(
        std.builtin.OptimizeMode,
        "time-optimize",
        "Optimize mode for the time_* steps (default: fast)",
    ) orelse .fast;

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

    // A second copy of the shared module for the timing builds, so it can
    // use a different optimize mode from the normal builds.
    const aoc_timed = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = time_optimize,
    });

    for (years) |y| {
        const test_year = b.step(b.fmt("test_{d}", .{y.year}), b.fmt("Test all of {d}", .{y.year}));

        for (1..y.days + 1) |day| {
            const d: Day = .{
                .id = b.fmt("{d}_{d:0>2}", .{ y.year, day }), // "2026_01"
                .src = b.path(b.fmt("src/{d}/day_{d:0>2}.zig", .{ y.year, day })),
                .input = embedInput(b, b.path(b.fmt("src/{d}/day_{d:0>2}/input.txt", .{ y.year, day }))),
            };

            // Compile the day into an executable. Nothing happens unless a step
            // below depends on it. The year is in the name so zig-out/bin has
            // no clashes (day_2025_01, day_2026_01, ...).
            const exe = dayExe(b, d, target, optimize, aoc, b.fmt("day_{s}", .{d.id}));

            // `zig build` -> copy this executable into zig-out/bin.
            b.installArtifact(exe);

            // `zig build YYYY_NN -- args` -> run this executable (it compiles it
            // first). Don't depend on the install step: that would compile every day.
            const run_exe = b.addRunArtifact(exe);
            run_exe.addPassthruArgs();
            const run_step = b.step(d.id, b.fmt("Run {d} day {d:0>2}", .{ y.year, day }));
            run_step.dependOn(&run_exe.step);

            // Compile the test blocks in the day's file, then run them from
            // `test_YYYY_NN` (this day), `test_YYYY` (this year) and `test` (everything).
            const exe_tests = b.addTest(.{ .root_module = dayModule(b, d, target, optimize, aoc) });
            const run_exe_tests = b.addRunArtifact(exe_tests);
            const test_step = b.step(b.fmt("test_{s}", .{d.id}), b.fmt("Test {d} day {d:0>2}", .{ y.year, day }));
            test_step.dependOn(&run_exe_tests.step);
            test_year.dependOn(&run_exe_tests.step);
            test_all.dependOn(&run_exe_tests.step);

            // `zig build time_YYYY_NN -- args` -> the same runner, built with
            // `time_optimize` and run with --bench.
            const time_exe = dayExe(b, d, target, time_optimize, aoc_timed, b.fmt("time_{s}", .{d.id}));
            const time_step = b.step(b.fmt("time_{s}", .{d.id}), b.fmt("Benchmark {d} day {d:0>2}", .{ y.year, day }));
            const run_time = b.addRunArtifact(time_exe);
            run_time.addArg("--bench");
            run_time.addPassthruArgs();
            time_step.dependOn(&run_time.step);
        }
    }
}

const Day = struct {
    id: []const u8, // "2026_01"
    src: std.Build.LazyPath, // src/2026/day_01.zig
    input: std.Build.LazyPath, // a generated input.zig next to a copy of input.txt
};

// A module whose `text` is the contents of `input_txt`. @embedFile can only
// reach files next to (or below) the file that uses it, so this copies
// input.txt into a generated folder with a one-line input.zig beside it.
fn embedInput(b: *std.Build, input_txt: std.Build.LazyPath) std.Build.LazyPath {
    const files = b.addWriteFiles();
    _ = files.addCopyFile(input_txt, "input.txt");
    return files.add("input.zig", "pub const text = @embedFile(\"input.txt\");\n");
}

// The day's source, with the shared module.
fn dayModule(
    b: *std.Build,
    d: Day,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    aoc: *std.Build.Module,
) *std.Build.Module {
    return b.createModule(.{
        .root_source_file = d.src,
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "aoc", .module = aoc },
        },
    });
}

// src/runner.zig as `main`, with the day, its input and its id.
fn dayExe(
    b: *std.Build,
    d: Day,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    aoc: *std.Build.Module,
    name: []const u8,
) *std.Build.Step.Compile {
    const options = b.addOptions();
    options.addOption([]const u8, "id", d.id);
    options.addOption([]const u8, "optimize", @tagName(optimize));

    return b.addExecutable(.{
        .name = name,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/runner.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "aoc", .module = aoc },
                .{ .name = "day", .module = dayModule(b, d, target, optimize, aoc) },
                .{ .name = "input", .module = b.createModule(.{ .root_source_file = d.input }) },
                .{ .name = "options", .module = options.createModule() },
            },
        }),
    });
}
