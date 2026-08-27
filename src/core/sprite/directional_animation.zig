const AnimationClip = @import("animation_clip.zig").AnimationClip;
const SpriteFacing = @import("sprite_facing.zig").SpriteFacing;

pub const DirectionalAnimation = struct {
    front: AnimationClip,
    back: AnimationClip,
    left: AnimationClip,
    right: AnimationClip,

    pub fn clipFor(self: *const DirectionalAnimation, facing: SpriteFacing) AnimationClip {
        return switch (facing) {
            .front => self.front,
            .back => self.back,
            .left => self.left,
            .right => self.right,
        };
    }
};
