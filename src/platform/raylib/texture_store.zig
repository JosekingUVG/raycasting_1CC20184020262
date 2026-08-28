const std = @import("std");
const rl = @import("raylib");
const AppearanceId = @import("../../core/world/appearance_id.zig").AppearanceId;
const ArenaTextureManifest = @import("../../resources/arena_texture_manifest.zig").ArenaTextureManifest;

pub const TextureStore = struct {
    wall_primary: rl.Image,
    wall_secondary: rl.Image,
    bridge_wall: rl.Image,
    sky: rl.Image,
    river: rl.Image,
    torch: rl.Image,
    waterfall: rl.Image,

    pub fn init(
        allocator: std.mem.Allocator,
        paths: ArenaTextureManifest,
    ) !TextureStore {
        const wall_primary = try loadImage(allocator, paths.wall_primary);
        errdefer rl.unloadImage(wall_primary);

        const wall_secondary = try loadImage(allocator, paths.wall_secondary);
        errdefer rl.unloadImage(wall_secondary);

        const bridge_wall = try loadImage(allocator, paths.bridge_wall);
        errdefer rl.unloadImage(bridge_wall);

        const sky = try loadImage(allocator, paths.sky);
        errdefer rl.unloadImage(sky);

        const river = try loadImage(allocator, paths.river);
        errdefer rl.unloadImage(river);

        const torch = try loadImage(allocator, paths.torch);
        errdefer rl.unloadImage(torch);

        const waterfall = try loadImage(allocator, paths.waterfall);

        return .{
            .wall_primary = wall_primary,
            .wall_secondary = wall_secondary,
            .bridge_wall = bridge_wall,
            .sky = sky,
            .river = river,
            .torch = torch,
            .waterfall = waterfall,
        };
    }

    pub fn deinit(self: *TextureStore) void {
        rl.unloadImage(self.wall_primary);
        rl.unloadImage(self.wall_secondary);
        rl.unloadImage(self.bridge_wall);
        rl.unloadImage(self.sky);
        rl.unloadImage(self.river);
        rl.unloadImage(self.torch);
        rl.unloadImage(self.waterfall);
        self.* = undefined;
    }

    pub fn imageFor(self: *const TextureStore, appearance: AppearanceId) ?rl.Image {
        return switch (appearance) {
            .wall_primary, .wall_extra_primary => self.wall_primary,
            .wall_secondary, .wall_extra_secondary => self.wall_secondary,
            .bridge_wall => self.bridge_wall,
            .sky => self.sky,
            .river => self.river,
            .torch => self.torch,
            .waterfall => self.waterfall,
            .door, .bridge_floor, .floor, .none => null,
        };
    }
};

fn loadImage(
    allocator: std.mem.Allocator,
    path: []const u8,
) !rl.Image {
    const null_terminated_path = try allocator.dupeZ(u8, path);
    defer allocator.free(null_terminated_path);

    return rl.loadImage(null_terminated_path);
}
