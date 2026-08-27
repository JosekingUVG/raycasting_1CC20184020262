const std = @import("std");

pub const SpriteFacing = enum { front, back, left, right };

/// `front` significa que el personaje mira hacia la cámara.
pub fn selectForCamera(entity_angle: f32, direction_to_camera: f32, camera_angle: f32) SpriteFacing {
    const forward_x = @cos(entity_angle);
    const forward_y = @sin(entity_angle);
    const to_camera_x = @cos(direction_to_camera);
    const to_camera_y = @sin(direction_to_camera);
    const camera_right_x = -@sin(camera_angle);
    const camera_right_y = @cos(camera_angle);

    const frontness = forward_x * to_camera_x + forward_y * to_camera_y;
    const sideness = forward_x * camera_right_x + forward_y * camera_right_y;
    if (@abs(frontness) >= @abs(sideness)) return if (frontness >= 0.0) .front else .back;
    return if (sideness >= 0.0) .right else .left;
}

test "directional sprite follows the camera convention" {
    try std.testing.expectEqual(SpriteFacing.front, selectForCamera(0.0, 0.0, std.math.pi));
    try std.testing.expectEqual(SpriteFacing.back, selectForCamera(0.0, std.math.pi, 0.0));
}
