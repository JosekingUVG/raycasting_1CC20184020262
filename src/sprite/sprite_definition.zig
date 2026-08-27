const DirectionalAnimation = @import("directional_animation.zig").DirectionalAnimation;
const SpriteAnchor = @import("sprite_anchor.zig").SpriteAnchor;

pub const SpriteDefinition = struct {
    id: []const u8,
    world_width: f32,
    world_height: f32,
    anchor: SpriteAnchor = .bottom_center,
    idle: DirectionalAnimation,
    walk: ?DirectionalAnimation = null,
};
