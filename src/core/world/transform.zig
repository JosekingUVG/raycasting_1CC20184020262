const Vec3 = @import("../math/vec3.zig").Vec3;

pub const Transform = struct {
    position: Vec3,
    facing_angle: f32 = 0.0,
};
