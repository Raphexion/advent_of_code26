const std = @import("std");
const Io = std.Io;

const text_fixture_1 = @embedFile("fixtures/text_fixture_1.txt");
const text_fixture_2 = @embedFile("fixtures/text_fixture_2.txt");
const text_fixture_3 = @embedFile("fixtures/text_fixture_3.txt");
const text_fixture_4 = @embedFile("fixtures/text_fixture_4.txt");
const text_fixture_5 = @embedFile("fixtures/text_fixture_5.txt");

/// What src/runner.zig hands to a day's `part1` and `part2`:
///
///     pub fn part1(ctx: aoc.Context) !T
///
/// T is what gets printed: an integer, or a string. A string must be
/// allocated with `ctx.gpa`; the runner frees it.
pub const Context = struct {
    /// General purpose allocator. Leak-checked in Debug builds.
    gpa: std.mem.Allocator,
    io: Io,
    /// The puzzle input: the day's input.txt, or the file given on the
    /// command line.
    input: []const u8,
    /// For debug output from inside a part. Goes to stderr on a normal run
    /// and is thrown away when benchmarking, so printing costs nothing then.
    log: *Io.Writer,
};

/// A duration printed in µs below 1 ms and in ms from there, always with
/// three decimals and its unit, right-aligned so columns line up.
pub const Time = struct {
    ns: u64,

    pub fn format(t: Time, w: *Io.Writer) Io.Writer.Error!void {
        const scale: u64, const unit = if (t.ns < std.time.ns_per_ms)
            .{ 1, "µs" }
        else
            .{ 1000, "ms" };
        // Whole units and thousandths of the unit (µs: ns; ms: µs).
        const fine = t.ns / scale;
        var buf: [32]u8 = undefined;
        const text = std.fmt.bufPrint(&buf, "{d}.{d:0>3}", .{ fine / 1000, fine % 1000 }) catch unreachable;
        try w.splatByteAll(' ', 9 -| text.len);
        try w.print("{s} {s}", .{ text, unit });
    }
};

pub fn linesIterator(text: []const u8) std.mem.SplitIterator(u8, .scalar) {
    const trimmed = std.mem.trimEnd(u8, text, "\n");
    return std.mem.splitScalar(u8, trimmed, '\n');
}

pub fn alphabet(allocator: std.mem.Allocator, text: []const u8, skip: []const u8) ![]u8 {
    var seen: std.StaticBitSet(256) = .empty;

    for (text) |ch| seen.set(ch);
    for (skip) |ch| seen.unset(ch);

    var result = try allocator.alloc(u8, seen.count());

    var it = seen.iterator(.{});
    var ii: usize = 0;
    while (it.next()) |ch| : (ii += 1) {
        result[ii] = @intCast(ch);
    }

    return result;
}

pub fn toMatrix(allocator: std.mem.Allocator, text: []const u8) ![][]const u8 {
    // Let's trim the text input so we don't have extra newlines, which are common in files on disk
    const trimmed = std.mem.trimEnd(u8, text, "\r\n");

    // Prepare to save the data row/line-by-row
    var rows: std.ArrayList([]const u8) = .empty;

    var lines = linesIterator(trimmed);
    while (lines.next()) |line| {
        try rows.append(allocator, line);
    }

    return rows.toOwnedSlice(allocator);
}

test "Time picks µs below 1 ms and ms above" {
    var buf: [64]u8 = undefined;
    try std.testing.expectEqualStrings("   24.512 µs", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 24_512 }}));
    try std.testing.expectEqualStrings("  999.999 µs", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 999_999 }}));
    try std.testing.expectEqualStrings("    1.000 ms", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 1_000_000 }}));
    try std.testing.expectEqualStrings("38236.512 ms", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 38_236_512_000 }}));
}

test "can split input into simple lines" {
    var iter = linesIterator(text_fixture_1);

    try std.testing.expectEqualStrings("L3", iter.next().?);
    try std.testing.expectEqualStrings("R19", iter.next().?);
    try std.testing.expectEqualStrings("R14", iter.next().?);
}

test "can find the alphabet of different inputs" {
    try expectAlphabet("ABBBABB", "AB");
    try expectAlphabet("ABBBABi", "ABi");
    try expectAlphabet("", "");
}

test "it can create a Grid from input" {
    const allocator = std.testing.allocator;
    const grid = try toMatrix(allocator, text_fixture_2);
    defer allocator.free(grid);

    try std.testing.expectEqual(grid.len, 3);
    try std.testing.expectEqual(grid[0].len, 4);

    const expected: []const []const u8 = &.{
        "AAAA",
        "BBBB",
        "CCCC",
    };

    try std.testing.expectEqualDeep(expected, grid);
}

fn expectAlphabet(text: []const u8, expected: []const u8) !void {
    const allocator = std.testing.allocator;
    const result = try alphabet(allocator, text, "");
    defer allocator.free(result);
    try std.testing.expectEqualStrings(expected, result);
}
