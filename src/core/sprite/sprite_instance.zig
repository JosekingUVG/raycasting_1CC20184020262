const AnimationState = @import("animation_state.zig").AnimationState;

pub const SpriteInstance = struct {
    definition_index: usize,
    animation: AnimationState = .{},
};
