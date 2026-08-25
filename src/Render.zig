const rl = @import("raylib");

const map_module = @import("map.zig");
const framebuffer_module = @import("framebuffer.zig");
const player_module = @import("Player.zig");

const Map = map_module.Map;
const Cell = map_module.Cell;
const CellType = map_module.CellType;
const CellStyle = map_module.CellStyle;

const Framebuffer = framebuffer_module.Framebuffer;
const Player = player_module.Player;

pub const Renderer = struct {
    /// Tamaño en píxeles de una celda del mapa.
    ///
    /// Por ejemplo:
    /// tile_size = 32
    ///
    /// significa que cada celda se dibuja como un
    /// rectángulo de 32 × 32 píxeles.
    tile_size: i32,

    /// Desplazamiento horizontal del mapa en la pantalla.
    offset_x: i32,

    /// Desplazamiento vertical del mapa en la pantalla.
    offset_y: i32,

    /// Crear un Renderer.
    pub fn init(tile_size: i32) Renderer {
        return .{
            .tile_size = tile_size,
            .offset_x = 0,
            .offset_y = 0,
        };
    }

    /// Cambiar la posición donde comienza a dibujarse el mapa.
    pub fn setOffset(
        self: *Renderer,
        x: i32,
        y: i32,
    ) void {
        self.offset_x = x;
        self.offset_y = y;
    }

    /// Dibujar todas las celdas del mapa.
    pub fn renderMap(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        map: *const Map,
    ) void {
        for (map.cells, 0..) |cell, index| {
            // -----------------------------------------
            // Coordenadas de la celda dentro del mapa
            // -----------------------------------------

            const map_x = index % map.width;
            const map_y = index / map.width;

            // -----------------------------------------
            // Convertir coordenadas del mapa a píxeles
            // -----------------------------------------

            const pixel_x =
                self.offset_x +
                @as(i32, @intCast(map_x)) * self.tile_size;

            const pixel_y =
                self.offset_y +
                @as(i32, @intCast(map_y)) * self.tile_size;

            // -----------------------------------------
            // Dibujar una celda
            // -----------------------------------------

            self.renderCell(
                framebuffer,
                cell,
                pixel_x,
                pixel_y,
            );
        }
    }

    /// Dibujar una sola celda.
    ///
    /// Esta función separa el recorrido del mapa de la forma
    /// específica en la que se dibuja una celda.
    ///
    /// Actualmente utiliza colores.
    /// Posteriormente podrá utilizar texturas.
    fn renderCell(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        cell: Cell,
        pixel_x: i32,
        pixel_y: i32,
    ) void {
        drawCellColor(
            framebuffer,
            cell,
            pixel_x,
            pixel_y,
            self.tile_size,
        );
    }

    /// Dibujar al jugador sobre el mapa: un cuerpo (círculo
    /// aproximado con un pequeño cuadrado) y una línea que indica
    /// hacia dónde está mirando.
    pub fn renderPlayer(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        player: *const Player,
    ) void {
        const pixel_x: i32 =
            self.offset_x + @as(i32, @intFromFloat(player.x));

        const pixel_y: i32 =
            self.offset_y + @as(i32, @intFromFloat(player.y));

        // -----------------------------------------
        // Cuerpo del jugador
        // -----------------------------------------

        const body_radius: i32 = @intFromFloat(@max(player.radius, 2.0));

        framebuffer.drawRectangle(
            .{
                .x = pixel_x - body_radius,
                .y = pixel_y - body_radius,
            },
            body_radius * 2,
            body_radius * 2,
            rl.Color.blue,
        );

        // -----------------------------------------
        // Línea de dirección
        // -----------------------------------------

        const direction_length: f32 =
            @as(f32, @floatFromInt(self.tile_size)) * 1.5;

        const direction_x =
            pixel_x + @as(i32, @intFromFloat(@cos(player.angle) * direction_length));

        const direction_y =
            pixel_y + @as(i32, @intFromFloat(@sin(player.angle) * direction_length));

        framebuffer.drawLine(
            .{ .x = pixel_x, .y = pixel_y },
            .{ .x = direction_x, .y = direction_y },
            rl.Color.red,
        );
    }
};

/// Dibujar temporalmente una celda utilizando un color.
///
/// Más adelante esta función puede ser reemplazada por una
/// función como `drawCellTexture`.
fn drawCellColor(
    framebuffer: *Framebuffer,
    cell: Cell,
    pixel_x: i32,
    pixel_y: i32,
    tile_size: i32,
) void {
    const maybe_color = colorFromCell(cell);

    // Las celdas exteriores no necesitan dibujarse.
    const color = maybe_color orelse return;

    framebuffer.drawRectangle(
        .{
            .x = pixel_x,
            .y = pixel_y,
        },
        tile_size,
        tile_size,
        color,
    );
}

/// Obtener temporalmente el color que representa una celda.
///
/// Retorna `null` cuando la celda no debe dibujarse.
fn colorFromCell(cell: Cell) ?rl.Color {
    // Algunos tipos tienen una representación especial que no
    // depende de CellStyle.
    return switch (cell.cell_type) {
        .empty => null,

        .player_spawn => rl.Color.green,

        else => colorFromStyle(cell.style),
    };
}

/// Convertir la apariencia lógica de una celda en un color.
///
/// Esta función es temporal. Su propósito es permitirnos
/// comprobar visualmente que el mapa fue leído correctamente.
fn colorFromStyle(style: CellStyle) ?rl.Color {
    return switch (style) {
        .none => null,

        // Pared principal y pared de acento
        .wall_primary => rl.Color.white,
        .wall_accent => rl.Color.red,

        // Paredes que combinan ambos estilos
        .wall_accent_primary => rl.Color.red,
        .wall_primary_accent => rl.Color.red,

        // Señalización
        .wall_index_sign => rl.Color.red,
        .wall_large_sign_left => rl.Color.red,
        .wall_large_sign_center => rl.Color.red,
        .wall_large_sign_right => rl.Color.red,

        // Elementos arquitectónicos
        .window => rl.Color.sky_blue,
        .door => rl.Color.brown,
        .elevator => rl.Color.gray,
        .floor => rl.Color.light_gray,
    };
}
