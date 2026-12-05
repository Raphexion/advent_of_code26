const std = @import("std");
const aoc = @import("aoc");

const input = @embedFile("day_04/input.txt");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    const result_1 = try solve1(allocator, input);
    std.debug.print("Part 1 {d}\n", .{result_1});

    const result_2 = try solve2(allocator, input);
    std.debug.print("Part 2 {d}\n", .{result_2});
}

pub fn solve1(allocator: std.mem.Allocator, text: []const u8) !u32 {
    var lines = aoc.linesIterator(text);
    var instructions: u32 = 0;

    while (lines.next()) |line| {
        const result = try count(allocator, line);
        instructions += result;
    }

    return instructions;
}

pub fn solve2(allocator: std.mem.Allocator, text: []const u8) !u32 {
    var block: std.ArrayList(u8) = .empty;
    defer block.deinit(allocator);

    var lines = aoc.linesIterator(text);
    while (lines.next()) |line| {
        try block.appendSlice(allocator, line);
    }

    const instructions = try count(allocator, block.items);
    return instructions;
}

pub fn count(allocator: std.mem.Allocator, line: []const u8) !u32 {
    const skip = "?";
    const alphabet = try aoc.alphabet(allocator, line, skip);
    defer allocator.free(alphabet);

    // If the alphabet is 0 or 1 we are done, it will only need one instruction
    if (alphabet.len <= 1) return 1;

    const full_size = line.len;

    // Instead of messing with different max lengths, we just make a double size line with ??? at the end
    const big_line = try allocator.alloc(u8, full_size * 2);
    defer allocator.free(big_line);

    @memcpy(big_line[0..full_size], line);
    @memset(big_line[full_size..], '?');

    main_loop: for (alphabet.len..full_size) |size| {
        const parts = try std.math.divCeil(usize, full_size, size);

        for (0..parts) |ii| {
            const gold = big_line[ii * size .. (ii + 1) * size];

            for (ii + 1..parts) |jj| {
                const other = big_line[jj * size .. (jj + 1) * size];
                if (!almostSame(gold, other)) continue :main_loop;
            }
        }
        return @intCast(size);
    }

    return @intCast(full_size);
}

pub fn almostSame(l_text: []const u8, r_text: []const u8) bool {
    // We make a strong assumption that the left text equal or longer than r text.
    // The reason is that we assume that anything that is missing is just '?' characters
    // So we can just ignore them according to our almostSame algorithm
    std.debug.assert(l_text.len >= r_text.len);
    const len = @min(l_text.len, r_text.len);

    for (l_text[0..len], r_text[0..len]) |l, r| {
        if (l == '?' or r == '?') continue;
        if (l != r) return false;
    }

    return true;
}

const example =
    \\rgbrgbrgbr
    \\?rv
    \\o??v???y
    \\??bg?v??
    \\??b?????
    \\???
;

const example_2 =
    \\rro??
    \\?g
    \\?g???
    \\??r?????
    \\??g?
    \\??
    \\yy?v?o
    \\???v
    \\b?g??
    \\?y??v?or
    \\????r?o
    \\??
    \\?????
    \\?r??v?r
;

test "it can solve the part 1 example" {
    const allocator = std.testing.allocator;

    const result = try solve1(allocator, example);
    try std.testing.expectEqual(16, result);
}

test "it can solve the part 2 example" {
    const allocator = std.testing.allocator;

    const result = try solve2(allocator, example_2);
    try std.testing.expectEqual(16, result);
}
