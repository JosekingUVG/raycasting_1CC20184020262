const std = @import("std");
const Map = @import("../world/map.zig").Map;
const RayHit = @import("ray_hit.zig").RayHit;
const HitSide = @import("hit_side.zig").HitSide;

pub const Raycaster = struct {
    tile_size: i32,
    max_distance: f32,

    pub fn init(tile_size: i32, max_distance_tiles: f32) Raycaster {
        return .{
            .tile_size = tile_size,
            .max_distance = max_distance_tiles * @as(f32, @floatFromInt(tile_size)),
        };
    }

    pub fn castRay(self: *const Raycaster, map: *const Map, origin_x: f32, origin_y: f32, angle: f32) RayHit {
        const tile: f32 = @floatFromInt(self.tile_size);
        const dir_x = @cos(angle);
        const dir_y = @sin(angle);
        var map_x: i32 = @intFromFloat(@floor(origin_x / tile));
        var map_y: i32 = @intFromFloat(@floor(origin_y / tile));

        const delta_x = if (dir_x == 0.0) std.math.inf(f32) else @abs(tile / dir_x);
        const delta_y = if (dir_y == 0.0) std.math.inf(f32) else @abs(tile / dir_y);
        const step_x: i32 = if (dir_x < 0.0) -1 else 1;
        const step_y: i32 = if (dir_y < 0.0) -1 else 1;
        var side_x = if (dir_x < 0.0)
            (origin_x - @as(f32, @floatFromInt(map_x)) * tile) / -dir_x
        else
            (@as(f32, @floatFromInt(map_x + 1)) * tile - origin_x) / dir_x;
        var side_y = if (dir_y < 0.0)
            (origin_y - @as(f32, @floatFromInt(map_y)) * tile) / -dir_y
        else
            (@as(f32, @floatFromInt(map_y + 1)) * tile - origin_y) / dir_y;

        var side: HitSide = .vertical;
        var distance: f32 = 0.0;
        var hit = false;
        while (distance < self.max_distance) {
            if (side_x < side_y) {
                distance = side_x;
                side_x += delta_x;
                map_x += step_x;
                side = .vertical;
            } else {
                distance = side_y;
                side_y += delta_y;
                map_y += step_y;
                side = .horizontal;
            }
            if (map.blocksRay(map_x, map_y)) {
                hit = true;
                break;
            }
        }

        const cell_kind = if (map.getCell(map_x, map_y)) |cell| cell.kind else .wall;
        return .{
            .hit = hit,
            .distance = distance,
            .map_x = map_x,
            .map_y = map_y,
            .hit_x = origin_x + dir_x * distance,
            .hit_y = origin_y + dir_y * distance,
            .side = side,
            .cell_kind = cell_kind,
        };
    }
};
