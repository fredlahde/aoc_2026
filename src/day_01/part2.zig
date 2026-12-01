const std = @import("std");
const lib = @import("lib");

pub fn main(init: std.process.Init) !void {
    const input = @embedFile("input.txt");
    const ans = try lib.part2(init.arena.allocator(), input);
    std.log.warn("Day 01 {d}\n", .{ans});
    std.debug.assert(ans == 39373224);
}
