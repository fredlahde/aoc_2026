//! Downloads an Advent of Code puzzle input if it isn't present yet.
//! Usage: fetch_input <year> <day> <output-file>
//! Session cookie: $AOC_SESSION, or the contents of .aoc-session in the cwd.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;
    const cwd = std.Io.Dir.cwd();

    const args = try init.minimal.args.toSlice(arena);
    if (args.len != 4) fatal("usage: {s} <year> <day> <output-file>", .{args[0]});
    const year = args[1];
    const day = args[2];
    const out_path = args[3];

    // Already downloaded: nothing to do.
    if (cwd.access(io, out_path, .{})) |_| return else |_| {}

    const session = normalizeSession(blk: {
        if (init.environ_map.get("AOC_SESSION")) |s| {
            if (s.len > 0) break :blk s;
        }
        const file = cwd.readFileAlloc(io, ".aoc-session", arena, .limited(4096)) catch
            fatal(
                "{s} missing and no AoC session cookie found.\n" ++
                    "Set AOC_SESSION or put the 'session' cookie from adventofcode.com into .aoc-session",
                .{out_path},
            );
        break :blk file;
    });

    const url = try std.fmt.allocPrint(arena, "https://adventofcode.com/{s}/day/{s}/input", .{ year, day });
    const cookie = try std.fmt.allocPrint(arena, "session={s}", .{session});
    std.log.info("downloading {s} -> {s}", .{ url, out_path });

    var client: std.http.Client = .{ .allocator = arena, .io = io };
    defer client.deinit();

    var body: std.Io.Writer.Allocating = .init(arena);
    const res = try client.fetch(.{
        .location = .{ .url = url },
        .response_writer = &body.writer,
        .headers = .{ .user_agent = .{ .override = "advent-of-zig input fetcher (std.http)" } },
        // std.http drops privileged_headers in fetch(), so send the cookie as an
        // extra header and refuse redirects so it can never leak elsewhere.
        .extra_headers = &.{.{ .name = "cookie", .value = cookie }},
        .redirect_behavior = .not_allowed,
    });
    if (res.status != .ok) {
        if (res.status == .bad_request) std.log.err(
            "AoC did not accept the session cookie ({d} chars, from {s}). " ++
                "It is probably expired or copied incompletely; grab a fresh one from your browser.",
            .{ session.len, if (init.environ_map.get("AOC_SESSION") != null) "$AOC_SESSION" else ".aoc-session" },
        );
        fatal("download failed: HTTP {d} {s}\n{s}", .{
            @backingInt(res.status), res.status.phrase() orelse "", body.written(),
        });
    }

    // Written in one go only after a successful download, so no partial files.
    try cwd.writeFile(io, .{ .sub_path = out_path, .data = body.written() });
}

/// Accepts the bare cookie value, but also tolerates surrounding whitespace,
/// quotes, or a pasted "session=" prefix.
fn normalizeSession(raw: []const u8) []const u8 {
    var s = std.mem.trim(u8, raw, " \t\r\n\"'");
    if (std.mem.startsWith(u8, s, "session=")) s = s["session=".len..];
    return s;
}

fn fatal(comptime fmt: []const u8, args: anytype) noreturn {
    std.log.err(fmt, args);
    std.process.exit(1);
}
