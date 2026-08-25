const std = @import("std");

pub const CellType = enum {
    empty,
    floor,
    wall,
    window,
    door,
    elevator,
    player_spawn,
};

pub const CellStyle = enum {
    none,

    wall_primary,
    wall_accent,
    wall_accent_primary,
    wall_primary_accent,

    wall_index_sign,
    wall_large_sign_left,
    wall_large_sign_center,
    wall_large_sign_right,

    window,
    door,
    elevator,
    floor,
};

pub const Cell = struct {
    cell_type: CellType,
    style: CellStyle,
};

pub const Map = struct {
    width: usize,
    height: usize,
    cells: []Cell,

    /// Coordenadas de celda (columna, fila) donde el jugador
    /// debe aparecer al iniciar el nivel.
    ///
    /// Si el mapa no contiene ningún carácter 'P', se usa (0, 0)
    /// como valor por defecto.
    spawn_x: usize,
    spawn_y: usize,

    pub fn init(
        allocator: std.mem.Allocator,
        content: []const u8,
    ) !Map {
        // Elimina espacios de línea sobrantes al final del archivo,
        // pero conserva los espacios que forman parte del mapa.
        const clean_content = std.mem.trimEnd(
            u8,
            content,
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
                    spawn_x = column;
                    spawn_y = row;
                }

                cell_index += 1;
            }

            row += 1;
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
            .wall, .window => true,
            .empty, .floor, .door, .elevator, .player_spawn => false,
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
            .style = .wall_primary,
        },
        'R' => .{
            .cell_type = .wall,
            .style = .wall_accent,
        },
        'A' => .{
            .cell_type = .wall,
            .style = .wall_accent_primary,
        },
        'V' => .{
            .cell_type = .wall,
            .style = .wall_primary_accent,
        },
        'I' => .{
            .cell_type = .wall,
            .style = .wall_index_sign,
        },
        'B' => .{
            .cell_type = .wall,
            .style = .wall_large_sign_left,
        },
        'L' => .{
            .cell_type = .wall,
            .style = .wall_large_sign_center,
        },
        'C' => .{
            .cell_type = .wall,
            .style = .wall_large_sign_right,
        },
        'G' => .{
            .cell_type = .window,
            .style = .window,
        },
        'D' => .{
            .cell_type = .door,
            .style = .door,
        },
        'E' => .{
            .cell_type = .elevator,
            .style = .elevator,
        },
        '.' => .{
            .cell_type = .floor,
            .style = .floor,
        },
        'P' => .{
            .cell_type = .player_spawn,
            .style = .none,
        },
        ' ' => .{
            .cell_type = .empty,
            .style = .none,
        },
        else => error.InvalidMapCharacter,
    };
}
