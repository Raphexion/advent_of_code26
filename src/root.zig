const std = @import("std");
const Io = std.Io;

const text_fixture_1 = @embedFile("fixtures/text_fixture_1.txt");

pub fn lines(text: []const u8) std.mem.SplitIterator(u8, .scalar) {
    const trimmed = std.mem.trimEnd(u8, text, "\n");
    return std.mem.splitScalar(u8, trimmed, '\n');
}

test "can split input into simple lines" {
    var iter = lines(text_fixture_1);

    try std.testing.expectEqualStrings("L3", iter.next().?);
    try std.testing.expectEqualStrings("R19", iter.next().?);
    try std.testing.expectEqualStrings("R14", iter.next().?);
}
