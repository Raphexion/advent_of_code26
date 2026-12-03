const std = @import("std");
const aoc = @import("aoc");

const input = @embedFile("day_02/input.txt");
const trimmed = std.mem.trimEnd(u8, input, "\n");

const costs = [6][6]u32{
    // From Red
    .{ 6, 1, 2, 3, 4, 5 },
    // From Orange
    .{ 5, 6, 1, 2, 3, 4 },
    // From Yellow
    .{ 4, 5, 6, 1, 2, 3 },
    // From Green
    .{ 3, 4, 5, 6, 1, 2 },
    // From Blue
    .{ 2, 3, 4, 5, 6, 1 },
    // From Violet
    .{ 1, 2, 3, 4, 5, 6 },
};

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    const cost_1 = solve1(trimmed);
    std.debug.print("Cost 1: {d}\n", .{cost_1});

    const cost_2 = try solve2(allocator, trimmed);
    std.debug.print("Cost 2: {d}\n", .{cost_2});
}

pub fn solve1(text: []const u8) u32 {
    var pos: usize = 0;
    var tot: u32 = 0;

    for (text) |ch| {
        const index = colorMap(ch);
        tot += costs[pos][index];
        pos = index;
    }

    return tot;
}

pub fn solve2(allocator: std.mem.Allocator, text: []const u8) !u32 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();

    const parts = countParts(text);
    try rearrange(&out.writer, parts);

    const updated = out.written();
    return solve1(updated);
}

/// Count the parts of of the original text
fn countParts(text: []const u8) [6]u32 {
    var parts: [6]u32 = .{ 0, 0, 0, 0, 0, 0 };
    for (text) |ch| {
        const ii = colorMap(ch);
        parts[ii] += 1;
    }
    return parts;
}

fn rearrange(writer: *std.Io.Writer, parts: [6]u32) !void {
    // We will just write them in the optimal order
    try writer.splatByteAll('r', parts[0]);
    try writer.splatByteAll('v', parts[5]);
    try writer.splatByteAll('b', parts[4]);
    try writer.splatByteAll('g', parts[3]);
    try writer.splatByteAll('y', parts[2]);
    try writer.splatByteAll('o', parts[1]);
}

fn colorMap(ch: u8) usize {
    const index: usize = switch (ch) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => unreachable,
    };

    return index;
}

const example_1 = "obbvb";
const example_2 = "roygbv";
const example_3 = "vbgyor";
const example_4 = "vvvvvv";

test "it can solve the 1st example" {
    try std.testing.expectEqual(solve1(example_1), 16);
}

test "it can solve the 2nd example" {
    try std.testing.expectEqual(solve1(example_2), 11);
}

test "it can solve the 3rd example" {
    try std.testing.expectEqual(solve1(example_3), 30);
}

test "it can solve the 4th example" {
    try std.testing.expectEqual(solve1(example_4), 35);
}

test "it can rearrange and solve examples" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(try solve2(allocator, "rybryb"), 32);
    try std.testing.expectEqual(try solve2(allocator, "vrvbvg"), 33);
    try std.testing.expectEqual(try solve2(allocator, "groovyyoyo"), 55);
    try std.testing.expectEqual(try solve2(allocator, "roygbvroygbvroygbv"), 103);
}
