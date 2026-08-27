const std = @import("std");
const Cell = @import("../core/world/cell.zig").Cell;
const Map = @import("../core/world/map.zig").Map;
const Player = @import("../core/player/player.zig").Player;
const Raycaster = @import("../core/raycast/raycaster.zig").Raycaster;
const Framebuffer = @import("framebuffer.zig").Framebuffer;
const Palette = @import("palette.zig").Palette;
const PlayerSpriteRenderer = @import("player_sprite_renderer.zig").PlayerSpriteRenderer;

pub const MinimapRenderer = struct {
    tile_size: i32,
    ray_count: usize,
    offset_x: i32 = 0,
    offset_y: i32 = 0,

    pub fn init(tile_size: i32, ray_count: usize) MinimapRenderer {
        return .{ .tile_size = tile_size, .ray_count = ray_count };
    }

    pub fn render(
        self: *const MinimapRenderer,
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
        raycaster: *const Raycaster,
    ) void {
        self.renderMap(framebuffer, map);
        self.renderRays(framebuffer, map, player, raycaster);
        PlayerSpriteRenderer.renderMinimapFallback(
            framebuffer,
            player,
            self.tile_size,
            self.offset_x,
            self.offset_y,
        );
    }

    fn renderMap(self: *const MinimapRenderer, framebuffer: *Framebuffer, map: *const Map) void {
        for (map.cells, 0..) |cell, index| {
            const map_x = index % map.width;
            const map_y = index / map.width;
            const x = self.offset_x + @as(i32, @intCast(map_x)) * self.tile_size;
            const y = self.offset_y + @as(i32, @intCast(map_y)) * self.tile_size;
            renderCell(framebuffer, cell, x, y, self.tile_size);
        }
    }

    fn renderRays(
        self: *const MinimapRenderer,
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
        raycaster: *const Raycaster,
    ) void {
        const half_fov = player.fov / 2.0;
        const step = if (self.ray_count > 1)
            player.fov / @as(f32, @floatFromInt(self.ray_count - 1))
        else
            0.0;

        var i: usize = 0;
        while (i < self.ray_count) : (i += 1) {
            const angle = player.angle - half_fov + step * @as(f32, @floatFromInt(i));
            const hit = raycaster.castRay(map, player.x, player.y, angle);
            framebuffer.drawLine(
                .{ .x = @intFromFloat(player.x), .y = @intFromFloat(player.y) },
                .{ .x = @intFromFloat(hit.hit_x), .y = @intFromFloat(hit.hit_y) },
                Palette.ray_2d,
            );
        }
    }
};

fn renderCell(framebuffer: *Framebuffer, cell: Cell, x: i32, y: i32, tile_size: i32) void {
    const color = switch (cell.kind) {
        .empty => null,
        .player_spawn => Palette.player_spawn_2d,
        else => Palette.colorForAppearance(cell.appearance),
    } orelse return;
    framebuffer.drawRectangle(.{ .x = x, .y = y }, tile_size, tile_size, color);
}

test "minimap module is independent from input" {
    try std.testing.expect(@hasDecl(MinimapRenderer, "render"));
}
