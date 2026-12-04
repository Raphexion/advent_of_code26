const std = @import("std");
const aoc = @import("aoc");

const tree: u8 = '#';
const trees: [3]u8 = .{ tree, tree, tree };

pub fn part1(ctx: aoc.Context) !u32 {
    return solve(ctx.gpa, ctx.input, false);
}

pub fn part2(ctx: aoc.Context) !u32 {
    return solve(ctx.gpa, ctx.input, true);
}

fn solve(allocator: std.mem.Allocator, text: []const u8, count_rotation: bool) !u32 {
    const grid = try aoc.Grid.init(allocator, text);
    defer grid.deinit(allocator);

    const base = grid.data;
    const rows = grid.rows;
    const cols = grid.cols;
    const full_size = cols;

    var result: u32 = 0;
    for (0..cols) |col| {
        for (0..rows) |row| {
            // Our anchor is always the top-left point
            // If our anchor is not a tree, we just continue
            if (base[col + row * cols] != tree) continue;

            // We measure extra as the #123, how many extra steps we grow
            const max_extra = @min(full_size - col, full_size - row);
            for (1..max_extra) |extra| {
                const p1 = blk: {
                    const a = col + extra;
                    const b = row;
                    break :blk base[a + b * cols];
                };

                const p2 = blk: {
                    const a = col + extra;
                    const b = row + extra;
                    break :blk base[a + b * cols];
                };

                const p3 = blk: {
                    const a = col;
                    const b = row + extra;
                    break :blk base[a + b * cols];
                };

                const corners: [3]u8 = .{ p1, p2, p3 };
                if (std.meta.eql(trees, corners)) {
                    result += 1;
                }

                if (!count_rotation) continue;

                // The last one we rotate is size 3, because that is a
                // And size = extra + 1
                // .#.
                // #.#
                // .#.
                if (extra < 2) continue;

                for (1..full_size) |angle| {
                    // Warning, the anchor is the top point. Which means that we are reaching out
                    // left of the anchor. So we must not go out of memory bounce
                    if (angle > col) continue;
                    const left: usize = col - angle;

                    const right: usize = col + extra - angle;
                    if (right >= cols) continue;
                    if (angle > right) continue;

                    // The size of the square must be extra
                    std.debug.assert(right - left == extra);

                    const bottom: usize = row + 2 * extra;
                    if (bottom >= rows) continue;

                    // We have detected a top point above. Now we must check the rotations.

                    // The point to the right
                    const r1 = blk: {
                        const a = right;
                        const b = row + angle;
                        break :blk base[a + b * cols];
                    };

                    // The point on the bottom
                    const r2 = blk: {
                        const a = right - angle;
                        const b = bottom;
                        break :blk base[a + b * cols];
                    };

                    const r3 = blk: {
                        const a = left;
                        const b = bottom - angle;
                        break :blk base[a + b * cols];
                    };

                    const found: [3]u8 = .{ r1, r2, r3 };
                    if (std.meta.eql(trees, found)) {
                        result += 1;
                    }
                }
            }
        }
    }

    return result;
}

const sqs_0 = @embedFile("day_03/sqs_0.txt");
const sqs_1 = @embedFile("day_03/sqs_1.txt");
const sqs_2 = @embedFile("day_03/sqs_2.txt");
const sqs_3 = @embedFile("day_03/sqs_3.txt");
const sqs_4 = @embedFile("day_03/sqs_4.txt");
const sqs_5 = @embedFile("day_03/sqs_5.txt");
const sqs_6 = @embedFile("day_03/sqs_6.txt");
const sqs_7 = @embedFile("day_03/sqs_7.txt");
const sqs_8 = @embedFile("day_03/sqs_8.txt");
const sqs_9 = @embedFile("day_03/sqs_9.txt");
const sqs_10 = @embedFile("day_03/sqs_10.txt");
const sqs_2_5 = @embedFile("day_03/sqs_2_5.txt");
const sqs_2_6 = @embedFile("day_03/sqs_2_6.txt");
const sqs_2_7 = @embedFile("day_03/sqs_2_7.txt");
const sqs_2_8 = @embedFile("day_03/sqs_2_8.txt");

test "it can solve simple examples" {
    const allocator = std.testing.allocator;

    // The first four examples only have 1 hit
    try std.testing.expectEqual(1, solve(allocator, sqs_1, false));
    try std.testing.expectEqual(1, solve(allocator, sqs_2, false));
    try std.testing.expectEqual(1, solve(allocator, sqs_3, false));
    try std.testing.expectEqual(1, solve(allocator, sqs_4, false));
}

test "it can solve more complex example" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(2, solve(allocator, sqs_5, false));
    try std.testing.expectEqual(2, solve(allocator, sqs_6, false));
    try std.testing.expectEqual(2, solve(allocator, sqs_7, false));
    try std.testing.expectEqual(2, solve(allocator, sqs_8, false));
}

test "it can solve most complex example" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(5, solve(allocator, sqs_9, false));
    try std.testing.expectEqual(30, solve(allocator, sqs_10, false));
}

test "it can solve complex rotations" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(6, solve(allocator, sqs_2_5, true));
    try std.testing.expectEqual(6, solve(allocator, sqs_2_6, true));
    try std.testing.expectEqual(5, solve(allocator, sqs_2_7, true));
    try std.testing.expectEqual(196, solve(allocator, sqs_2_8, true));
}
