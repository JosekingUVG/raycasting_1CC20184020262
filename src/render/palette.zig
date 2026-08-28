const rl = @import("raylib");
const AppearanceId = @import("../core/world/appearance_id.zig").AppearanceId;
const CellKind = @import("../core/world/cell_kind.zig").CellKind;

pub const Palette = struct {
    pub const wall_primary_2d = rl.Color.white;
    pub const wall_secondary_2d = rl.Color.red;
    pub const wall_extra_primary_2d = rl.Color.maroon;
    pub const wall_extra_secondary_2d = rl.Color.sky_blue;
    pub const bridge_wall_2d = rl.Color.gray;
    pub const bridge_floor_2d = rl.Color.sky_blue;
    pub const river_2d = rl.Color.blue;
    pub const torch_2d = rl.Color.orange;
    pub const waterfall_2d = rl.Color.sky_blue;
    pub const door_2d = rl.Color.brown;
    pub const floor_2d = rl.Color.light_gray;
    pub const player_spawn_2d = rl.Color.green;
    pub const player_body_2d = rl.Color.blue;
    pub const player_direction_2d = rl.Color.red;
    pub const ray_2d = rl.Color.yellow;
    pub const floor_3d = rl.Color.dark_brown;
    pub const bridge_floor_3d = rl.Color{ .r = 105, .g = 190, .b = 220, .a = 255 };
    pub const horizontal_face_shade: f32 = 0.5;

    pub fn colorForAppearance(appearance: AppearanceId) ?rl.Color {
        return switch (appearance) {
            .none, .sky => null,
            .wall_primary => wall_primary_2d,
            .wall_secondary => wall_secondary_2d,
            .wall_extra_primary => wall_extra_primary_2d,
            .wall_extra_secondary => wall_extra_secondary_2d,
            .bridge_wall => bridge_wall_2d,
            .bridge_floor => bridge_floor_2d,
            .river => river_2d,
            .torch => torch_2d,
            .waterfall => waterfall_2d,
            .door => door_2d,
            .floor => floor_2d,
        };
    }

    pub fn baseWallColor(kind: CellKind) rl.Color {
        return switch (kind) {
            .wall => rl.Color.white,
            .bridge_wall => rl.Color.gray,
            .door => rl.Color.brown,
            else => rl.Color.magenta,
        };
    }

    pub fn darken(color: rl.Color) rl.Color {
        return .{
            .r = @intFromFloat(@as(f32, @floatFromInt(color.r)) * horizontal_face_shade),
            .g = @intFromFloat(@as(f32, @floatFromInt(color.g)) * horizontal_face_shade),
            .b = @intFromFloat(@as(f32, @floatFromInt(color.b)) * horizontal_face_shade),
            .a = color.a,
        };
    }
};
