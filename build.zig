const std = @import("std");

/// The only platform list. Ruby finds its library by looking for these names in SHA256SUMS
const release_targets = [_][]const u8{ "x86_64-linux", "aarch64-linux", "x86_64-macos", "aarch64-macos", "x86_64-windows" };

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .ReleaseSafe });

    const native = addThumbhash(b, b.standardTargetOptions(.{}), optimize, "thumbhash");
    b.installArtifact(native);

    const release_step = b.step("release", "Build every platform into lib/thumbhash_zig and update SHA256SUMS");
    const checksums = b.addRunArtifact(b.addExecutable(.{
        .name = "checksums",
        .root_module = b.createModule(.{ .root_source_file = b.path("checksums.zig"), .target = b.graph.host }),
    }));
    const update_files = b.addUpdateSourceFiles();
    update_files.addCopyFileToSource(checksums.captureStdOut(.{}), "SHA256SUMS");
    release_step.dependOn(&update_files.step);

    for (release_targets) |triple| {
        var query = std.Target.Query.parse(.{ .arch_os_abi = triple }) catch unreachable;
        // Zig's default is 15, which leaves out Macs still in use
        if (query.os_tag == .macos) query.os_version_min = .{ .semver = .{ .major = 13, .minor = 0, .patch = 0 } };
        const target = b.resolveTargetQuery(query);
        const lib = addThumbhash(b, target, .ReleaseSafe, b.fmt("thumbhash-{s}", .{triple}));
        update_files.addCopyFileToSource(lib.getEmittedBin(), b.fmt("lib/thumbhash_zig/{s}", .{lib.out_filename}));
        checksums.addArtifactArg(lib);
    }
}

fn addThumbhash(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, name: []const u8) *std.Build.Step.Compile {
    const thumbhash = b.dependency("thumbhash", .{
        .target = target,
        .optimize = optimize,
        .decode_table = false,
    });
    return b.addLibrary(.{
        .name = name,
        .linkage = .dynamic,
        .root_module = b.createModule(.{
            .root_source_file = b.path("abi.zig"),
            .target = target,
            .optimize = optimize,
            .strip = true,
            .imports = &.{.{ .name = "thumbhash", .module = thumbhash.module("root") }},
        }),
    });
}
