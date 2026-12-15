const std = @import("std");
const thumbhash = @import("thumbhash");
const Allocator = std.mem.Allocator;
const Hash = thumbhash.Hash;

pub const panic = std.debug.no_panic;

/// All memory the library uses. Shared, so only one call can run at a time.
const scratch = struct {
    const max_side = 100;
    const channels = 4;

    const size = max_side * max_side * channels * @sizeOf(f32);
    var memory: [size]u8 align(@alignOf(f32)) = undefined;
    var fixed: std.heap.FixedBufferAllocator = undefined;
    var in_use: std.atomic.Value(bool) = .init(false);

    fn acquire() Allocator {
        while (in_use.swap(true, .acquire)) std.atomic.spinLoopHint();
        fixed = .init(&memory);
        return fixed.allocator();
    }

    fn release() void {
        in_use.store(false, .release);
    }
};

fn copyOut(bytes: []const u8, out: [*]u8, out_len: usize) usize {
    if (bytes.len > out_len) return 0;
    @memcpy(out[0..bytes.len], bytes);
    return bytes.len;
}

export fn thumbhash_encode(width: u32, height: u32, rgba: [*]const u8, rgba_len: usize, out: [*]u8, out_len: usize) usize {
    if (width == 0 or height == 0) return 0;
    const gpa = scratch.acquire();
    defer scratch.release();

    const hash = thumbhash.encodeRGBA(gpa, width, height, rgba[0..rgba_len]) catch return 0;
    return copyOut(hash.slice(), out, out_len);
}

export fn thumbhash_decode(bytes: [*]const u8, len: usize, out: [*]u8, out_len: usize, width: *u32, height: *u32) usize {
    var fixed: std.heap.FixedBufferAllocator = .init(out[0..out_len]);
    const image = thumbhash.decodeRGBA(fixed.allocator(), bytes[0..len]) catch return 0;

    width.* = image.width;
    height.* = image.height;
    return image.rgba.len;
}

export fn thumbhash_to_data_url(bytes: [*]const u8, len: usize, out: [*]u8, out_len: usize) usize {
    const gpa = scratch.acquire();
    defer scratch.release();

    const hash = Hash.fromSlice(bytes[0..len]) catch return 0;
    const url = hash.toDataUrl(gpa) catch return 0;
    return copyOut(url, out, out_len);
}

export fn thumbhash_average_rgba(bytes: [*]const u8, len: usize, out: *[4]f32) bool {
    out.* = thumbhash.averageRGBA(bytes[0..len]) catch return false;
    return true;
}

export fn thumbhash_aspect_ratio(bytes: [*]const u8, len: usize) f32 {
    return thumbhash.aspectRatio(bytes[0..len]) catch 0;
}
