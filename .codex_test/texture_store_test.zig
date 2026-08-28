const std = @import("std");
const AppearanceId = @import("../src/core/world/appearance_id.zig").AppearanceId;
const TextureStore = @import("../src/platform/raylib/texture_store.zig").TextureStore;

test "texture store loads cell textures" {
    var textures = try TextureStore.init(std.testing.allocator, .{
        .wall_primary = "wall_primary.png",
        .wall_secondary = "wall_secondary.png",
        .bridge_wall = "bridge_wall.png",
        .bridge_floor = "bridge_floor.png",
        .river = "river.png",
        .torch = "torch.png",
        .waterfall = "waterfall.png",
        .sky = "sky.png",
    });
    defer textures.deinit();

    try std.testing.expect(textures.imageFor(AppearanceId.torch) != null);
    try std.testing.expect(textures.imageFor(AppearanceId.waterfall) != null);
}
