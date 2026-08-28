const std = @import("std");
const ArenaEntry = @import("arena_entry.zig").ArenaEntry;

pub const ArenaCatalog = struct {
    allocator: std.mem.Allocator,
    entries: []ArenaEntry,

    pub fn discover(
        io: std.Io,
        allocator: std.mem.Allocator,
        arenas_path: []const u8,
    ) !ArenaCatalog {
        var arenas_dir = try std.Io.Dir.cwd().openDir(io, arenas_path, .{ .iterate = true });
        defer arenas_dir.close(io);

        var entries: std.ArrayList(ArenaEntry) = .empty;
        errdefer {
            for (entries.items) |entry| {
                allocator.free(entry.name);
                allocator.free(entry.manifest_path);
            }
            entries.deinit(allocator);
        }

        var iterator = arenas_dir.iterate();
        while (try iterator.next(io)) |directory_entry| {
            if (directory_entry.kind != .directory) continue;

            const manifest_path = try std.fs.path.joinZ(
                allocator,
                &.{ arenas_path, directory_entry.name, "arena.zon" },
            );
            errdefer allocator.free(manifest_path);

            const name = try allocator.dupeZ(u8, directory_entry.name);
            errdefer allocator.free(name);
            try entries.append(allocator, .{
                .name = name,
                .manifest_path = manifest_path,
            });
        }

        if (entries.items.len == 0) return error.NoArenaFoldersFound;
        std.mem.sort(ArenaEntry, entries.items, {}, lessThan);

        return .{
            .allocator = allocator,
            .entries = try entries.toOwnedSlice(allocator),
        };
    }

    pub fn deinit(self: *ArenaCatalog) void {
        for (self.entries) |entry| {
            self.allocator.free(entry.name);
            self.allocator.free(entry.manifest_path);
        }
        self.allocator.free(self.entries);
        self.* = undefined;
    }

    pub fn indexOf(self: *const ArenaCatalog, name: []const u8) ?usize {
        for (self.entries, 0..) |entry, index| {
            if (std.ascii.eqlIgnoreCase(entry.name, name)) return index;
        }
        return null;
    }
};

fn lessThan(_: void, left: ArenaEntry, right: ArenaEntry) bool {
    return std.mem.order(u8, left.name, right.name) == .lt;
}
