const SpritePosition = @import("sprite_position.zig").SpritePosition;

pub const StaticSpriteInstance = struct {
    definition_index: usize,
    position: SpritePosition,
};
