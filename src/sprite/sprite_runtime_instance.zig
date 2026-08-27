const WorldObjectKind = @import("../core/world/world_object_kind.zig").WorldObjectKind;
const SpritePosition = @import("sprite_position.zig").SpritePosition;
const SpriteInstance = @import("sprite_instance.zig").SpriteInstance;

pub const SpriteRuntimeInstance = struct {
    kind: WorldObjectKind,
    position: SpritePosition,
    sprite: SpriteInstance,
};
