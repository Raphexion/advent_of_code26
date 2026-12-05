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
    const grid = try aoc.toMatrix(allocator, text);
    defer allocator.free(grid);

    const rows = grid.len;
    const cols = grid[0].len;
    const full_size = cols;

    var result: u32 = 0;
    for (0..rows) |row| {
        for (0..cols) |col| {
            // Our anchor is always the top-left point
            // If our anchor is not a tree, we just continue
            if (grid[row][col] != tree) continue;

            // We measure extra as the #123, how many extra steps we grow
            // We always see the anchor as the top-left point $, therefore we look right and down
            const max_extra = @min(full_size - col, full_size - row);
            for (1..max_extra) |extra| {
                const p1 = grid[row][col + extra];
                const p2 = grid[row + extra][col + extra];
                const p3 = grid[row + extra][col];

                const corners: [3]u8 = .{ p1, p2, p3 };
                if (std.meta.eql(trees, corners)) {
                    result += 1;
                }
            }

            if (!count_rotation) continue;

            // How much room do we have below the anchor $
            const room_down = rows - row - 1;

            // How much room do we have left of the anchor $
            const room_left = col;

            // How much room do we have to the right of the anchor $
            const room_right = rows - col - 1;

            // A square can use room both to the left and right of the anchor $
            // However, only the room below (never above anchor).
            const rotation_room = @min(room_down, room_left + room_right);
            if (rotation_room < 2) continue;

            for (2..rotation_room + 1) |extra| {
                // The column check is a little more tricky as it depends on the angle
                // So for a 4x4 square we only have two "tops"
                //      .$..
                // and
                //      ..$.
                // If the $ is at 0,0 we cannot even have a rotation.
                //   col - angle > 0
                // Moreover, if we are close to the right border, we also know that
                //   col + angle < cols

                // The max angle we can ever rotate is bonded how close we are to the left border
                // const min_angle = col;

                // If the min_angle is below extra we don't need to start
                // if (min_angle > extra) continue;

                for (1..extra) |angle| {
                    // The non-intuitive part is that the anchor $ is fixed.
                    // What we are doing with angle is "going-backwards".
                    // Sometimes the bottom coordinate is left of the anchor and sometimes on the right
                    // This is basic equations:
                    //   l + angle = col
                    if (angle > col) continue;
                    const left = col - angle;

                    // The right border is always extra away
                    const right = left + extra;
                    if (right >= cols) continue;

                    // The bottom is just following the extra
                    const bottom = row + extra;
                    if (bottom >= rows) continue;

                    // We look at the missing points clockwise from the anchor $
                    const r1 = grid[row + angle][right];
                    const r2 = grid[bottom][right - angle];
                    const r3 = grid[bottom - angle][left];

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

    try std.testing.expectEqual(6, solve(allocator, sqs_2_6, true));
    try std.testing.expectEqual(6, solve(allocator, sqs_2_5, true));
    try std.testing.expectEqual(5, solve(allocator, sqs_2_7, true));
    try std.testing.expectEqual(196, solve(allocator, sqs_2_8, true));
}
