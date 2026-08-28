pub const AppearanceId = @import("core/world/appearance_id.zig").AppearanceId;
pub const Cell = @import("core/world/cell.zig").Cell;
pub const CellKind = @import("core/world/cell_kind.zig").CellKind;
pub const Map = @import("core/world/map.zig").Map;
pub const Level = @import("core/world/level.zig").Level;
pub const Transform = @import("core/world/transform.zig").Transform;
pub const WorldObject = @import("core/world/world_object.zig").WorldObject;
pub const WorldObjectKind = @import("core/world/world_object_kind.zig").WorldObjectKind;
pub const LevelParser = @import("resources/level_parser.zig");
pub const ArenaLoader = @import("resources/arena_loader.zig");
pub const ArenaCatalog = @import("resources/arena_catalog.zig").ArenaCatalog;
pub const ArenaManifest = @import("resources/arena_manifest.zig").ArenaManifest;

pub const Player = @import("core/player/player.zig").Player;
pub const PlayerCommand = @import("core/player/player_command.zig").PlayerCommand;
pub const MovementSystem = @import("core/player/movement_system.zig");
pub const RayHit = @import("core/raycast/ray_hit.zig").RayHit;
pub const HitSide = @import("core/raycast/hit_side.zig").HitSide;
pub const Raycaster = @import("core/raycast/raycaster.zig").Raycaster;

pub const SpriteFacing = @import("sprite/sprite_facing.zig").SpriteFacing;
pub const SpriteAnchor = @import("sprite/sprite_anchor.zig").SpriteAnchor;
pub const SpriteDefinition = @import("sprite/sprite_definition.zig").SpriteDefinition;
pub const SpriteInstance = @import("sprite/sprite_instance.zig").SpriteInstance;
pub const AnimationAction = @import("sprite/animation_action.zig").AnimationAction;
pub const AnimationClip = @import("sprite/animation_clip.zig").AnimationClip;
pub const AnimationState = @import("sprite/animation_state.zig").AnimationState;
pub const DirectionalAnimation = @import("sprite/directional_animation.zig").DirectionalAnimation;
pub const AnimationSystem = @import("sprite/animation_system.zig");
pub const SpriteAssetDefinition = @import("sprite/sprite_asset_definition.zig").SpriteAssetDefinition;
pub const SpritePosition = @import("sprite/sprite_position.zig").SpritePosition;
pub const SpritePlacement = @import("sprite/sprite_placement.zig").SpritePlacement;

test {
    _ = @import("app/arena_menu.zig");
    _ = @import("resources/level_parser.zig");
    _ = @import("sprite/sprite_facing.zig");
    _ = @import("sprite/animation_system.zig");
}
