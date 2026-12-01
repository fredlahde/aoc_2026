const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Compile-only step used by ZLS build-on-save for better diagnostics.
    const check = b.step("check", "Check if the code compiles");

    const year = b.option(u16, "year", "Advent of Code year to fetch inputs for") orelse 2026;

    // Host tool that downloads missing puzzle inputs (input.txt is gitignored)
    const fetch_exe = b.addExecutable(.{
        .name = "fetch_input",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/fetch_input.zig"),
            .target = b.graph.host,
            .optimize = .Debug,
        }),
    });

    for (0..1) |day| {
        create_day_artifacts(b, &target, &optimize, check, fetch_exe, year, @intCast(day + 1));
    }
}

fn create_day_artifacts(
    b: *std.Build,
    target: *const std.Build.ResolvedTarget,
    optimize: *const std.builtin.OptimizeMode,
    check: *std.Build.Step,
    fetch_exe: *std.Build.Step.Compile,
    year: u16,
    day: u8,
) void {
    // Download the puzzle input if it is missing
    const fetch = b.addRunArtifact(fetch_exe);
    fetch.addArgs(&.{
        b.fmt("{d}", .{year}),
        b.fmt("{d}", .{day}),
        b.fmt("src/day_{:0>2}/input.txt", .{day}),
    });
    fetch.setCwd(b.path("."));
    fetch.has_side_effects = true;

    // Create shared library module for the day
    var lib_name_buf: [32]u8 = undefined;
    const lib_name = std.fmt.bufPrint(&lib_name_buf, "day_{:0>2}", .{day}) catch unreachable;

    var lib_src_buf: [64]u8 = undefined;
    const lib_src = std.fmt.bufPrint(&lib_src_buf, "src/day_{:0>2}/lib.zig", .{day}) catch unreachable;

    const day_lib_mod = b.addModule(lib_name, .{
        .root_source_file = b.path(lib_src),
        .target = target.*,
        .optimize = optimize.*,
    });

    // Create part 1 executable
    var part1_name_buf: [32]u8 = undefined;
    const part1_name = std.fmt.bufPrint(&part1_name_buf, "day_{:0>2}_part1", .{day}) catch unreachable;

    var part1_src_buf: [64]u8 = undefined;
    const part1_src = std.fmt.bufPrint(&part1_src_buf, "src/day_{:0>2}/part1.zig", .{day}) catch unreachable;

    const part1_mod = b.createModule(.{
        .root_source_file = b.path(part1_src),
        .target = target.*,
        .optimize = optimize.*,
    });
    part1_mod.addImport("lib", day_lib_mod);

    const part1_exe = b.addExecutable(.{
        .name = part1_name,
        .root_module = part1_mod,
    });
    part1_exe.step.dependOn(&fetch.step);
    b.installArtifact(part1_exe);
    check.dependOn(&part1_exe.step);

    var run_part1_step_buf: [64]u8 = undefined;
    const run_part1_step_name = std.fmt.bufPrint(&run_part1_step_buf, "run_day{:0>2}_part1", .{day}) catch unreachable;
    const run_part1 = b.addRunArtifact(part1_exe);
    const run_part1_step = b.step(run_part1_step_name, "Run part 1 solution");
    run_part1_step.dependOn(&run_part1.step);

    // Create part 2 executable (skipped until part2.zig exists)
    var part2_check_buf: [64]u8 = undefined;
    const part2_check = std.fmt.bufPrint(&part2_check_buf, "src/day_{:0>2}/part2.zig", .{day}) catch unreachable;
    const has_part2 = blk: {
        b.root.access(b.graph.io, part2_check, .{}) catch break :blk false;
        break :blk true;
    };
    if (has_part2) {
        create_part2(b, target, optimize, check, day, day_lib_mod, &fetch.step);
    }

    // Add test step for the shared library
    add_tests(b, target, optimize, check, day, lib_src);
}

fn create_part2(
    b: *std.Build,
    target: *const std.Build.ResolvedTarget,
    optimize: *const std.builtin.OptimizeMode,
    check: *std.Build.Step,
    day: u8,
    day_lib_mod: *std.Build.Module,
    fetch: *std.Build.Step,
) void {
    var part2_name_buf: [32]u8 = undefined;
    const part2_name = std.fmt.bufPrint(&part2_name_buf, "day_{:0>2}_part2", .{day}) catch unreachable;

    var part2_src_buf: [64]u8 = undefined;
    const part2_src = std.fmt.bufPrint(&part2_src_buf, "src/day_{:0>2}/part2.zig", .{day}) catch unreachable;

    const part2_mod = b.createModule(.{
        .root_source_file = b.path(part2_src),
        .target = target.*,
        .optimize = optimize.*,
    });
    part2_mod.addImport("lib", day_lib_mod);

    const part2_exe = b.addExecutable(.{
        .name = part2_name,
        .root_module = part2_mod,
    });
    part2_exe.step.dependOn(fetch);
    b.installArtifact(part2_exe);
    check.dependOn(&part2_exe.step);

    var run_part2_step_buf: [64]u8 = undefined;
    const run_part2_step_name = std.fmt.bufPrint(&run_part2_step_buf, "run_day{:0>2}_part2", .{day}) catch unreachable;
    const run_part2 = b.addRunArtifact(part2_exe);
    const run_part2_step = b.step(run_part2_step_name, "Run part 2 solution");
    run_part2_step.dependOn(&run_part2.step);
}

fn add_tests(
    b: *std.Build,
    target: *const std.Build.ResolvedTarget,
    optimize: *const std.builtin.OptimizeMode,
    check: *std.Build.Step,
    day: u8,
    lib_src: []const u8,
) void {
    var test_step_buf: [64]u8 = undefined;
    const test_step_name = std.fmt.bufPrint(&test_step_buf, "test_day{:0>2}", .{day}) catch unreachable;

    const test_mod = b.createModule(.{
        .root_source_file = b.path(lib_src),
        .target = target.*,
        .optimize = optimize.*,
    });

    const day_tests = b.addTest(.{
        .root_module = test_mod,
    });

    check.dependOn(&day_tests.step);

    const run_day_tests = b.addRunArtifact(day_tests);
    const test_step = b.step(test_step_name, "Run tests");
    test_step.dependOn(&run_day_tests.step);
}
