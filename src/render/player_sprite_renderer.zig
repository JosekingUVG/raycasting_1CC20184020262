const Player = @import("../core/player/player.zig").Player;
const Framebuffer = @import("framebuffer.zig").Framebuffer;
const Palette = @import("palette.zig").Palette;

/// Presentación provisional del jugador. Cuando exista un atlas de sprites,
/// este módulo conservará la responsabilidad y reemplazará el fallback.
pub const PlayerSpriteRenderer = struct {
    pub fn renderMinimapFallback(
        framebuffer: *Framebuffer,
        player: *const Player,
        tile_size: i32,
        offset_x: i32,
        offset_y: i32,
    ) void {
        const x = offset_x + @as(i32, @intFromFloat(player.x));
        const y = offset_y + @as(i32, @intFromFloat(player.y));
        const radius: i32 = @intFromFloat(@max(player.radius, 2.0));

        framebuffer.drawRectangle(
            .{ .x = x - radius, .y = y - radius },
            radius * 2,
            radius * 2,
            Palette.player_body_2d,
        );

        const length = @as(f32, @floatFromInt(tile_size)) * 1.5;
        framebuffer.drawLine(
            .{ .x = x, .y = y },
            .{
                .x = x + @as(i32, @intFromFloat(@cos(player.angle) * length)),
                .y = y + @as(i32, @intFromFloat(@sin(player.angle) * length)),
            },
            Palette.player_direction_2d,
        );
    }
};
