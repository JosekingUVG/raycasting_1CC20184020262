const std = @import("std");
const FileReader = @import("../resources/file_reader.zig");

pub fn load(
    comptime T: type,
    io: std.Io,
    allocator: std.mem.Allocator,
    path: []const u8,
) !T {
    const content = try FileReader.readAll(io, allocator, path);
    defer allocator.free(content);

    const source = try allocator.dupeZ(u8, content);
    defer allocator.free(source);

    return std.zon.parse.fromSliceAlloc(
        T,
        allocator,
        source,
        null,
        .{ .free_on_error = true },
    );
}
