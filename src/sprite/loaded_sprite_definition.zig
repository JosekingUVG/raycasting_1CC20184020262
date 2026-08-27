const AnimationClip = @import("animation_clip.zig").AnimationClip;
const ImageBounds = @import("image_bounds.zig").ImageBounds;

pub const LoadedSpriteDefinition = struct {
    id: []const u8,
    clip: AnimationClip,
    world_width: f32,
    world_height: f32,
    image_bounds: ImageBounds,
};
