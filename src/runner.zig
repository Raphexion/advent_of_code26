// The `main` of every day.
//
// build.zig compiles this file once per day, with that day's source as the
// module "day" and its input.txt embedded as the module "input". A day only
// exports its parts:
//
//     pub fn part1(ctx: aoc.Context) !T
//     pub fn part2(ctx: aoc.Context) !T
//
// A part that isn't there yet is reported as "not solved yet". A day that
// still has its own `pub fn main` and no `part1` is run the old way, through
// its `main`.
//
// Usage: day_YYYY_NN [1|2] [--bench] [INPUT_FILE]
//
//   day_2026_03                 both parts, part 1 first, each timed once
//   day_2026_03 2               only part 2
//   day_2026_03 --bench         run each part many times; report min and median
//   day_2026_03 1 example.txt   part 1 on another input
//
// Times are measured inside the program on the monotonic clock, with
// nanosecond resolution, and shown in µs below 1 ms and in ms above.

const std = @import("std");
const Io = std.Io;
const aoc = @import("aoc");
const day = @import("day");
const embedded_input: []const u8 = @import("input").text;
const options = @import("options");

/// Benchmark limits per part: stop at whichever comes first.
const bench_max_runs = 10_000;
const bench_budget_ns = std.time.ns_per_s;

const usage = "usage: day_YYYY_NN [1|2] [--bench] [INPUT_FILE]\n";

const Args = struct {
    part: ?u8 = null, // null: both
    bench: bool = false,
    input_path: ?[]const u8 = null,
};

pub fn main(init: std.process.Init) !void {
    var out_buffer: [1024]u8 = undefined;
    var out_file = Io.File.stdout().writer(init.io, &out_buffer);
    const out: Out = .{ .term = .{
        .writer = &out_file.interface,
        .mode = try .detect(
            init.io,
            Io.File.stdout(),
            init.environ_map.get("NO_COLOR") != null,
            init.environ_map.get("CLICOLOR_FORCE") != null,
        ),
    } };

    if (!@hasDecl(day, "part1") and @hasDecl(day, "main")) return runLegacy(init, out);

    const args = parseArgs(try init.minimal.args.toSlice(init.arena.allocator())) catch {
        std.debug.print(usage, .{});
        std.process.exit(2);
    };

    const input = if (args.input_path) |path|
        try Io.Dir.cwd().readFileAlloc(init.io, path, init.arena.allocator(), .unlimited)
    else
        embedded_input;

    var log_buffer: [1024]u8 = undefined;
    var log_file = Io.File.stderr().writer(init.io, &log_buffer);
    var discard_buffer: [256]u8 = undefined;
    var discard: Io.Writer.Discarding = .init(&discard_buffer);

    const ctx: aoc.Context = .{
        .gpa = init.gpa,
        .io = init.io,
        .input = input,
        .log = if (args.bench) &discard.writer else &log_file.interface,
    };

    try out.title(if (args.bench) "benchmark" else null, args.input_path);

    // First the answers, on their own: run each part once, timed. On a
    // benchmark this is also the warm-up run.
    var first_ns: [2]?u64 = .{ null, null };
    inline for (.{ "part1", "part2" }, 0..) |name, i| {
        if (args.part == null or args.part.? == i + 1) {
            if (@hasDecl(day, name)) {
                first_ns[i] = try runOnce(init, out, ctx, i + 1, @field(day, name));
            } else {
                try out.notSolved(i + 1);
            }
        }
    }

    // Then the times, in a table of their own.
    try out.w().writeByte('\n');
    if (args.bench) {
        try out.header(&.{ "part", "min", "median", "runs" });
    } else {
        try out.header(&.{ "part", "time" });
    }
    inline for (.{ "part1", "part2" }, 0..) |name, i| {
        if (!@hasDecl(day, name)) continue; // a part not written yet
        if (first_ns[i]) |ns| {
            try out.partNumber(i + 1);
            if (args.bench) {
                try benchPart(init, out, ctx, @field(day, name));
            } else {
                try out.time(ns);
            }
            try out.end();
        }
    }
}

fn parseArgs(argv: []const [:0]const u8) !Args {
    var args: Args = .{};
    for (argv[1..]) |arg| {
        if (std.mem.eql(u8, arg, "--bench")) {
            args.bench = true;
        } else if (std.mem.eql(u8, arg, "1") or std.mem.eql(u8, arg, "2")) {
            args.part = arg[0] - '0';
        } else if (arg.len > 0 and arg[0] != '-' and args.input_path == null) {
            args.input_path = arg;
        } else {
            return error.BadArgs;
        }
    }
    return args;
}

/// Run a part once, print its answer and return how long it took.
fn runOnce(init: std.process.Init, out: Out, ctx: aoc.Context, n: usize, part: anytype) !u64 {
    const start = Io.Timestamp.now(init.io, .awake);
    const answer = try part(ctx);
    const elapsed = nanos(start.untilNow(init.io, .awake));
    defer freeAnswer(ctx.gpa, answer);

    try ctx.log.flush(); // the part's debug output goes above its answer
    try out.answer(n, answer);
    return elapsed;
}

