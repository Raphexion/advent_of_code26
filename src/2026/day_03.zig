const std = @import("std");
const aoc = @import("aoc");

const input = @embedFile("day_03/input.txt");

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

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    const result_1 = try solve1(allocator, input);
    std.debug.print("Part 1: {d}\n", .{result_1});

    const result_2 = try solve2(allocator, input);
    std.debug.print("Part 2: {d}\n", .{result_2});
}

const tree: u8 = '#';
const trees: [4]u8 = .{ tree, tree, tree, tree };

const Result = struct {
    normal: u32 = 0,
    rotate: u32 = 0,
};

pub fn solve1(allocator: std.mem.Allocator, text: []const u8) !u32 {
    const result = try solve(allocator, text);
    return result.normal;
}

pub fn solve2(allocator: std.mem.Allocator, text: []const u8) !u32 {
    const result = try solve(allocator, text);
    return result.normal + result.rotate;
}

pub fn solve(allocator: std.mem.Allocator, text: []const u8) !Result {
    const grid = try aoc.Grid.init(allocator, text);
    defer grid.deinit(allocator);

    const full_roi = aoc.ROI.init(grid);
    const full_size = full_roi.cols;

    const print = false;

    var result: Result = .{ .normal = 0, .rotate = 0 };
    for (2..full_size + 1) |size| {
        const squares: usize = full_size - size;

        for (0..squares + 1) |n| {
            for (0..squares + 1) |m| {
                const roi = full_roi.slide(n, m, size, size);

                if (print) {
                    var out: std.Io.Writer.Allocating = .init(allocator);
                    defer out.deinit();
                    try roi.print(&out.writer);
                    std.debug.print("{s}\n", .{out.written()});
                }

                const corners = roi.corners();
                if (std.meta.eql(trees, corners)) {
                    result.normal += 1;
                }

                // We don't want to rotate 2x2
                if (size == 2) continue;

                for (1..size - 1) |angle| {
                    const rotated = roi.rotation(angle);
                    if (std.meta.eql(trees, rotated)) {
                        result.rotate += 1;
                    }
                }
            }
        }
    }

    return result;
}

test "it can solve simple examples" {
    const allocator = std.testing.allocator;

    // The first four examples only have 1 hit
    try std.testing.expectEqual(1, solve1(allocator, sqs_1));
    try std.testing.expectEqual(1, solve1(allocator, sqs_2));
    try std.testing.expectEqual(1, solve1(allocator, sqs_3));
    try std.testing.expectEqual(1, solve1(allocator, sqs_4));
}

test "it can solve more complex example" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(2, solve1(allocator, sqs_5));
    try std.testing.expectEqual(2, solve1(allocator, sqs_6));
    try std.testing.expectEqual(2, solve1(allocator, sqs_7));
    try std.testing.expectEqual(2, solve1(allocator, sqs_8));
}

test "it can solve most complex example" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(5, solve1(allocator, sqs_9));
    try std.testing.expectEqual(30, solve1(allocator, sqs_10));
}

test "it can solve complex rotations" {
    const allocator = std.testing.allocator;

    try std.testing.expectEqual(6, solve2(allocator, sqs_2_6));
    try std.testing.expectEqual(6, solve2(allocator, sqs_2_5));
    try std.testing.expectEqual(5, solve2(allocator, sqs_2_7));
    try std.testing.expectEqual(196, solve2(allocator, sqs_2_8));
}
