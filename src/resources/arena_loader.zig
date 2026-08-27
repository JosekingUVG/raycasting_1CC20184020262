const std = @import("std");
const ArenaManifest = @import("arena_manifest.zig").ArenaManifest;
const FileReader = @import("file_reader.zig");

pub fn loadManifest(
    io: std.Io,
    allocator: std.mem.Allocator,
    path: []const u8,
) !ArenaManifest {
    const content = try FileReader.readAll(io, allocator, path);
    defer allocator.free(content);

    const source = try allocator.dupeZ(u8, content);
    defer allocator.free(source);

    return std.zon.parse.fromSliceAlloc(
        ArenaManifest,
        allocator,
        source,
        null,
        .{ .free_on_error = true },
    );
}
