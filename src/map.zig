const std = @import("std");

pub const CellType = enum {
    empty,
    floor,
    wall,
    bridge_wall,
    bridge_floor,
    river,
    door,
    player_spawn,
};

pub const Appearance = enum {
    none,

    wall_primary,
    wall_secondary,
    wall_extra_primary,
    wall_extra_secondary,
    bridge_wall,
    bridge_floor,
    river,
    door,
    floor,
    sky,
};

pub const Cell = struct {
    cell_type: CellType,
    appearance: Appearance,
};

pub const Map = struct {
    width: usize,
    height: usize,
    cells: []Cell,

    /// Coordenadas de celda (columna, fila) donde el jugador
    /// debe aparecer al iniciar el nivel.
    ///
    /// El mapa debe contener exactamente un carácter 'P'.
    spawn_x: usize,
    spawn_y: usize,

    pub fn init(
        allocator: std.mem.Allocator,
        content: []const u8,
    ) !Map {
        // Elimina espacios de línea sobrantes al final del archivo,
        // pero conserva los espacios que forman parte del mapa.
        const content_without_bom = if (std.mem.startsWith(
            u8,
            content,
            "\xEF\xBB\xBF",
        )) content[3..] else content;

        const clean_content = std.mem.trimEnd(
            u8,
            content_without_bom,
            "\r\n",
        );

        // -----------------------------------------------------
        // Calcular ancho y alto
        // -----------------------------------------------------

        var lines = std.mem.splitScalar(
            u8,
            clean_content,
            '\n',
        );

        var width: usize = 0;
        var height: usize = 0;

        while (lines.next()) |raw_line| {
            const line = std.mem.trimEnd(
                u8,
                raw_line,
                "\r",
            );

            if (height == 0) {
                width = line.len;
            } else if (line.len != width) {
                return error.InconsistentMapWidth;
            }

            height += 1;
        }

        if (width == 0 or height == 0) {
            return error.EmptyMap;
        }

        // -----------------------------------------------------
        // Reservar todas las celdas
        // -----------------------------------------------------

        const cells = try allocator.alloc(
            Cell,
            width * height,
        );
        errdefer allocator.free(cells);

        // -----------------------------------------------------
        // Traducir caracteres a celdas
        // -----------------------------------------------------

        lines = std.mem.splitScalar(
            u8,
            clean_content,
            '\n',
        );

        var cell_index: usize = 0;
        var row: usize = 0;

        var spawn_x: usize = 0;
        var spawn_y: usize = 0;
        var spawn_count: usize = 0;

        while (lines.next()) |raw_line| {
            const line = std.mem.trimEnd(
                u8,
                raw_line,
                "\r",
            );

            for (line, 0..) |character, column| {
                const cell = try cellFromChar(character);
                cells[cell_index] = cell;

                if (cell.cell_type == .player_spawn) {
                    spawn_count += 1;
                    if (spawn_count > 1) {
                        return error.MultiplePlayerSpawns;
                    }
                    spawn_x = column;
                    spawn_y = row;
                }

                cell_index += 1;
            }

            row += 1;
        }

        if (spawn_count == 0) {
            return error.MissingPlayerSpawn;
        }

        return .{
            .width = width,
            .height = height,
            .cells = cells,
            .spawn_x = spawn_x,
            .spawn_y = spawn_y,
        };
    }

    pub fn deinit(
        self: *Map,
        allocator: std.mem.Allocator,
    ) void {
        allocator.free(self.cells);
    }

    /// Obtener la celda en la coordenada (x, y) del mapa.
    ///
    /// Retorna `null` si la coordenada está fuera de los
    /// límites del mapa.
    pub fn getCell(
        self: *const Map,
        x: i32,
        y: i32,
    ) ?Cell {
        if (x < 0 or y < 0) {
            return null;
        }

        const ux: usize = @intCast(x);
        const uy: usize = @intCast(y);

        if (ux >= self.width or uy >= self.height) {
            return null;
        }

        return self.cells[uy * self.width + ux];
    }

    /// Indica si la celda (x, y) bloquea el paso del jugador.
    ///
    /// Cualquier coordenada fuera del mapa se considera sólida,
    /// así el jugador nunca puede salir de los límites del nivel.
    pub fn isSolid(
        self: *const Map,
        x: i32,
        y: i32,
    ) bool {
        const cell = self.getCell(x, y) orelse return true;

        return switch (cell.cell_type) {
            .wall, .bridge_wall, .river, .door => true,
            .empty, .floor, .bridge_floor, .player_spawn => false,
        };
    }

    /// Indica si una celda bloquea la visión de los rayos.
    /// El río bloquea el movimiento, pero permanece visualmente abierto.
    pub fn blocksRay(
        self: *const Map,
        x: i32,
        y: i32,
    ) bool {
        const cell = self.getCell(x, y) orelse return true;

        return switch (cell.cell_type) {
            .wall, .bridge_wall, .door => true,
            .empty, .floor, .bridge_floor, .river, .player_spawn => false,
        };
    }

    /// Indica si la celda (x, y) es transitable por el jugador.
    ///
    /// Es simplemente la negación de `isSolid`, expuesta por
    /// claridad semántica en quien la consuma (p. ej. `player.zig`).
    pub fn isWalkable(
        self: *const Map,
        x: i32,
        y: i32,
    ) bool {
        return !self.isSolid(x, y);
    }
};

fn cellFromChar(character: u8) !Cell {
    return switch (character) {
        '#' => .{
            .cell_type = .wall,
            .appearance = .wall_primary,
        },
        'R' => .{
            .cell_type = .wall,
            .appearance = .wall_secondary,
        },
        'A' => .{
            .cell_type = .wall,
            .appearance = .wall_extra_primary,
        },
        'V' => .{
            .cell_type = .wall,
            .appearance = .wall_extra_secondary,
        },
        'B' => .{
            .cell_type = .bridge_wall,
            .appearance = .bridge_wall,
        },
        '=' => .{
            .cell_type = .bridge_floor,
            .appearance = .bridge_floor,
        },
        '~' => .{
            .cell_type = .river,
            .appearance = .river,
        },
        'D' => .{
            .cell_type = .door,
            .appearance = .door,
        },
        '.' => .{
            .cell_type = .floor,
            .appearance = .floor,
        },
        'P' => .{
            .cell_type = .player_spawn,
            .appearance = .none,
        },
        ' ' => .{
            .cell_type = .empty,
            .appearance = .none,
        },
        // Objetos sin renderer propio: ocupan visualmente el piso por ahora.
        '1', '2', '3', '4', 'M', 'X' => .{
            .cell_type = .floor,
            .appearance = .floor,
        },
        else => error.InvalidMapCharacter,
    };
}