/// Run a part many times and print the minimum and median time, and how
/// many runs that was.
fn benchPart(init: std.process.Init, out: Out, ctx: aoc.Context, part: anytype) !void {
    const times = try init.arena.allocator().alloc(u64, bench_max_runs);
    var runs: usize = 0;
    var total: u64 = 0;
    while (runs < bench_max_runs and total < bench_budget_ns) : (runs += 1) {
        const start = Io.Timestamp.now(init.io, .awake);
        const answer = try part(ctx);
        // Without this, ReleaseFast may drop work whose result is never used.
        std.mem.doNotOptimizeAway(answer);
        times[runs] = nanos(start.untilNow(init.io, .awake));
        freeAnswer(ctx.gpa, answer);
        total += times[runs];
    }

    const done = times[0..runs];
    std.mem.sort(u64, done, {}, std.sort.asc(u64));
    try out.time(done[0]);
    try out.time(done[runs / 2]);
    try out.runs(runs);
}

/// A day that still has its own `main`: time the whole of it.
fn runLegacy(init: std.process.Init, out: Out) !void {
    const start = Io.Timestamp.now(init.io, .awake);
    try day.main(init);
    const elapsed = nanos(start.untilNow(init.io, .awake));

    try out.title("not migrated", null);
    try out.header(&.{ "", "whole main" });
    try out.partNumber(null);
    try out.time(elapsed);
    try out.end();
}

fn nanos(d: Io.Duration) u64 {
    return @intCast(d.toNanoseconds());
}

/// Column widths of the table, not counting the two spaces between columns.
const widths = .{ .part = 4, .time = 12, .runs = 6 };

/// What goes to stdout: the answers on their own, then a table of times.
/// With colors when stdout is a terminal. Set NO_COLOR to turn them off,
/// CLICOLOR_FORCE to keep them when piping.
///
///   2026 day 03  fast  benchmark
///
///   Part 1: 347
///   Part 2: 1579
///
///   part           min        median    runs
///      1    446.660 µs    448.530 µs    2210
///      2     18.174 ms     18.393 ms      55
const Out = struct {
    term: Io.Terminal,

    fn w(o: Out) *Io.Writer {
        return o.term.writer;
    }

    fn flush(o: Out) !void {
        try o.w().flush();
    }

    /// "2026 day 03  fast  [extra]  [input file]", and an empty line.
    fn title(o: Out, extra: ?[]const u8, input_path: ?[]const u8) !void {
        // options.id is "YYYY_NN".
        try o.term.setColor(.bold);
        try o.w().print("{s} day {s}", .{ options.id[0..4], options.id[5..] });
        try o.term.setColor(.reset);

        // Debug timings are not worth comparing, so say so in yellow.
        try o.term.setColor(if (std.mem.eql(u8, options.optimize, "debug")) .yellow else .green);
        try o.w().print("  {s}", .{options.optimize});
        try o.term.setColor(.reset);

        try o.term.setColor(.cyan);
        if (extra) |e| try o.w().print("  {s}", .{e});
        if (input_path) |p| try o.w().print("  {s}", .{p});
        try o.term.setColor(.reset);
        try o.w().writeAll("\n\n");
        try o.flush();
    }

    /// Column names, dimmed and right-aligned over their columns.
    fn header(o: Out, names: []const []const u8) !void {
        try o.term.setColor(.dim);
        for (names, 0..) |name, i| {
            const width: usize = switch (i) {
                0 => widths.part,
                else => if (std.mem.eql(u8, name, "runs")) widths.runs else widths.time,
            };
            try o.w().splatByteAll(' ', 2 + (width -| name.len));
            try o.w().writeAll(name);
        }
        try o.term.setColor(.reset);
        try o.w().writeByte('\n');
    }

    fn partNumber(o: Out, n: ?usize) !void {
        try o.term.setColor(.bold);
        if (n) |number| {
            try o.w().print("  {d: >4}", .{number});
        } else {
            try o.w().splatByteAll(' ', 2 + widths.part);
        }
        try o.term.setColor(.reset);
    }

    /// "Part 1: 347", the answer in bold.
    fn answer(o: Out, n: usize, value: anytype) !void {
        try o.w().print("Part {d}: ", .{n});
        try o.term.setColor(.bold);
        if (comptime isString(@TypeOf(value))) {
            try o.w().print("{s}", .{value});
        } else {
            try o.w().print("{any}", .{value});
        }
        try o.term.setColor(.reset);
        try o.end();
    }

    fn notSolved(o: Out, n: usize) !void {
        try o.w().print("Part {d}: ", .{n});
        try o.term.setColor(.dim);
        try o.w().writeAll("not solved yet");
        try o.term.setColor(.reset);
        try o.end();
    }

    /// A time, green below 1 ms, yellow below 1 s, red from there.
    fn time(o: Out, ns: u64) !void {
        const color: Io.Terminal.Color = if (ns < std.time.ns_per_ms)
            .green
        else if (ns < std.time.ns_per_s)
            .yellow
        else
            .red;
        try o.w().writeAll("  ");
        try o.term.setColor(color);
        try o.w().print("{f}", .{aoc.Time{ .ns = ns }});
        try o.term.setColor(.reset);
    }

    fn runs(o: Out, count: usize) !void {
        try o.term.setColor(.dim);
        try o.w().print("  {d: >6}", .{count});
        try o.term.setColor(.reset);
    }

    fn end(o: Out) !void {
        try o.w().writeByte('\n');
        try o.flush();
    }
};

fn freeAnswer(gpa: std.mem.Allocator, answer: anytype) void {
    if (comptime isString(@TypeOf(answer))) gpa.free(answer);
}

fn isString(comptime T: type) bool {
    return switch (@typeInfo(T)) {
        .pointer => |p| p.size == .slice and p.child == u8,
        else => false,
    };
}
