const SpriteAssetDefinition = @import("sprite_asset_definition.zig").SpriteAssetDefinition;

pub const SpriteCatalog = struct {
    sprites: []const SpriteAssetDefinition,
};
