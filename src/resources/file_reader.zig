const std = @import("std");

pub fn readAll(io: std.Io, allocator: std.mem.Allocator, path: []const u8) ![]u8 {
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});
    defer file.close(io);

    const size = try file.length(io);
    const buffer = try allocator.alloc(u8, size);
    errdefer allocator.free(buffer);

    var reader = file.reader(io, buffer);
    try reader.interface.fill(size);
    return buffer;
}
