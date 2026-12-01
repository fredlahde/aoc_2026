const std = @import("std");

const Map = std.array_hash_map.Auto(u32, u32);

fn parse_and_count(
    alloc: std.mem.Allocator,
    input: []const u8,
) !Map {
    var lines = std.mem.splitAny(u8, input, "\n");
    var count: std.array_hash_map.Auto(u32, u32) = .empty;
    while (lines.next()) |line| {
        if (std.mem.eql(u8, line, "")) {
            continue;
        }
        const trimmed_line = std.mem.trim(u8, line, " \n");

        const num = try std.fmt.parseInt(
            u32,
            trimmed_line,
            10,
        );
        const it = try count.getOrPut(alloc, num);
        if (!it.found_existing) {
            it.value_ptr.* = 0;
        }
        it.value_ptr.* = it.value_ptr.* + 1;
    }
    const ctx = struct {
        items: []u32,
        pub fn lessThan(ctx: @This(), a_index: usize, b_index: usize) bool {
            return ctx.items[a_index] < ctx.items[b_index];
        }
    };
    count.sort(ctx{ .items = count.values() });
    return count;
}

pub fn part1(
    alloc: std.mem.Allocator,
    input: []const u8,
) !usize {
    const count = try parse_and_count(alloc, input);

    var sum: u64 = 1;
    sum *= count.keys()[count.keys().len - 1];
    sum *= count.keys()[count.keys().len - 2];
    sum *= count.keys()[count.keys().len - 3];

    return sum;
}
pub fn part2(
    alloc: std.mem.Allocator,
    input: []const u8,
) !usize {
    const count = try parse_and_count(alloc, input);

    var sum: u64 = 1;
    sum *= count.keys()[0];
    sum *= count.keys()[1];
    sum *= count.keys()[2];

    return sum;
}

test "test_p1" {
    const example =
        \\ 57
        \\ 57
        \\ 55
        \\ 57
        \\ 76
        \\ 78
        \\ 57
        \\ 45
        \\ 43
        \\ 78
        \\ 43
        \\ 76
        \\ 43
        \\ 45
        \\ 57
        \\ 76
        \\ 43
        \\ 43
        \\ 76
    ;

    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const ans = try part1(arena.allocator(), example);
    try std.testing.expectEqual(186276, ans);
}
test "test_p2" {
    const example =
        \\ 57
        \\ 57
        \\ 55
        \\ 57
        \\ 76
        \\ 78
        \\ 57
        \\ 45
        \\ 43
        \\ 78
        \\ 43
        \\ 76
        \\ 43
        \\ 45
        \\ 57
        \\ 76
        \\ 43
        \\ 43
        \\ 76
    ;

    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const ans = try part2(arena.allocator(), example);
    try std.testing.expectEqual(193050, ans);
}
