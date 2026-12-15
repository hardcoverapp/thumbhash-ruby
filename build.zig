const std = @import("std");

/// Each one needs a match in lib/thumbhash_zig/platform.rb
const release_targets = [_][]const u8{ "x86_64-linux", "aarch64-linux", "x86_64-macos", "aarch64-macos" };

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .ReleaseSafe });

    const native = addThumbhash(b, b.standardTargetOptions(.{}), optimize, "thumbhash");
    b.installArtifact(native);

    const release_step = b.step("release", "Build the library for every platform and update SHA256SUMS");
    const checksums = b.addRunArtifact(b.addExecutable(.{
        .name = "checksums",
        .root_module = b.createModule(.{ .root_source_file = b.path("checksums.zig"), .target = b.graph.host }),
    }));
    const update_checksums = b.addUpdateSourceFiles();
    update_checksums.addCopyFileToSource(checksums.captureStdOut(.{}), "SHA256SUMS");
    release_step.dependOn(&update_checksums.step);

    for (release_targets) |triple| {
        const target = b.resolveTargetQuery(std.Target.Query.parse(.{ .arch_os_abi = triple }) catch unreachable);
        const lib = addThumbhash(b, target, .ReleaseSafe, b.fmt("thumbhash-{s}", .{triple}));
        release_step.dependOn(&b.addInstallArtifact(lib, .{}).step);
        checksums.addArtifactArg(lib);
    }
}

fn addThumbhash(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, name: []const u8) *std.Build.Step.Compile {
    const thumbhash = b.dependency("thumbhash", .{ .target = target, .optimize = optimize });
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
