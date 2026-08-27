const StaticSpriteDefinition = @import("static_sprite_definition.zig").StaticSpriteDefinition;

pub const SpriteCatalog = struct {
    sprites: []const StaticSpriteDefinition,
};
