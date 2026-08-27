const std = @import("std");
const AnimationAction = @import("animation_action.zig").AnimationAction;
const AnimationClip = @import("animation_clip.zig").AnimationClip;
const AnimationState = @import("animation_state.zig").AnimationState;

pub fn update(state: *AnimationState, delta_time: f32) void {
    if (state.playing) state.elapsed += @max(delta_time, 0.0);
}

pub fn setAction(state: *AnimationState, action: AnimationAction) void {
    if (state.action == action) return;
    state.action = action;
    state.elapsed = 0.0;
}

test "looping animation advances by time" {
    const clip: AnimationClip = .{ .first_frame = 10, .frame_count = 4, .frames_per_second = 4.0 };
    var state: AnimationState = .{};
    update(&state, 0.25);
    try std.testing.expectEqual(@as(usize, 11), state.currentFrame(clip));
    update(&state, 0.75);
    try std.testing.expectEqual(@as(usize, 10), state.currentFrame(clip));
}
