pub const AnimationClip = struct {
    first_frame: usize,
    frame_count: usize,
    frames_per_second: f32,
    loop: bool = true,

    pub fn frameAt(self: AnimationClip, elapsed: f32) usize {
        if (self.frame_count == 0 or self.frames_per_second <= 0.0) return self.first_frame;
        const advanced: usize = @intFromFloat(@floor(elapsed * self.frames_per_second));
        const offset = if (self.loop) advanced % self.frame_count else @min(advanced, self.frame_count - 1);
        return self.first_frame + offset;
    }
};
