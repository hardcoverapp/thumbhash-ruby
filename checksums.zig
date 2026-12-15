//! Prints a `sha256sum` line for each file given.

const std = @import("std");
const Sha256 = std.crypto.hash.sha2.Sha256;

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    var buffer: [1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);

    const args = try init.minimal.args.toSlice(arena);
    for (args[1..]) |path| {
        const bytes = try std.Io.Dir.cwd().readFileAlloc(init.io, path, arena, .unlimited);
        var digest: [Sha256.digest_length]u8 = undefined;
        Sha256.hash(bytes, &digest, .{});
        try stdout.interface.print("{x}  {s}\n", .{ &digest, std.fs.path.basename(path) });
    }
    try stdout.interface.flush();
}
