const std = @import("std");
const Map = @import("../world/map.zig").Map;
const Player = @import("player.zig").Player;
const PlayerCommand = @import("player_command.zig").PlayerCommand;

pub fn update(player: *Player, map: *const Map, command: PlayerCommand, delta_time: f32) void {
    player.angle += command.turn * player.rot_speed * delta_time;
    if (!command.isMoving()) return;

    const forward_x = @cos(player.angle);
    const forward_y = @sin(player.angle);
    const strafe_x = @cos(player.angle + std.math.pi / 2.0);
    const strafe_y = @sin(player.angle + std.math.pi / 2.0);
    const distance = player.move_speed * delta_time;
    const dx = (forward_x * command.forward + strafe_x * command.strafe) * distance;
    const dy = (forward_y * command.forward + strafe_y * command.strafe) * distance;

    tryMove(player, map, dx, dy);
}

fn tryMove(player: *Player, map: *const Map, dx: f32, dy: f32) void {
    if (!collidesAt(player, map, player.x + dx, player.y)) player.x += dx;
    if (!collidesAt(player, map, player.x, player.y + dy)) player.y += dy;
}

fn collidesAt(player: *const Player, map: *const Map, x: f32, y: f32) bool {
    const corners = [_][2]f32{
        .{ -player.radius, -player.radius },
        .{ player.radius, -player.radius },
        .{ -player.radius, player.radius },
        .{ player.radius, player.radius },
    };
    for (corners) |corner| {
        const cell_x: i32 = @intFromFloat(@floor((x + corner[0]) / player.tile_size));
        const cell_y: i32 = @intFromFloat(@floor((y + corner[1]) / player.tile_size));
        if (map.isSolid(cell_x, cell_y)) return true;
    }
    return false;
}
