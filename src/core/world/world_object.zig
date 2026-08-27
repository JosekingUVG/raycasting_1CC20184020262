const Transform = @import("transform.zig").Transform;
const SpriteInstance = @import("../../sprite/sprite_instance.zig").SpriteInstance;
const WorldObjectKind = @import("world_object_kind.zig").WorldObjectKind;

pub const WorldObject = struct {
    id: []const u8,
    kind: WorldObjectKind,
    transform: Transform,
    sprite: SpriteInstance,
    visible: bool = true,
};
