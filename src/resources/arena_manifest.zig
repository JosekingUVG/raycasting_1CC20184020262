const std = @import("std");
const ArenaSpriteSources = @import("arena_sprite_sources.zig").ArenaSpriteSources;
const ArenaTextureManifest = @import("arena_texture_manifest.zig").ArenaTextureManifest;

pub const ArenaManifest = struct {
    id: []const u8,
    level: []const u8,
    textures: ArenaTextureManifest,
    sprites: ArenaSpriteSources,

    pub fn deinit(self: *ArenaManifest, allocator: std.mem.Allocator) void {
        std.zon.parse.free(allocator, self.*);
        self.* = undefined;
    }
};
