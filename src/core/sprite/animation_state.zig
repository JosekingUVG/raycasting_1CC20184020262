const AnimationAction = @import("animation_action.zig").AnimationAction;
const AnimationClip = @import("animation_clip.zig").AnimationClip;

pub const AnimationState = struct {
    action: AnimationAction = .idle,
    elapsed: f32 = 0.0,
    playing: bool = true,

    pub fn currentFrame(self: AnimationState, clip: AnimationClip) usize {
        return clip.frameAt(self.elapsed);
    }
};
