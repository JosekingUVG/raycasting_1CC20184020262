const std = @import("std");
const AppearanceId = @import("../core/world/appearance_id.zig").AppearanceId;
const Cell = @import("../core/world/cell.zig").Cell;
const CellKind = @import("../core/world/cell_kind.zig").CellKind;
const Map = @import("../core/world/map.zig").Map;

pub fn parse(allocator: std.mem.Allocator, content: []const u8) !Map {
    const without_bom = if (std.mem.startsWith(u8, content, "\xEF\xBB\xBF")) content[3..] else content;
    const clean = std.mem.trimEnd(u8, without_bom, "\r\n");

    var lines = std.mem.splitScalar(u8, clean, '\n');
    var width: usize = 0;
    var height: usize = 0;
    while (lines.next()) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");
        if (height == 0) {
            width = line.len;
        } else if (line.len != width) {
            return error.InconsistentMapWidth;
        }
        height += 1;
    }
    if (width == 0 or height == 0) return error.EmptyMap;

    const cells = try allocator.alloc(Cell, width * height);
    errdefer allocator.free(cells);

    lines = std.mem.splitScalar(u8, clean, '\n');
    var index: usize = 0;
    var row: usize = 0;
    var spawn_x: usize = 0;
    var spawn_y: usize = 0;
    var spawn_count: usize = 0;

    while (lines.next()) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");
        for (line, 0..) |character, column| {
            const parsed_cell = try cellFromChar(character);
            cells[index] = parsed_cell;
            if (parsed_cell.kind == .player_spawn) {
                spawn_count += 1;
                if (spawn_count > 1) return error.MultiplePlayerSpawns;
                spawn_x = column;
                spawn_y = row;
            }
            index += 1;
        }
        row += 1;
    }

    if (spawn_count == 0) return error.MissingPlayerSpawn;
    return Map.init(width, height, cells, spawn_x, spawn_y);
}

fn cellFromChar(character: u8) !Cell {
    return switch (character) {
        '#' => cell(.wall, .wall_primary),
        'R' => cell(.wall, .wall_secondary),
        'A' => cell(.wall, .wall_extra_primary),
        'V' => cell(.wall, .wall_extra_secondary),
        'B' => cell(.bridge_wall, .bridge_wall),
        '=' => cell(.bridge_floor, .bridge_floor),
        '~' => cell(.river, .river),
        'T' => cell(.wall, .torch),
        'C' => cell(.wall, .waterfall),
        'D' => cell(.door, .door),
        '.' => cell(.floor, .floor),
        'P' => cell(.player_spawn, .none),
        ' ' => cell(.empty, .none),
        '1', '2', '3', '4', 'M', 'X' => cell(.floor, .floor),
        else => error.InvalidMapCharacter,
    };
}

fn cell(kind: CellKind, appearance: AppearanceId) Cell {
    return .{ .kind = kind, .appearance = appearance };
}

test "parse validates geometry and spawn" {
    var map = try parse(std.testing.allocator, "###\n#P#\n###\n");
    defer map.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 3), map.width);
    try std.testing.expectEqual(@as(usize, 1), map.spawn_x);
    try std.testing.expect(map.isSolid(0, 0));
    try std.testing.expect(map.isWalkable(1, 1));
}

test "parse rejects missing spawn" {
    try std.testing.expectError(error.MissingPlayerSpawn, parse(std.testing.allocator, "###\n#.#\n###"));
}

test "torch and waterfall are textured solid cells" {
    var map = try parse(std.testing.allocator, "#####\n#TCP#\n#####");
    defer map.deinit(std.testing.allocator);

    const torch = map.getCell(1, 1).?;
    try std.testing.expectEqual(CellKind.wall, torch.kind);
    try std.testing.expectEqual(AppearanceId.torch, torch.appearance);
    try std.testing.expect(map.isSolid(1, 1));
    try std.testing.expect(map.blocksRay(1, 1));

    const waterfall = map.getCell(2, 1).?;
    try std.testing.expectEqual(CellKind.wall, waterfall.kind);
    try std.testing.expectEqual(AppearanceId.waterfall, waterfall.appearance);
    try std.testing.expect(map.isSolid(2, 1));
    try std.testing.expect(map.blocksRay(2, 1));
}
