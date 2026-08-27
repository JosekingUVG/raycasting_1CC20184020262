const std = @import("std");
const Map = @import("../world/map.zig").Map;
const SpriteInstance = @import("../../sprite/sprite_instance.zig").SpriteInstance;

pub const Player = struct {
    x: f32,
    y: f32,
    angle: f32,
    fov: f32,
    radius: f32,
    move_speed: f32,
    rot_speed: f32,
    tile_size: f32,
    sprite: ?SpriteInstance = null,

    pub fn init(
        map: *const Map,
        tile_size: i32,
        fov: f32,
        radius_ratio: f32,
        move_speed_tiles_per_second: f32,
        rotation_speed: f32,
    ) Player {
        const tile: f32 = @floatFromInt(tile_size);
        return .{
            .x = (@as(f32, @floatFromInt(map.spawn_x)) + 0.5) * tile,
            .y = (@as(f32, @floatFromInt(map.spawn_y)) + 0.5) * tile,
            .angle = -std.math.pi / 2.0,
            .fov = fov,
            .radius = tile * radius_ratio,
            .move_speed = tile * move_speed_tiles_per_second,
            .rot_speed = rotation_speed,
            .tile_size = tile,
        };
    }
};
