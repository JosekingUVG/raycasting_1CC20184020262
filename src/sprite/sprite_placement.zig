const WorldObjectKind = @import("../core/world/world_object_kind.zig").WorldObjectKind;
const SpritePosition = @import("sprite_position.zig").SpritePosition;

pub const SpritePlacement = struct {
    id: []const u8,
    kind: WorldObjectKind = .decoration,
    sprite: []const u8,
    position: SpritePosition,
};
