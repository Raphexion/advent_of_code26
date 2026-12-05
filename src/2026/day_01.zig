const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

const input = @embedFile("day_01/input.txt");

// The number of items that we multiply together (most common or least common)
const number_of_items: usize = 3;

// Add sorter abstraction to make both part 1 and 2 similar
const Desc = struct {
    values: []const u32,

    pub fn lessThan(self: @This(), a: usize, b: usize) bool {
        return self.values[a] > self.values[b];
    }
};

const Asc = struct {
    values: []const u32,

    pub fn lessThan(self: @This(), a: usize, b: usize) bool {
        return self.values[a] < self.values[b];
    }
};

// Main function that prints the results
pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const amount = try solve(Desc, allocator, input);
    std.debug.print("Solve 1: {d}\n", .{amount});

    const amount2 = try solve(Asc, allocator, input);
    std.debug.print("Solve 2: {d}\n", .{amount2});
}

/// Solve for a specific input text and a sorter
fn solve(comptime Sorter: type, allocator: std.mem.Allocator, text: []const u8) !u32 {
    var list: std.ArrayList(u32) = .empty;
    defer list.deinit(allocator);

    try fill_common(Sorter, allocator, &list, text, number_of_items);

    var tot: u32 = 1;
    for (list.items) |amount| {
        tot *= amount;
    }

    return tot;
}

/// Turn the input list (line-by-line) into a list of only `count` items
fn fill_common(comptime Sorter: type, allocator: std.mem.Allocator, output: *std.ArrayList(u32), text: []const u8, count: usize) !void {
    std.debug.assert(output.items.len == 0);

    var items: std.AutoArrayHashMapUnmanaged(u32, u32) = .empty;
    defer items.deinit(allocator);

    var lines = aoc.linesIterator(text);
    while (lines.next()) |line| {
        const id = try std.fmt.parseInt(u32, line, 10);

        const item = try items.getOrPut(allocator, id);
        if (item.found_existing) {
            item.value_ptr.* += 1;
        } else {
            item.value_ptr.* = 1;
        }
    }

    items.sort(Sorter{ .values = items.values() });
    items.shrinkRetainingCapacity(count);

    for (items.keys()) |item| {
        try output.append(allocator, item);
    }
}

const example_1 =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

const test_1 =
    \\1
    \\3
    \\3
    \\3
    \\4
    \\4
    \\4
    \\4
    \\2
    \\2
;

test "it solves part one with the test input 1" {
    const allocator = std.testing.allocator;
    const x = try solve(Desc, allocator, test_1);
    try std.testing.expectEqual(24, x);
}

test "it solves part two with the test input 1" {
    const allocator = std.testing.allocator;
    const x = try solve(Asc, allocator, test_1);
    try std.testing.expectEqual(6, x);
}

test "it solves part one with the example" {
    const allocator = std.testing.allocator;
    const x = try solve(Desc, allocator, example_1);
    try std.testing.expectEqual(186276, x);
}

test "we can find the three most common amounts" {
    const allocator = std.testing.allocator;
    var common: std.ArrayList(u32) = .empty;
    defer common.deinit(allocator);

    try fill_common(Desc, allocator, &common, test_1, 3);
    try std.testing.expectEqual(common.items.len, 3);
    try std.testing.expectEqualSlices(u32, &.{ 4, 3, 2 }, common.items);
}
