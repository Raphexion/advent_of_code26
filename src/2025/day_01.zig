//! PART 1
//!
//! You arrive at the secret entrance to the North Pole base ready to start
//! decorating. Unfortunately, the password seems to have been changed, so you
//! can't get in. A document taped to the wall helpfully explains:
//!
//! "Due to new security protocols, the password is locked in the safe below.
//! Please see the attached document for the new combination."
//!
//! The safe has a dial with only an arrow on it; around the dial are the
//! numbers 0 through 99 in order. As you turn the dial, it makes a small click
//! noise as it reaches each number.
//!
//! The attached document (your puzzle input) contains a sequence of rotations,
//! one per line, which tell you how to open the safe. A rotation starts with
//! an L or R which indicates whether the rotation should be to the left
//! (toward lower numbers) or to the right (toward higher numbers). Then, the
//! rotation has a distance value which indicates how many clicks the dial
//! should be rotated in that direction.
//!
//! So, if the dial were pointing at 11, a rotation of R8 would cause the dial
//! to point at 19. After that, a rotation of L19 would cause it to point at 0.
//!
//! Because the dial is a circle, turning the dial left from 0 one click makes
//! it point at 99. Similarly, turning the dial right from 99 one click makes
//! it point at 0.
//!
//! So, if the dial were pointing at 5, a rotation of L10 would cause it to
//! point at 95. After that, a rotation of R5 could cause it to point at 0.
//!
//! The dial starts by pointing at 50.
//!
//! You could follow the instructions, but your recent required official North
//! Pole secret entrance security training seminar taught you that the safe is
//! actually a decoy. The actual password is the number of times the dial is
//! left pointing at 0 after any rotation in the sequence.

const std = @import("std");
const aoc = @import("aoc");

const input = @embedFile("day_01/input.txt");

const Instruction = union(enum) {
    left: u32,
    right: u32,

    pub fn print(self: Instruction, writer: *std.Io.Writer) !void {
        switch (self) {
            .left => |ticks| try writer.print("L{d}", .{ticks}),
            .right => |ticks| try writer.print("R{d}", .{ticks}),
        }
    }
};

const Lock = struct {
    pos: u32 = 50,
    zeros: u32 = 0,

    pub fn print_start(self: *Lock, writer: *std.Io.Writer) !void {
        try writer.print("The dial starts by pointing at {d}.\n", .{self.pos});
    }

    pub fn rotate(self: *Lock, instruction: Instruction, writer: *std.Io.Writer) !void {
        const start = self.pos;
        try writer.print("The dial is rotated ", .{});
        try instruction.print(writer);
        try writer.print(" to point at ", .{});

        self.pos =
            switch (instruction) {
                .left => |ticks| rotate_left(start, ticks),
                .right => |ticks| rotate_right(start, ticks),
            };

        if (self.pos == 0) {
            self.zeros += 1;
        }

        try writer.print("{}.\n", .{self.pos});
    }
};

pub fn main(init: std.process.Init) !void {
    var buffer: [4096]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writerStreaming(
        init.io,
        &buffer,
    );

    const stdout: *std.Io.Writer = &stdout_writer.interface;

    _ = part1(input, stdout) catch |err| switch (err) {
        error.WriteFailed => {
            if (stdout_writer.err) |e| if (e == error.BrokenPipe) return;
            return err;
        },
        else => return err,
    };
}

fn part1(text: []const u8, writer: *std.Io.Writer) !u32 {
    var lock: Lock = .{};
    try lock.print_start(writer);

    var lines = aoc.linesIterator(text);
    var index: u32 = 0;
    while (lines.next()) |line| : (index += 1) {
        const value = try std.fmt.parseInt(u32, line[1..], 10);
        const instr: Instruction = switch (line[0]) {
            'L' => .{ .left = value },
            'R' => .{ .right = value },
            else => return error.InvalidDirection,
        };

        try lock.rotate(instr, writer);
        if (index % 32 == 0) {
            try writer.flush();
        }
    }

    // Don't forget to flush
    try writer.flush();

    return lock.zeros;
}

const example_1 =
    \\L68
    \\L30
    \\R48
    \\L5
    \\R60
    \\L55
    \\L1
    \\L99
    \\R14
    \\L82
;

const example_text_1 =
    \\The dial starts by pointing at 50.
    \\The dial is rotated L68 to point at 82.
    \\The dial is rotated L30 to point at 52.
    \\The dial is rotated R48 to point at 0.
    \\The dial is rotated L5 to point at 95.
    \\The dial is rotated R60 to point at 55.
    \\The dial is rotated L55 to point at 0.
    \\The dial is rotated L1 to point at 99.
    \\The dial is rotated L99 to point at 0.
    \\The dial is rotated R14 to point at 14.
    \\The dial is rotated L82 to point at 32.
;

fn rotate_left(start: u32, ticks: u32) u32 {
    var pos: u32 = start;

    while (ticks > pos) {
        pos += 100;
    }

    return pos - ticks;
}

fn rotate_right(start: u32, ticks: u32) u32 {
    const tmp = start + ticks;
    if (tmp >= 100) {
        return tmp - 100;
    }

    return tmp;
}

test "the example is correct for part 1" {
    var discarding: std.Io.Writer.Discarding = .init(&.{});
    const result = try part1(example_1, &discarding.writer);
    try std.testing.expectEqual(3, result);
}

test "we can rotate the dial left" {
    try std.testing.expectEqual(rotate_left(50, 10), 40);
    try std.testing.expectEqual(rotate_left(50, 50), 0);
    try std.testing.expectEqual(rotate_left(50, 51), 99);
}

test "we can rotate the dial right" {
    try std.testing.expectEqual(rotate_right(50, 10), 60);
    try std.testing.expectEqual(rotate_right(50, 50), 0);
    try std.testing.expectEqual(rotate_right(50, 51), 1);
}
