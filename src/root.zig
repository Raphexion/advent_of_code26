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

pub fn lines(text: []const u8) std.mem.SplitIterator(u8, .scalar) {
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

pub const Grid = struct {
    data: []u8,
    rows: usize,
    cols: usize,

    pub fn init(allocator: std.mem.Allocator, text: []const u8) !Grid {
        const trimmed = std.mem.trimEnd(u8, text, "\r\n");

        var parts = std.mem.tokenizeAny(u8, trimmed, "\r\n");
        const cols: usize = (parts.next() orelse return error.EmptyInput).len;

        // We have already picked the first part, then count the rest
        var rows: usize = 1;
        while (parts.next()) |part| {
            if (part.len != cols) return error.MixedWidths;
            rows += 1;
        }

        // Allocate the memory as one block
        const data = try allocator.alloc(u8, cols * rows);

        // Let's copy over the data now
        var parts_again = std.mem.tokenizeAny(u8, trimmed, "\r\n");
        var offset: usize = 0;
        while (parts_again.next()) |part| {
            @memcpy(data[offset..][0..cols], part[0..cols]);
            offset += cols;
        }

        return .{
            .data = data,
            .rows = rows,
            .cols = cols,
        };
    }

    pub fn deinit(self: Grid, allocator: std.mem.Allocator) void {
        allocator.free(self.data);
    }
};

pub const ROI = struct {
    data: []const u8,
    base: usize,
    rows: usize,
    cols: usize,
    stride: usize,

    pub fn init(grid: Grid) ROI {
        return .{
            .data = grid.data,
            .base = 0,
            .rows = grid.rows,
            .cols = grid.cols,
            .stride = grid.cols,
        };
    }

    pub fn slide(
        roi: ROI,
        row: usize,
        col: usize,
        rows: usize,
        cols: usize,
    ) ROI {
        const base = roi.base + row * roi.stride + col;

        return .{
            .data = roi.data,
            .base = base,
            .stride = roi.stride,
            .rows = rows,
            .cols = cols,
        };
    }

    pub fn print(roi: ROI, writer: *std.Io.Writer) !void {
        var ii = roi.base;

        for (0..roi.rows) |_| {
            for (0..roi.cols) |_| {
                try writer.print("{c}", .{roi.data[ii]});
                ii += 1;
            }
            ii += roi.stride - roi.cols;
            try writer.print("\n", .{});
        }
    }

    pub fn corners(roi: ROI) [4]u8 {
        std.debug.assert(roi.rows == roi.cols);

        const data = roi.data;
        const base = roi.base;
        const w = roi.cols - 1;
        const h = roi.rows - 1;
        const stride = roi.stride;

        const p0 = data[base];
        const p1 = data[base + w];
        const p2 = data[base + h * stride];
        const p3 = data[base + h * stride + w];

        return .{ p0, p1, p2, p3 };
    }

    pub fn rotation(roi: ROI, angle: usize) [4]u8 {
        std.debug.assert(roi.rows == roi.cols);
        std.debug.assert(angle > 0);
        std.debug.assert(angle < roi.rows);

        const data = roi.data;
        const base = roi.base;
        const w = roi.cols - 1;
        const h = roi.rows - 1;
        const stride = roi.stride;

        const p0 = data[base + angle];
        const p1 = data[base + (angle - 0) * stride + w];
        const p2 = data[base + h * stride + w - angle];
        const p3 = data[base + (h - angle) * stride];

        return .{ p0, p1, p2, p3 };
    }
};

test "Time picks µs below 1 ms and ms above" {
    var buf: [64]u8 = undefined;
    try std.testing.expectEqualStrings("   24.512 µs", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 24_512 }}));
    try std.testing.expectEqualStrings("  999.999 µs", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 999_999 }}));
    try std.testing.expectEqualStrings("    1.000 ms", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 1_000_000 }}));
    try std.testing.expectEqualStrings("38236.512 ms", try std.fmt.bufPrint(&buf, "{f}", .{Time{ .ns = 38_236_512_000 }}));
}

test "can split input into simple lines" {
    var iter = lines(text_fixture_1);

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

    const grid = try Grid.init(allocator, text_fixture_2);
    defer grid.deinit(allocator);

    try std.testing.expectEqual(grid.rows, 3);
    try std.testing.expectEqual(grid.cols, 4);
    try std.testing.expectEqualStrings(grid.data, "AAAABBBBCCCC");
}

test "it can create ROI from a grid" {
    const allocator = std.testing.allocator;

    const grid = try Grid.init(allocator, text_fixture_2);
    defer grid.deinit(allocator);

    const roi = ROI.init(grid);

    try std.testing.expectEqual(grid.data, roi.data);
    try std.testing.expectEqual(3, roi.rows);
    try std.testing.expectEqual(4, roi.cols);
}

test "it can create slices of a ROI" {
    const allocator = std.testing.allocator;

    const grid = try Grid.init(allocator, text_fixture_3);
    defer grid.deinit(allocator);

    const roi = ROI.init(grid);

    try expectROI(allocator, roi, "1234\n5678\n9ABC\n");
    try expectROI(allocator, roi.slide(0, 1, 3, 2), "23\n67\nAB\n");
    try expectROI(allocator, roi.slide(0, 1, 2, 3), "234\n678\n");
}

test "it can rotate 5x5 ROIs" {
    const allocator = std.testing.allocator;

    const grid = try Grid.init(allocator, text_fixture_4);
    defer grid.deinit(allocator);

    const roi = ROI.init(grid);
    try std.testing.expectEqual(.{ '2', 'A', 'O', 'G' }, roi.rotation(1));
    try std.testing.expectEqual(.{ '3', 'F', 'N', 'B' }, roi.rotation(2));
    try std.testing.expectEqual(.{ '4', 'K', 'M', '6' }, roi.rotation(3));
}

test "it can rotate 7x7 ROIs" {
    const allocator = std.testing.allocator;

    const grid = try Grid.init(allocator, text_fixture_5);
    defer grid.deinit(allocator);

    const roi = ROI.init(grid);
    try std.testing.expectEqual(.{ '.', '.', '.', '.' }, roi.rotation(1));
    try std.testing.expectEqual(.{ '.', '.', '.', '.' }, roi.rotation(2));
    try std.testing.expectEqual(.{ '2', '6', '8', '4' }, roi.rotation(3));
    try std.testing.expectEqual(.{ '.', '.', '.', '.' }, roi.rotation(4));
    try std.testing.expectEqual(.{ '.', '.', '.', '.' }, roi.rotation(5));
}

fn expectAlphabet(text: []const u8, expected: []const u8) !void {
    const allocator = std.testing.allocator;
    const result = try alphabet(allocator, text, "");
    defer allocator.free(result);
    try std.testing.expectEqualStrings(expected, result);
}

fn expectROI(allocator: std.mem.Allocator, roi: ROI, text: []const u8) !void {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();

    try roi.print(&out.writer);
    try std.testing.expectEqualStrings(text, out.written());
}
