const std = @import("std");
const rl = @import("raylib");
const AppearanceId = @import("../core/world/appearance_id.zig").AppearanceId;
const Map = @import("../core/world/map.zig").Map;
const Player = @import("../core/player/player.zig").Player;
const Raycaster = @import("../core/raycast/raycaster.zig").Raycaster;
const RayHit = @import("../core/raycast/ray_hit.zig").RayHit;
const Framebuffer = @import("framebuffer.zig").Framebuffer;
const Palette = @import("palette.zig").Palette;
const TextureStore = @import("../platform/raylib/texture_store.zig").TextureStore;
const SpriteSystem = @import("../sprite/sprite_system.zig").SpriteSystem;

pub const FirstPersonRenderer = struct {
    pub fn render(
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
        raycaster: *const Raycaster,
        textures: *const TextureStore,
        sprites: *SpriteSystem,
    ) void {
        const width = framebuffer.width;
        const height = framebuffer.height;
        const horizon = @divTrunc(height, 2);
        const projection = (@as(f32, @floatFromInt(width)) / 2.0) / @tan(player.fov / 2.0);
        const half_fov = player.fov / 2.0;
        const tile: f32 = @floatFromInt(raycaster.tile_size);

        renderFloorAndCeiling(framebuffer, map, player, textures, raycaster.tile_size, horizon, projection);
        sprites.beginFrame();

        var screen_x: i32 = 0;
        while (screen_x < width) : (screen_x += 1) {
            const camera_x = @as(f32, @floatFromInt(screen_x)) / @as(f32, @floatFromInt(width));
            const ray_angle = player.angle - half_fov + camera_x * player.fov;
            const hit = raycaster.castRay(map, player.x, player.y, ray_angle);
            if (!hit.hit) continue;

            const corrected_distance = hit.distance * @cos(ray_angle - player.angle);
            const safe_distance = @max(corrected_distance, 0.001);
            var wall_height = (projection * tile) / safe_distance;
            wall_height = @min(wall_height, @as(f32, @floatFromInt(height)) * 20.0);

            const wall_height_i32: i32 = @intFromFloat(wall_height);
            const wall_top = horizon - @divTrunc(wall_height_i32, 2);
            const wall_bottom = horizon + @divTrunc(wall_height_i32, 2);
            sprites.recordWallColumn(screen_x, corrected_distance, wall_top, wall_bottom);
            const appearance = if (map.getCell(hit.map_x, hit.map_y)) |cell|
                cell.appearance
            else
                AppearanceId.wall_primary;

            if (textures.imageFor(appearance)) |image| {
                drawTexturedWallColumn(framebuffer, image, raycaster.tile_size, screen_x, wall_top, wall_bottom, hit);
            } else {
                var wall_color = Palette.baseWallColor(hit.cell_kind);
                if (hit.side == .horizontal) wall_color = Palette.darken(wall_color);
                const visible_top = @max(wall_top, 0);
                const visible_bottom = @min(wall_bottom, height);
                if (visible_bottom > visible_top) {
                    framebuffer.drawRectangle(
                        .{ .x = screen_x, .y = visible_top },
                        1,
                        visible_bottom - visible_top,
                        wall_color,
                    );
                }
            }
        }

        sprites.render(framebuffer, player, projection, horizon, raycaster.tile_size);
    }
};

