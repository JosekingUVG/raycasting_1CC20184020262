const std = @import("std");

pub const GameConfig = struct {
    pub const tile_size: i32 = 12;
    pub const target_fps: i32 = 60;
    pub const view3d_scale: i32 = 3;

    pub const fov_degrees: f32 = 90.0;
    pub const ray_max_distance_tiles: f32 = 10.0;
    pub const minimap_ray_count: usize = 60;

    pub const player_move_speed_tiles_per_second: f32 = 3.0;
    pub const player_rot_speed_degrees_per_second: f32 = 120.0;
    pub const player_radius_ratio: f32 = 0.3;

    pub fn fovRadians() f32 {
        return degreesToRadians(fov_degrees);
    }

    pub fn rotSpeedRadians() f32 {
        return degreesToRadians(player_rot_speed_degrees_per_second);
    }

    fn degreesToRadians(degrees: f32) f32 {
        return degrees * std.math.pi / 180.0;
    }
};
