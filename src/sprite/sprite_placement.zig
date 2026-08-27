const SpritePosition = @import("sprite_position.zig").SpritePosition;

pub const SpritePlacement = struct {
    id: []const u8,
    sprite: []const u8,
    position: SpritePosition,
};