fn renderFloorAndCeiling(
    framebuffer: *Framebuffer,
    map: *const Map,
    player: *const Player,
    textures: *const TextureStore,
    tile_size: i32,
    horizon: i32,
    projection: f32,
) void {
    const width = framebuffer.width;
    const height = framebuffer.height;
    const half_fov = player.fov / 2.0;
    const tile: f32 = @floatFromInt(tile_size);
    const camera_height = tile / 2.0;

    const sky = textures.sky;
    const river = textures.river;
    const sky_width: f32 = @floatFromInt(sky.width);
    const sky_height: f32 = @floatFromInt(sky.height);
    const river_width: f32 = @floatFromInt(river.width);
    const river_height: f32 = @floatFromInt(river.height);

    var screen_x: i32 = 0;
    while (screen_x < width) : (screen_x += 1) {
        const camera_x = @as(f32, @floatFromInt(screen_x)) / @as(f32, @floatFromInt(width));
        const ray_angle = player.angle - half_fov + camera_x * player.fov;
        const cos_ray = @cos(ray_angle);
        const sin_ray = @sin(ray_angle);
        const fisheye = @cos(ray_angle - player.angle);
        const safe_fisheye = if (@abs(fisheye) < 0.0001) 0.0001 else fisheye;

        var floor_y: i32 = horizon;
        while (floor_y < height) : (floor_y += 1) {
            const p: f32 = @floatFromInt(@max(floor_y - horizon, 1));
            const distance = ((camera_height * projection) / p) / safe_fisheye;
            const world_x = player.x + cos_ray * distance;
            const world_y = player.y + sin_ray * distance;
            const cell_x: i32 = @intFromFloat(@floor(world_x / tile));
            const cell_y: i32 = @intFromFloat(@floor(world_y / tile));
            const cell_kind = if (map.getCell(cell_x, cell_y)) |cell| cell.kind else .empty;

            const color = switch (cell_kind) {
                .river => blk: {
                    const tex_x = wrapTexCoord(world_x, tile, river_width);
                    const tex_y = wrapTexCoord(world_y, tile, river_height);
                    break :blk river.getColor(tex_x, tex_y);
                },
                .bridge_floor => Palette.bridge_floor_3d,
                else => Palette.floor_3d,
            };
            framebuffer.drawPixel(.{ .x = screen_x, .y = floor_y }, color);
        }

        var ceiling_y: i32 = horizon - 1;
        while (ceiling_y >= 0) : (ceiling_y -= 1) {
            const p: f32 = @floatFromInt(@max(horizon - ceiling_y, 1));
            const distance = ((camera_height * projection) / p) / safe_fisheye;
            const world_x = player.x + cos_ray * distance;
            const world_y = player.y + sin_ray * distance;
            const tex_x = wrapTexCoord(world_x, tile, sky_width);
            const tex_y = wrapTexCoord(world_y, tile, sky_height);
            framebuffer.drawPixel(.{ .x = screen_x, .y = ceiling_y }, sky.getColor(tex_x, tex_y));
        }
    }
}

fn drawTexturedWallColumn(
    framebuffer: *Framebuffer,
    image: rl.Image,
    tile_size: i32,
    screen_x: i32,
    wall_top: i32,
    wall_bottom: i32,
    hit: RayHit,
) void {
    const column_height = wall_bottom - wall_top;
    if (column_height <= 0) return;

    const visible_top = @max(wall_top, 0);
    const visible_bottom = @min(wall_bottom, framebuffer.height);
    if (visible_top >= visible_bottom) return;

    const tile: f32 = @floatFromInt(tile_size);
    const wall_coord = switch (hit.side) {
        .vertical => hit.hit_y / tile,
        .horizontal => hit.hit_x / tile,
    };
    const fraction = wall_coord - @floor(wall_coord);
    const image_width: f32 = @floatFromInt(image.width);
    const image_height: f32 = @floatFromInt(image.height);
    const tex_x = clampInt(@intFromFloat(fraction * image_width), 0, image.width - 1);
    const column_height_f: f32 = @floatFromInt(column_height);

    var y = visible_top;
    while (y < visible_bottom) : (y += 1) {
        const progress = @as(f32, @floatFromInt(y - wall_top)) / column_height_f;
        const tex_y = clampInt(@intFromFloat(progress * image_height), 0, image.height - 1);
        var color = image.getColor(tex_x, tex_y);
        if (hit.side == .horizontal) color = Palette.darken(color);
        framebuffer.drawPixel(.{ .x = screen_x, .y = y }, color);
    }
}

fn wrapTexCoord(world_coord: f32, tile: f32, image_size: f32) i32 {
    const tiles = world_coord / tile;
    const fraction = tiles - @floor(tiles);
    return clampInt(@intFromFloat(fraction * image_size), 0, @intFromFloat(image_size - 1.0));
}

fn clampInt(value: i32, min: i32, max: i32) i32 {
    return std.math.clamp(value, min, max);
}
